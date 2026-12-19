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
## Görev 20h: recentres completed synchronously (finish_now) because the golem reached the shown edge.
var forced: int = 0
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
	var moved: bool = _recentre(x, z)
	if moved:
		shown = center
	var n: int = 0
	while not pending.is_empty() and (budget < 0 or n < budget):
		var k: int = pending[0]
		pending.remove_at(0)
		_upload(k)
		n += 1
	return moved


## Görev 17 (devam): frame-budgeted follow. A recentre prepares the entering cells' layer images on the
## WorkerThreadPool (tile read, Image, mipmaps) and queues the GPU uploads LAYERS_PER_STEP layers per item; the
## shader keeps the previous centre (`shown`) until every entering cell is in, then apply() flips to the new one
## (no mixed frame: only the slots of the leaving edge column / row, >= region - HYST away, are rewritten
## meanwhile). A new recentre before completion makes the older work stale (generation counter).
const LAYERS_PER_STEP: int = 2
## Centre the shader uniforms use (apply()); == center once the window is complete.
var shown: Vector2i = Vector2i(0x7FFFFFFF, 0x7FFFFFFF)
var _mat: ShaderMaterial
var _gen_id: int = 0
var _inflight: int = 0


func stream(x: float, z: float, q: StreamQueue) -> void:
	if not _recentre(x, z):
		return
	var g: int = _gen_id
	var cells: PackedInt64Array = pending
	pending = PackedInt64Array()
	_inflight = cells.size()
	if cells.is_empty():
		_show()
		return
	for k: int in cells:
		q.run_async(_prepare.bind(k), _queue_layers.bind(k, g, q), true)


## True while a streamed recentre is not complete (shader still on the previous centre).
func busy() -> bool:
	return _inflight > 0


## Görev 20h: distance (m) from (x, z) to the nearest edge of the area the shader shows now (the `shown` window;
## 0 outside it). Beyond that edge win_read() clamps to the edge texels: grey streaked ground (tablet walkthrough).
func shown_margin(x: float, z: float) -> float:
	if shown.x == 0x7FFFFFFF:
		return 0.0
	var lo_x: float = org0 + float(shown.x - 1) * region
	var lo_z: float = org0 + float(shown.y - 1) * region
	var span: float = region * float(K)
	return maxf(0.0, minf(minf(x - lo_x, lo_x + span - x), minf(z - lo_z, lo_z + span - z)))


## Görev 20h: complete the current recentre now on the main thread (stale async work is dropped): used when the
## golem gets within the camera's ground reach of the shown window's edge, so the ground is never drawn from
## clamped texels however busy the streaming queue is. A one-off hitch instead of broken ground.
func finish_now() -> void:
	if not busy():
		return
	_gen_id += 1
	_inflight = 0
	for k: int in keys():
		if slot_key[slot_of(k)] != k:
			_upload(k)
	forced += 1
	_show()


func _recentre(x: float, z: float) -> bool:
	var lo_x: float = org0 + float(center.x) * region
	var lo_z: float = org0 + float(center.y) * region
	if not (center.x == 0x7FFFFFFF or x < lo_x - HYST or x > lo_x + region + HYST or z < lo_z - HYST or z > lo_z + region + HYST):
		return false
	center = Vector2i(cell_of(x), cell_of(z))
	moves += 1
	_gen_id += 1
	_inflight = 0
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
	return true


## The PLANES layer images of cell `key` (thread-safe: TileStore reads, Image work only).
func _prepare(key: int) -> Array[Image]:
	var data: PackedByteArray = splat.tile(key)
	var ldata: PackedByteArray = low.tile(key) if low != null else PackedByteArray()
	var tsz: int = side * side * 4
	var out: Array[Image] = []
	for p: int in PLANES:
		var img: Image
		var src: PackedByteArray = ldata if p == LOW_PLANE else data
		var pi: int = 0 if p == LOW_PLANE else p
		if src.size() >= (pi + 1) * tsz:
			img = Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, src.slice(pi * tsz, (pi + 1) * tsz))
			img.generate_mipmaps()
		else:
			img = _blank(side)
		out.append(img)
	return out


func _queue_layers(imgs: Array, key: int, g: int, q: StreamQueue) -> void:
	if g != _gen_id:
		return
	var p: int = 0
	while p < PLANES:
		q.push(_put_layers.bind(imgs, key, g, p, mini(p + LAYERS_PER_STEP, PLANES)), true)
		p += LAYERS_PER_STEP
	q.push(_cell_done.bind(key, g), true)


func _put_layers(imgs: Array, key: int, g: int, p0: int, p1: int) -> void:
	if g != _gen_id:
		return
	var slot: int = slot_of(key)
	# the slot no longer holds its old cell once a layer is rewritten (a recentre back before _cell_done re-uploads it)
	slot_key[slot] = -1
	for p: int in range(p0, p1):
		var img: Image = imgs[p]
		tex.update_layer(img, slot * PLANES + p)
		if keep_cpu:
			cpu_layers[slot * PLANES + p] = img


func _cell_done(key: int, g: int) -> void:
	if g != _gen_id:
		return
	slot_key[slot_of(key)] = key
	uploads += 1
	_inflight -= 1
	if _inflight == 0:
		_show()


func _show() -> void:
	shown = center
	if _mat != null:
		apply(_mat)


func _upload(key: int) -> void:
	var slot: int = slot_of(key)
	var imgs: Array[Image] = _prepare(key)
	for p: int in PLANES:
		tex.update_layer(imgs[p], slot * PLANES + p)
		if keep_cpu:
			cpu_layers[slot * PLANES + p] = imgs[p]
	slot_key[slot] = key
	uploads += 1


## Shader parameters (terrain.gdshader splat_win*); remembered for the streamed flips.
func apply(m: ShaderMaterial) -> void:
	_mat = m
	m.set_shader_parameter("splat_win", true)
	m.set_shader_parameter("splat_win_tex", tex)
	m.set_shader_parameter("win_map", Vector4(org0, 1.0 / region, float(side - 1), float(K)))
	m.set_shader_parameter("win_c0", Vector2(float(shown.x - 1), float(shown.y - 1)))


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
