class_name RenderFx
extends RefCounted
## Aşama 30.5+31 light / render upgrade helpers (render only; data/art/daynight.json "render", data/art/view.json quality):
## - colour grading LUT (16³ Texture3D) from the hour's "lut" keys (lift = shadow tone, gain = highlight tone,
##   saturation, contrast), rebuilt only when the blended values change;
## - static reflection probes (village, camps, bridge; captured once, intensity follows day / night);
## - renderer query (Forward+ extras: SSAO only there).

const LUT_N: int = 16

static var _lut_key: String = ""
static var _lut_tex: ImageTexture3D
static var _probes: Array[ReflectionProbe] = []
static var _probe_k: float = -1.0


static func forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static var _rc: Dictionary = {}


static func render_cfg() -> Dictionary:
	if _rc.is_empty():
		_rc = (DataStore.load_json("art/daynight") as Dictionary).get("render", {})
	return _rc


## Colour grading LUT for blended "lut" values {lift, gain, sat, contrast}; null = identity (no lut keys).
static func lut_for(v: Dictionary) -> ImageTexture3D:
	if v.is_empty():
		return null
	var lift: Color = Color(str(v.get("lift", "#000000")))
	var gain: Color = Color(str(v.get("gain", "#ffffff")))
	var sat: float = float(v.get("sat", 1.0))
	var con: float = float(v.get("contrast", 1.0))
	var key: String = "%s|%s|%.3f|%.3f" % [lift.to_html(false), gain.to_html(false), sat, con]
	if key == _lut_key and _lut_tex != null:
		return _lut_tex
	_lut_key = key
	var imgs: Array[Image] = []
	for b: int in LUT_N:
		var img: Image = Image.create(LUT_N, LUT_N, false, Image.FORMAT_RGB8)
		for g: int in LUT_N:
			for r: int in LUT_N:
				var c: Vector3 = Vector3(float(r), float(g), float(b)) / float(LUT_N - 1)
				var l0: float = c.dot(Vector3(0.2126, 0.7152, 0.0722))
				# warm bright pixels (fire, torches) keep their hue and saturation: the cool grade is for the world, not the flame
				var warm: float = smoothstep(0.35, 0.75, l0) * clampf((c.x - c.z) * 3.0, 0.0, 1.0)
				# split tone: shadows towards lift, highlights towards gain (gain fades out on warm highlights)
				var g3: Vector3 = Vector3(gain.r, gain.g, gain.b).lerp(Vector3.ONE, warm)
				c = Vector3(lift.r, lift.g, lift.b) + c * (g3 - Vector3(lift.r, lift.g, lift.b))
				# gentle S contrast around mid grey
				c = (c - Vector3(0.5, 0.5, 0.5)) * con + Vector3(0.5, 0.5, 0.5)
				var l: float = c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3(l, l, l).lerp(c, lerpf(sat, 1.1, warm))
				img.set_pixel(r, g, Color(clampf(c.x, 0.0, 1.0), clampf(c.y, 0.0, 1.0), clampf(c.z, 0.0, 1.0)))
		imgs.append(img)
	if _lut_tex == null:
		_lut_tex = ImageTexture3D.new()
		_lut_tex.create(Image.FORMAT_RGB8, LUT_N, LUT_N, LUT_N, false, imgs)
	else:
		_lut_tex.update(imgs)
	return _lut_tex


## Static reflection probes at the village, the camps and the bridges (quality reflection >= 2). Captured once.
static func add_probes(parent: Node3D, gen: WorldGen, quality_cfg: Dictionary) -> void:
	_probes.clear()
	if int(quality_cfg.get("reflection", 0)) < 2 or "noprobe" in ArtDirector.diag:
		return
	var pc: Dictionary = render_cfg().get("probes", {})
	var size: Array = pc.get("size", [44, 14, 44])
	var at: Array[Vector3] = []
	var v: Dictionary = gen.world_def["village"]
	at.append(Vector3(float(v["x"]), 0.0, float(v["z"])))
	for c: Dictionary in gen.camps:
		at.append(Vector3(float(c["x"]), 0.0, float(c["z"])))
	for b: Terrain.Bridge in gen.terrain.bridges:
		at.append(Vector3(b.x, b.deck_y, b.z))
	for p: Vector3 in at:
		gen.terrain.sample(p.x, p.z)
		var rp: ReflectionProbe = ReflectionProbe.new()
		rp.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
		rp.position = Vector3(p.x, maxf(gen.terrain.out_h, p.y) + 2.5, p.z)
		rp.origin_offset = Vector3(0.0, 0.0, 0.0)
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.box_projection = true
		rp.max_distance = float(pc.get("maxDistance", 80.0))
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		rp.intensity = float(pc.get("intensityDay", 0.7))
		rp.blend_distance = 4.0
		parent.add_child(rp)
		_probes.append(rp)


## Probe intensity by daylight (0 = night .. 1 = day).
static func set_probe_light(day: float) -> void:
	if _probes.is_empty():
		return
	var pc: Dictionary = render_cfg().get("probes", {})
	var k: float = lerpf(float(pc.get("intensityNight", 0.3)), float(pc.get("intensityDay", 0.7)), clampf(day, 0.0, 1.0))
	# a probe property change may re-capture it: only in steps of 0.05
	if absf(k - _probe_k) < 0.05:
		return
	_probe_k = k
	for rp: ReflectionProbe in _probes:
		if is_instance_valid(rp):
			rp.intensity = k
