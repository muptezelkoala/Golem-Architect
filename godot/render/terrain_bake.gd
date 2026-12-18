class_name TerrainBake
extends RefCounted
## Aşama 32 baked ground data (tools/terrain/bake_splat.gd → data/terrain/splat.bin, zstd), render only.
## Planes on the 0.5 m bake grid (RGBA8): 0-2 layer weights (biome slots 0-11), 3 fields (R moisture, G flow,
## B deposit, A erosion), 4 surface (R/G relief normal x / z, B cavity, A debris). GPU: one ImageTexture per plane
## (terrain.gdshader use_splat). CPU: bilinear lookups for the chunk worker, ground cover and mist (read only after
## load, thread-safe). Loaded once per path.

const PLANES: int = 5
static var _cache: Dictionary = {}
## Aşama 32.1 Low-quality ground + tone pull (tools/terrain/bake_splat.gd -> data/terrain/low.bin, zstd):
## int32 nl, nl x (mean linear rgb, gain rgb) float32, rock mean rgb, int32 n, n x n RGBA8 baked colour (sRGB rgb,
## A stony share; splat grid), int32 m, m x m RGBA8 detail (R soft / G stony luminance ratio x 0.5).
const LOW_PATH: String = "res://data/terrain/low.bin"
static var _low: Dictionary = {}
## Görev 17: the Low meta of the current world (world.json terrain "lowMeta" / "low"; a regional world keeps only the
## meta there, its colour is in the Low tiles). Set by load_for; default the 300 m map's file.
static var low_path: String = LOW_PATH
static var _low_of: String = ""
## Aşama 32.3b-2 LB: another Low colour map of the same layout (data/terrain/low_lb.bin, tools/terrain/bake_lb.gd: the
## Medium cover rasterised into it). "" = low.bin; set by WorldView (view.json quality.low.lowMap, diag lb / nolb).
static var low_map: String = ""
static var _lb_cache: Dictionary = {}

var n: int = 0
var cell: float = 0.5
var org: float = 0.0
var planes: Array[PackedByteArray] = []
var textures: Array[ImageTexture] = []
## Görev 13: region tiles (CPU lookups) when the world has them; planes is then empty.
var pack: TilePack
## Görev 14: big worlds (and diag splatwin): Low colour tile packs (world.json terrain lowTiles / lowLbTiles) for
## the sliding GPU window (make_window); textures stay empty then.
var low_tiles: String = ""
var low_lb_tiles: String = ""
var window: SplatWindow
## Görev 14: force the GPU window on a small world too (diag splatwin: render check against the whole textures).
static var force_window: bool = false
## Görev 14: false = low_data() skips the whole Low colour map (the window streams it).
static var low_color_whole: bool = true


static func load_for(world_def: Dictionary) -> TerrainBake:
	var tdef: Dictionary = world_def.get("terrain", {})
	var lp: String = str(tdef.get("lowMeta", tdef.get("low", LOW_PATH)))
	if lp != low_path:
		low_path = lp
		_low = {}
	var tiles: String = str(tdef.get("splatTiles", ""))
	if tiles != "":
		if _cache.has(tiles):
			return _cache[tiles]
		var tb: TerrainBake = _from_tiles(tiles)
		if tb != null:
			tb.low_tiles = str(tdef.get("lowTiles", ""))
			tb.low_lb_tiles = str(tdef.get("lowLbTiles", ""))
			_cache[tiles] = tb
			return tb
	var path: String = str(tdef.get("splat", ""))
	if path == "" or not FileAccess.file_exists(path):
		return null
	if _cache.has(path):
		return _cache[path]
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var b: TerrainBake = TerrainBake.new()
	b.n = f.get_32()
	b.cell = f.get_float()
	b.org = f.get_float()
	var np: int = f.get_32()
	for p: int in np:
		b.planes.append(f.get_buffer(b.n * b.n * 4))
	f.close()
	if b.planes.size() < PLANES:
		return null
	b._make_textures(b.planes)
	_cache[path] = b
	return b


## Görev 13: CPU lookups read region tiles (TilePack store: only the tiles in use stay loaded). Whole-grid GPU
## textures only when the grid is small (<= GPU_WHOLE_CELLS region cells a side: the 300 m map, unchanged); bigger
## grids use the Görev 14 sliding window (make_window, SplatWindow).
const GPU_WHOLE_CELLS: int = 4


static func _from_tiles(path: String) -> TerrainBake:
	var pk: TilePack = TilePack.open(path)
	if pk == null or pk.kind != TilePack.KIND_RGBA8 or pk.planes < PLANES:
		return null
	var b: TerrainBake = TerrainBake.new()
	b.pack = pk
	b.n = pk.n
	b.cell = pk.cell
	b.org = pk.org
	if pk.c1 - pk.c0 + 1 <= GPU_WHOLE_CELLS and not force_window:
		var imgs: Array[Image] = whole_images(pk)
		if imgs.is_empty():
			return null
		for img: Image in imgs:
			img.generate_mipmaps()
			b.textures.append(ImageTexture.create_from_image(img))
	return b


