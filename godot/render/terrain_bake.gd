class_name TerrainBake
extends RefCounted
## Aşama 32 baked ground data (tools/terrain/bake_splat.gd → data/terrain/splat.bin, zstd), render only.
## Planes on the 0.5 m bake grid (RGBA8): 0-2 layer weights (biome slots 0-11), 3 fields (R moisture, G flow,
## B deposit, A erosion), 4 surface (R/G relief normal x / z, B cavity, A debris). GPU: one ImageTexture per plane
## (terrain.gdshader use_splat). CPU: bilinear lookups for the chunk worker, ground cover and mist (read only after
## load, thread-safe). Loaded once per path.

const PLANES: int = 5
static var _cache: Dictionary = {}

var n: int = 0
var cell: float = 0.5
var org: float = 0.0
var planes: Array[PackedByteArray] = []
var textures: Array[ImageTexture] = []


## Aşama 32 pilot weight (world.json terrain.pilot: rect + fade): 1 inside, 0 outside the faded rect. The new
## erosion-driven distribution, road stones and rocks are limited to the pilot until the rest of the map is approved.
var pilot: Array[float] = []


static func pilot_weight(def: Dictionary, x: float, z: float) -> float:
	var p: Dictionary = (def.get("terrain", {}) as Dictionary).get("pilot", {})
	if p.is_empty():
		return 1.0
	var f: float = maxf(float(p.get("fade", 1.0)), 0.001)
	var dx: float = maxf(float(p["x0"]) - x, x - float(p["x1"]))
	var dz: float = maxf(float(p["z0"]) - z, z - float(p["z1"]))
	return 1.0 - smoothstep(0.0, f, maxf(maxf(dx, dz), 0.0))


func pilot_at(x: float, z: float) -> float:
	if pilot.is_empty():
		return 1.0
	var dx: float = maxf(pilot[0] - x, x - pilot[2])
	var dz: float = maxf(pilot[1] - z, z - pilot[3])
	return 1.0 - smoothstep(0.0, pilot[4], maxf(maxf(dx, dz), 0.0))


static func load_for(world_def: Dictionary) -> TerrainBake:
	var path: String = str((world_def.get("terrain", {}) as Dictionary).get("splat", ""))
	if path == "" or not FileAccess.file_exists(path):
		return null
	if _cache.has(path):
		return _cache[path]
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var b: TerrainBake = TerrainBake.new()
	var pd: Dictionary = (world_def.get("terrain", {}) as Dictionary).get("pilot", {})
	if not pd.is_empty():
		b.pilot = [float(pd["x0"]), float(pd["z0"]), float(pd["x1"]), float(pd["z1"]), maxf(float(pd.get("fade", 1.0)), 0.001)]
	b.n = f.get_32()
	b.cell = f.get_float()
	b.org = f.get_float()
	var np: int = f.get_32()
	for p: int in np:
		b.planes.append(f.get_buffer(b.n * b.n * 4))
	f.close()
	if b.planes.size() < PLANES:
		return null
	for p: PackedByteArray in b.planes:
		var img: Image = Image.create_from_data(b.n, b.n, false, Image.FORMAT_RGBA8, p)
		img.generate_mipmaps()
		b.textures.append(ImageTexture.create_from_image(img))
	_cache[path] = b
	return b


## Terrain material parameters (use_splat on).
func apply(m: ShaderMaterial) -> void:
	m.set_shader_parameter("use_splat", true)
	for i: int in 3:
		m.set_shader_parameter("splat%d" % i, textures[i])
	m.set_shader_parameter("tfield", textures[3])
	m.set_shader_parameter("tsurf", textures[4])
	var off: float = org - cell * 0.5
	m.set_shader_parameter("splat_map", Vector3(off, off, 1.0 / (float(n) * cell)))


## Bilinear RGBA of a plane at (x, z), 0..1 per channel.
func rgba(plane: int, x: float, z: float) -> Color:
	var fx: float = clampf((x - org) / cell, 0.0, float(n) - 1.001)
	var fz: float = clampf((z - org) / cell, 0.0, float(n) - 1.001)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var p: PackedByteArray = planes[plane]
	var k: int = (iz * n + ix) * 4
	var k2: int = k + n * 4
	var out: Color = Color()
	for c: int in 4:
		var a: float = lerpf(float(p[k + c]), float(p[k + 4 + c]), tx)
		var d: float = lerpf(float(p[k2 + c]), float(p[k2 + 4 + c]), tx)
		out[c] = lerpf(a, d, tz) / 255.0
	return out


## Layer weights (biome slot order, count = nl) at (x, z).
func weights(x: float, z: float, nl: int) -> PackedFloat32Array:
	var w: PackedFloat32Array = PackedFloat32Array()
	w.resize(nl)
	for p: int in 3:
		if p * 4 >= nl:
			break
		var c: Color = rgba(p, x, z)
		for q: int in 4:
			if p * 4 + q < nl:
				w[p * 4 + q] = c[q]
	return w


## Relief normal (from the baked 0.5 m height).
func normal(x: float, z: float) -> Vector3:
	var c: Color = rgba(4, x, z)
	var nx: float = c.r * 2.0 - 1.0
	var nz: float = c.g * 2.0 - 1.0
	return Vector3(nx, sqrt(maxf(0.0, 1.0 - nx * nx - nz * nz)), nz)
