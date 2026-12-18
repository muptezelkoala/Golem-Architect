class_name SplatWindow
extends RefCounted
## Görev 14: sliding GPU window of the baked ground (splat planes 0-4 + Low colour) for big worlds. One
## Texture2DArray holds the K x K region cells around the player: layer = slot * PLANES + plane, slot = cell mod K
## (toroidal: a cell keeps its slot while it stays in the window, so moving only uploads the cells that entered).
## Each layer is one region tile of the TilePack ((S + 1)^2 samples, shared edge row: bilinear inside a layer reads
## exactly the whole grid's numbers; the edge sample is the same in both neighbours, so colour, weights and the relief
## normal are continuous across cells). terrain.gdshader win_read() maps world -> (cell, uv) with gradients from the
## continuous position (mip selection does not jump at cell borders). The window recentres on the player's cell
## with HYST m of hysteresis, so the nearest window edge stays >= region - HYST (96 m) away; the terrain chunks reach
## ~56 m. Uploads are frame-budgeted (update(): cells per call, nearest first). Memory: K^2 * 6 layers of (S+1)^2
## RGBA8 + mips (~19 MB at S 256), whatever the world size. Tiles come through the packs' TileStore (owner "gpu").

const K: int = 3
const PLANES: int = 6
const LOW_PLANE: int = 5
const HYST: float = 32.0

var splat: TilePack
var low: TilePack
var side: int = 0
var region: float = 128.0
## World x / z of cell 0's first sample.
var org0: float = 0.0
var tex: Texture2DArray
## Cell key held by each slot (-1 = none yet).
var slot_key: PackedInt64Array = PackedInt64Array()
var center: Vector2i = Vector2i(0x7FFFFFFF, 0x7FFFFFFF)
var pending: PackedInt64Array = PackedInt64Array()
## Stats (tests, logs): cells uploaded, recentres.
var uploads: int = 0
var moves: int = 0
## Tests: keep the layer images on the CPU (sample() mirrors the shader).
var keep_cpu: bool = false
var cpu_layers: Array[Image] = []


## A window over a splat pack (>= 5 planes) and a one-plane Low colour pack of the same grid; null when unusable.
static func create(p_splat: TilePack, p_low: TilePack, p_keep_cpu: bool = false) -> SplatWindow:
	if p_splat == null or p_splat.kind != TilePack.KIND_RGBA8 or p_splat.planes < LOW_PLANE:
		return null
	if p_low != null and (p_low.kind != TilePack.KIND_RGBA8 or p_low.s != p_splat.s or p_low.o != p_splat.o or p_low.n != p_splat.n):
		push_error("splat window: Low colour tiles do not match the splat grid")
		p_low = null
	var w: SplatWindow = SplatWindow.new()
	w.splat = p_splat
	w.low = p_low
	w.side = p_splat.side()
	w.region = p_splat.region
	w.org0 = p_splat.org + float(p_splat.o) * p_splat.cell
	w.keep_cpu = p_keep_cpu
	w.slot_key.resize(K * K)
	w.slot_key.fill(-1)
	var blank: Image = _blank(w.side)
	var imgs: Array[Image] = []
	for i: int in K * K * PLANES:
		imgs.append(blank)
	if p_keep_cpu:
		w.cpu_layers = imgs.duplicate()
	w.tex = Texture2DArray.new()
	w.tex.create_from_images(imgs)
	return w


static func _blank(s: int) -> Image:
	var img: Image = Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return img


func cell_of(v: float) -> int:
	return floori((v - org0) / region)


static func slot_of(key: int) -> int:
	return posmod(WorldSpace.key_x(key), K) + posmod(WorldSpace.key_z(key), K) * K


## Window cell keys (sorted).
func keys() -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			out.append(WorldSpace.cell_key(center.x + dx, center.y + dz))
	out.sort()
	return out


## Follow (x, z): recentre when the point leaves the centre cell by more than HYST, then upload at most `budget`
## pending cells (nearest first; budget < 0 = all). True when the shader uniforms changed (call apply()).
func update(x: float, z: float, budget: int = 1) -> bool:
	var moved: bool = false
	var lo_x: float = org0 + float(center.x) * region
	var lo_z: float = org0 + float(center.y) * region
	if center.x == 0x7FFFFFFF or x < lo_x - HYST or x > lo_x + region + HYST or z < lo_z - HYST or z > lo_z + region + HYST:
		center = Vector2i(cell_of(x), cell_of(z))
		moved = true
		moves += 1
		var want: Array = []
		for k: int in keys():
			if slot_key[slot_of(k)] != k:
				var d: int = maxi(absi(WorldSpace.key_x(k) - cell_of(x)), absi(WorldSpace.key_z(k) - cell_of(z)))
				want.append([d, k])
		want.sort()
		pending = PackedInt64Array()
		for p: Array in want:
			pending.append(int(p[1]))
		var ks: PackedInt64Array = keys()
		splat.store.set_resident("gpu", ks)
		if low != null:
			low.store.set_resident("gpu", ks)
	var n: int = 0
	while not pending.is_empty() and (budget < 0 or n < budget):
		var k: int = pending[0]
		pending.remove_at(0)
		_upload(k)
		n += 1
	return moved


func _upload(key: int) -> void:
	var slot: int = slot_of(key)
	var data: PackedByteArray = splat.tile(key)
	var ldata: PackedByteArray = low.tile(key) if low != null else PackedByteArray()
	var tsz: int = side * side * 4
	for p: int in PLANES:
		var img: Image
		var src: PackedByteArray = ldata if p == LOW_PLANE else data
		var pi: int = 0 if p == LOW_PLANE else p
		if src.size() >= (pi + 1) * tsz:
			img = Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, src.slice(pi * tsz, (pi + 1) * tsz))
			img.generate_mipmaps()
		else:
			img = _blank(side)
		tex.update_layer(img, slot * PLANES + p)
		if keep_cpu:
			cpu_layers[slot * PLANES + p] = img
	slot_key[slot] = key
	uploads += 1


## Shader parameters (terrain.gdshader splat_win*).
func apply(m: ShaderMaterial) -> void:
	m.set_shader_parameter("splat_win", true)
	m.set_shader_parameter("splat_win_tex", tex)
	m.set_shader_parameter("win_map", Vector4(org0, 1.0 / region, float(side - 1), float(K)))
	m.set_shader_parameter("win_c0", Vector2(float(center.x - 1), float(center.y - 1)))


## CPU mirror of terrain.gdshader win_read() at mip 0 (keep_cpu): bilinear RGBA 0..1 of `plane` at (x, z).
func sample(plane: int, x: float, z: float) -> Color:
	var s: float = float(side - 1)
	var fx: float = (x - org0) / region
	var fz: float = (z - org0) / region
	var cx: int = clampi(floori(fx), center.x - 1, center.x + 1)
	var cz: int = clampi(floori(fz), center.y - 1, center.y + 1)
	var px: float = clampf(fx - float(cx), 0.0, 1.0) * s
	var pz: float = clampf(fz - float(cz), 0.0, 1.0) * s
	var img: Image = cpu_layers[slot_of(WorldSpace.cell_key(cx, cz)) * PLANES + plane]
	var ix: int = mini(int(px), side - 2)
	var iz: int = mini(int(pz), side - 2)
	var tx: float = px - float(ix)
	var tz: float = pz - float(iz)
	var a: Color = img.get_pixel(ix, iz).lerp(img.get_pixel(ix + 1, iz), tx)
	var b: Color = img.get_pixel(ix, iz + 1).lerp(img.get_pixel(ix + 1, iz + 1), tx)
	return a.lerp(b, tz)