## The whole grid of every plane, assembled from the tiles ([] when a tile is unreadable).
static func whole_images(pk: TilePack) -> Array[Image]:
	var side: int = pk.side()
	var tsz: int = side * side * 4
	var imgs: Array[Image] = []
	for p: int in pk.planes:
		imgs.append(Image.create_empty(pk.n, pk.n, false, Image.FORMAT_RGBA8))
	for cz: int in range(pk.c0, pk.c1 + 1):
		for cx: int in range(pk.c0, pk.c1 + 1):
			var t: PackedByteArray = pk.tile(WorldSpace.cell_key(cx, cz))
			if t.is_empty():
				return [] as Array[Image]
			for p: int in pk.planes:
				var ti: Image = Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, t.slice(p * tsz, (p + 1) * tsz))
				imgs[p].blit_rect(ti, Rect2i(0, 0, side, side), Vector2i(pk.first(cx), pk.first(cz)))
	return imgs


func _make_textures(src: Array) -> void:
	for p: PackedByteArray in src:
		var img: Image = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, p)
		img.generate_mipmaps()
		textures.append(ImageTexture.create_from_image(img))


## Görev 14: whether the GPU ground goes through the sliding window (big grid or diag splatwin).
func windowed() -> bool:
	return pack != null and textures.is_empty()


## Görev 14: the sliding GPU window (Low colour from low_lb tiles when `lb`); null when the world has no Low tiles.
func make_window(lb: bool) -> SplatWindow:
	if not windowed():
		return null
	var lp: String = low_lb_tiles if lb and low_lb_tiles != "" else low_tiles
	window = SplatWindow.create(pack, TilePack.open(lp) if lp != "" else null)
	return window


func plane_count() -> int:
	return pack.planes if pack != null else planes.size()


## Aşama 32.1 low.bin (cached; empty when missing): {"gains": PackedVector3Array, "rock": Color, "color": ImageTexture,
## "detail": ImageTexture}.
static func low_data() -> Dictionary:
	if (not _low.is_empty() and _low_of == low_path) or not FileAccess.file_exists(low_path):
		return _low
	_low_of = low_path
	var f: FileAccess = FileAccess.open_compressed(low_path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return _low
	var nl: int = f.get_32()
	var gains: PackedVector3Array = PackedVector3Array()
	for i: int in nl:
		for _k: int in 3:
			f.get_float()
		gains.append(Vector3(f.get_float(), f.get_float(), f.get_float()))
	var rock: Color = Color(f.get_float(), f.get_float(), f.get_float())
	var n: int = f.get_32()
	var ctex: ImageTexture = null
	if low_color_whole and n > 0:
		var ci: Image = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, f.get_buffer(n * n * 4))
		ci.generate_mipmaps()
		ctex = ImageTexture.create_from_image(ci)
	else:
		f.seek(f.get_position() + n * n * 4)
	var m: int = f.get_32()
	var di: Image = Image.create_from_data(m, m, false, Image.FORMAT_RGBA8, f.get_buffer(m * m * 4))
	di.generate_mipmaps()
	f.close()
	_low = {"gains": gains, "rock": rock.linear_to_srgb(), "color": ctex, "detail": ImageTexture.create_from_image(di)}
	return _low


## Colour plane of a low.bin-layout file (LB), mipmapped like low.bin's; null when missing.
static func _lb_color(path: String) -> ImageTexture:
	if _lb_cache.has(path):
		return _lb_cache[path]
	if not FileAccess.file_exists(path):
		push_error("lowMap missing: " + path)
		return null
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var nl: int = f.get_32()
	for _i: int in nl * 6 + 3:
		f.get_float()
	var n: int = f.get_32()
	var ci: Image = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, f.get_buffer(n * n * 4))
	ci.generate_mipmaps()
	f.close()
	var tex: ImageTexture = ImageTexture.create_from_image(ci)
	_lb_cache[path] = tex
	return tex


## Layer tone gains (12 slots, 1 where unknown) for terrain.gdshader layer_gain.
static func gains12() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	out.resize(12)
	out.fill(Vector3.ONE)
	var g: PackedVector3Array = low_data().get("gains", PackedVector3Array())
	for i: int in mini(g.size(), 12):
		out[i] = g[i]
	return out


## Terrain material parameters (use_splat on); low = Low-quality path (quality terrainLow) when low.bin exists.
func apply(m: ShaderMaterial, low_q: bool = false) -> void:
	var low: Dictionary = low_data()
	if not low.is_empty() and window == null:
		var lc: Texture2D = low["color"]
		if low_map != "" and low_q:
			lc = _lb_color(low_map)
		m.set_shader_parameter("low_color", lc if lc != null else low["color"])
	if not low.is_empty():
		m.set_shader_parameter("low_detail", low["detail"])
		m.set_shader_parameter("rock_mean", low["rock"])
	m.set_shader_parameter("low_path", not low.is_empty() and low_q)
	m.set_shader_parameter("splat_win", window != null)
	if window != null:
		m.set_shader_parameter("use_splat", true)
		window.apply(m)
		return
	m.set_shader_parameter("use_splat", textures.size() >= PLANES)
	if textures.size() < PLANES:
		return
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
	var p: PackedByteArray
	var k: int
	var k2: int
	if pack != null:
		# Görev 13: the tile of (ix, iz) (shared edge row / column: ix + 1 and iz + 1 are in it); same bytes.
		var key: int = pack.key_of_index(ix, iz)
		p = pack.tile(key)
		var side: int = pack.side()
		if p.is_empty():
			return Color(0, 0, 0, 0)
		k = (plane * side * side + (iz - pack.first(WorldSpace.key_z(key))) * side + (ix - pack.first(WorldSpace.key_x(key)))) * 4
		k2 = k + side * 4
	else:
		p = planes[plane]
		k = (iz * n + ix) * 4
		k2 = k + n * 4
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
