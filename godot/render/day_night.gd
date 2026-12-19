class_name DayNight
extends Node
## Day-night cycle (Aşama 23.8; render only, no gameplay effect): time of day drives the one DirectionalLight (sun by
## day, moon by night; angle, colour, energy, soft shadow), ambient light, depth fog, sky (render/shaders/sky.gdshader:
## gradient, sun / moon disc, stars, clouds), ACES exposure, glow (bloom), fire light strength, dust motes (Aşama 23.9: no light-shaft
## cards, no fog panels), rim light on the golem and enemies, drifting cloud shadows on the terrain
## (global shader uniforms cloud_offset / cloud_shadow) and a lens flare card when the low sun is ahead of the camera.
## Curves: data/art/daynight.json (keys by hour, linear). Readability floor: ambient and rim never below
## readabilityFloor (the darkest night still shows the golem, enemies, road and interaction points).
## Saved with the golem (Save.save_golem timeOfDay); debug: --time H, --time-scale K, the debug slider / speed button.

static var hour: float = -1.0
static var time_scale: float = 1.0
## Light direction step in degrees (shadow stability).
const SHADOW_STEP: float = 0.75
var _el: float = -999.0
var _az: float = -999.0

var cfg: Dictionary = {}
var _art: ArtDirector
var _lights: SceneLights
var _vfx: VfxView
var _cam: Camera3D
var _sky_mat: ShaderMaterial
var _flare: ColorRect
var _flare_mat: ShaderMaterial
var _sky_t: float = 0.0
var _cloud: Vector2 = Vector2.ZERO
## Last sampled values (bench, debug).
var now: Dictionary = {}


static func start_hour() -> float:
	return float(Data.json("art/daynight")["startHour"])


func setup(art: ArtDirector, lights: SceneLights, vfx: VfxView, cam: Camera3D, overlay_parent: Node) -> void:
	cfg = Data.json("art/daynight")
	_art = art
	_lights = lights
	_vfx = vfx
	_cam = cam
	if hour < 0.0:
		hour = start_hour()
	var env: Environment = art.env
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://render/shaders/sky.gdshader")
	var sky: Sky = Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	# Aşama 30.5+31: ambient = key colour blended with the day-night sky (consistent with the sky at every hour);
	# reflections from the sky radiance on Medium / High (wet ground, metal, water), probes at village / camps / bridge.
	var rc: Dictionary = RenderFx.render_cfg()
	var refl: int = int(ArtDirector.quality_settings().get("reflection", 0))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = float(rc.get("ambientSky", 0.0))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if refl >= 1 and not "norefl" in ArtDirector.diag else Environment.REFLECTION_SOURCE_DISABLED
	env.adjustment_enabled = true
	env.fog_sky_affect = 0.0
	var q: int = int(ArtDirector.quality_settings().get("softShadow", ArtDirector.quality))
	env.glow_enabled = bool(ArtDirector.quality_settings().get("glow", q > 0)) and not "noglow" in ArtDirector.diag
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Glow only on truly bright sources (Aşama 23.9): HDR > 1.25 (sun / moon disc, fire, spell / spark particles);
	# lit surfaces stay below it, so no milky bloom over the ground.
	env.glow_hdr_threshold = 1.25
	env.glow_hdr_scale = 1.5
	env.glow_hdr_luminance_cap = 8.0
	env.glow_bloom = 0.0
	for i: int in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 4] else 0.0)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if q >= 2 else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if q == 1 else RenderingServer.SHADOW_QUALITY_HARD))
	if overlay_parent != null:
		var cl: CanvasLayer = CanvasLayer.new()
		cl.layer = 0
		cl.name = "lens_flare"
		overlay_parent.add_child(cl)
		_flare = ColorRect.new()
		_flare.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flare.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flare_mat = ShaderMaterial.new()
		_flare_mat.shader = load("res://render/shaders/lens_flare.gdshader")
		_flare.material = _flare_mat
		_flare.visible = false
		cl.add_child(_flare)
	apply_now(true)


func _process(delta: float) -> void:
	if cfg.is_empty() or Sim.paused:
		return
	hour = fposmod(hour + delta * 24.0 / float(cfg["daySec"]) * time_scale, 24.0)
	_cloud += Vector2(0.006, 0.0025) * delta * maxf(1.0, time_scale * 0.2)
	_sky_t += delta
	apply_now(_sky_t >= 0.25)


## Values of the curves at hour h (linear between keys; colours lerp in sRGB).
func sample(h: float) -> Dictionary:
	var keys: Array = cfg["keys"]
	var a: Dictionary = keys[0]
	var b: Dictionary = keys[0]
	for i: int in keys.size():
		if float(keys[i]["h"]) <= h:
			a = keys[i]
			b = keys[(i + 1) % keys.size()]
	var ha: float = float(a["h"])
	var hb: float = float(b["h"])
	if hb <= ha:
		hb += 24.0
	var t: float = clampf((h - ha) / maxf(0.001, hb - ha), 0.0, 1.0)
	# Aşama 23.9: smoothstep between keys (no slope kinks at the keys: colour and light change without jumps).
	return _lerp(a, b, t * t * (3.0 - 2.0 * t))


static func _lerp(a: Variant, b: Variant, t: float) -> Variant:
	if a is Dictionary:
		var out: Dictionary = {}
		for k: String in a:
			out[k] = _lerp(a[k], (b as Dictionary).get(k, a[k]), t)
		return out
	if a is Array:
		var arr: Array = []
		for i: int in (a as Array).size():
			arr.append(_lerp(a[i], b[i], t))
		return arr
	if a is String and str(a).begins_with("#"):
		return "#" + Color(str(a)).lerp(Color(str(b)), t).to_html(false)
	if a is float or a is int:
		return lerpf(float(a), float(b), t)
	return a


## Direction of the active light: [elevation deg, azimuth deg, is_moon, switch fade].
func light_angles(h: float) -> Array:
	var s: Dictionary = cfg["sun"]
	var m: Dictionary = cfg["moon"]
	var rise: float = float(s["rise"])
	var set_h: float = float(s["set"])
	# Horizon switch: the light fades out and back in over switchFade hours (smoothstep, no brightness jump).
	var fade: float = minf(smoothstep(0.0, float(cfg["switchFade"]), absf(h - rise)), smoothstep(0.0, float(cfg["switchFade"]), absf(h - set_h)))
	if h >= rise and h < set_h:
		var t: float = (h - rise) / (set_h - rise)
		return [maxf(float(s["minElevation"]), sin(t * PI) * float(s["maxElevation"])), lerpf(float(s["azimuthFrom"]), float(s["azimuthTo"]), t), false, fade]
	var tn: float = fposmod(h - set_h, 24.0) / (24.0 - (set_h - rise))
	return [maxf(float(m["minElevation"]), sin(tn * PI) * float(m["maxElevation"])), lerpf(float(m["azimuthFrom"]), float(m["azimuthTo"]), tn), true, fade]


func apply_now(sky_too: bool) -> void:
	var v: Dictionary = sample(hour)
	now = v
	var env: Environment = _art.env
	var sun: DirectionalLight3D = _art.sun
	var ang: Array = light_angles(hour)
	var moon: bool = ang[2]
	var lc: Array = v["light"]
	sun.light_color = Color(str(lc[0]))
	sun.light_energy = float(lc[1]) * float(ang[3])
	# Shadow stability (Aşama 23.9): the light direction moves in SHADOW_STEP° steps, not every frame (a continuously
	# turning light re-projects the shadow map each frame: crawling / shimmering edges).
	var el: float = snappedf(float(ang[0]), SHADOW_STEP)
	var az: float = snappedf(float(ang[1]), SHADOW_STEP)
	if not is_equal_approx(el, _el) or not is_equal_approx(az, _az):
		_el = el
		_az = az
		sun.rotation_degrees = Vector3(-el, az, 0.0)
	sun.light_angular_distance = float(cfg["moon" if moon else "sun"]["angular"])
	sun.shadow_opacity = float(v["shadow"])
	var fl: Dictionary = cfg["readabilityFloor"]
	var am: Array = v["ambient"]
	env.ambient_light_color = Color(str(am[0]))
	# Aşama 30.5+31: while the key light switches sun <-> moon (fade < 1) the ambient fills in, so dusk is never darker
	# than night (render.switchAmbient).
	var sw: float = 1.0 + (1.0 - float(ang[3])) * float(RenderFx.render_cfg().get("switchAmbient", 0.0))
	env.ambient_light_energy = maxf(float(am[1]) * sw, float(fl["ambient"]))
	var fog: Array = v["fog"]
	env.fog_light_color = Color(str(fog[0]))
	env.fog_depth_begin = IsoCamera.distance + float(fog[1])
	env.fog_depth_end = IsoCamera.distance + float(fog[2])
	env.fog_density = float(fog[3])
	# Height fog (Aşama 27): denser below heightFog.height (valleys, river bed), stronger at night.
	var hf: Dictionary = ArtDirector.theme.get("heightFog", {})
	if not hf.is_empty():
		var night: float = clampf((float(v["fire"]) - 0.35) / 0.65, 0.0, 1.0)
		env.fog_height = float(hf["height"])
		env.fog_height_density = float(hf["density"]) * lerpf(float(hf.get("dayScale", 0.5)), 1.0, night)
	env.tonemap_exposure = float(v["exposure"])
	# Aşama 31.1 ground mist colour / strength by hour (cold at dusk and night, pale grey by day).
	if v.has("mist") and ArtDirector.mist_mat != null:
		var mi: Array = v["mist"]
		ArtDirector.mist_mat.set_shader_parameter("mist_color", Color(str(mi[0])))
		ArtDirector.mist_mat.set_shader_parameter("density", float(mi[1]) * float(ArtDirector.quality_settings().get("mist", 0.0)))
	env.glow_intensity = float(v["glow"])
	# Aşama 30.5+31: colour grading LUT blended by hour (day / dusk / night), reflection probe strength by daylight.
	if not "nolut" in ArtDirector.diag and bool(ArtDirector.quality_settings().get("colorGrade", true)):
		env.adjustment_color_correction = RenderFx.lut_for(v.get("lut", {}))
	elif not "nolut" in ArtDirector.diag:
		env.adjustment_color_correction = null  # Görev 09: colour grading off (graphics colorGrade)
	RenderFx.set_probe_light(1.0 - float(v["stars"]))
	var rim: float = maxf(float(v["rim"]), float(fl["rim"]))
	for m: ShaderMaterial in ArtDirector._groups.get("enemy", []):
		m.set_shader_parameter("rim_glow", rim)
	# Existing daylight curve, no per-window lights.
	var windows: ShaderMaterial = ArtDirector._pbr.get("hearth_occlusion")
	if windows != null:
		windows.set_shader_parameter("window_gain", smoothstep(0.28, 0.96, float(v["fire"])) * 0.88 + 0.12)
	if _lights != null:
		_lights.fire_scale = float(v["fire"])
	if _vfx != null:
		_vfx.ambient_scale["motes"] = float(v["motes"])
		# Aşama 31.1 hanging particles: ash / dust by day and dusk, insects at night (rates × quality "particles").
		var pq: float = float(ArtDirector.quality_settings().get("particles", 1.0))
		var pt: Dictionary = v.get("particles", {})
		for pk: String in pt:
			_vfx.ambient_scale[pk] = float(pt[pk]) * pq
	RenderingServer.global_shader_parameter_set("cloud_offset", _cloud)
	RenderingServer.global_shader_parameter_set("cloud_shadow", float(v["cloudShadow"]) if bool(ArtDirector.quality_settings().get("cloudShadow", true)) else 0.0)
	if sky_too:
		_sky_t = 0.0
		var sk: Array = v["sky"]
		_sky_mat.set_shader_parameter("top_color", Color(str(sk[0])))
		_sky_mat.set_shader_parameter("horizon_color", Color(str(sk[1])))
		_sky_mat.set_shader_parameter("cloud_color", Color(str(sk[2])).darkened(0.35 if moon else 0.0))
		_sky_mat.set_shader_parameter("stars", float(v["stars"]))
		_sky_mat.set_shader_parameter("clouds", float(v["clouds"]))
		_sky_mat.set_shader_parameter("cloud_offset", _cloud * 8.0)
		_sky_mat.set_shader_parameter("moon", 1.0 if moon else 0.0)
		_sky_mat.set_shader_parameter("disc_color", Color("#dfe6f2") if moon else Color("#fff0d8"))
	_update_flare(float(v["flare"]), moon, float(ang[0]))


func _update_flare(k: float, moon: bool, elev: float) -> void:
	if _flare == null or _cam == null:
		return
	var l: Vector3 = _art.sun.global_transform.basis.z
	var b: Basis = _cam.global_transform.basis
	var fwd: Vector3 = -b.z
	var fh: Vector2 = Vector2(fwd.x, fwd.z).normalized()
	var lh: Vector2 = Vector2(l.x, l.z).normalized()
	var ahead: float = fh.dot(lh)
	var s: float = 0.0 if moon else k * smoothstep(0.2, 0.9, ahead) * (1.0 - smoothstep(8.0, 30.0, elev)) * float(_art.sun.light_energy > 0.2)
	_flare.visible = s > 0.01
	if _flare.visible:
		var sz: Vector2 = _flare.get_viewport_rect().size
		_flare_mat.set_shader_parameter("aspect", sz.x / maxf(1.0, sz.y))
		_flare_mat.set_shader_parameter("sun_uv", Vector2(0.5 + l.dot(b.x) * 0.8, -0.08))
		_flare_mat.set_shader_parameter("strength", s)


## Debug: hour slider + speed button (top right).
func debug_ui(parent: Control, at: Vector2) -> void:
	var lab: Label = Label.new()
	lab.position = at
	lab.add_theme_font_size_override("font_size", 20)
	lab.add_theme_color_override("font_color", Color("#d2d6dc"))
	parent.add_child(lab)
	var sl: HSlider = HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 24.0
	sl.step = 0.1
	sl.value = hour
	sl.position = at + Vector2(0, 30)
	sl.size = Vector2(300, 48)
	sl.focus_mode = Control.FOCUS_NONE
	parent.add_child(sl)
	sl.value_changed.connect(func(val: float) -> void:
		hour = val
		apply_now(true))
	var sp: Button = Button.new()
	sp.position = at + Vector2(0, 84)
	sp.size = Vector2(160, 52)
	sp.focus_mode = Control.FOCUS_NONE
	sp.add_theme_font_size_override("font_size", 20)
	parent.add_child(sp)
	var speeds: Array = [1.0, 10.0, 60.0, 0.0]
	sp.text = tr("debug.speed") % "x1"
	sp.pressed.connect(func() -> void:
		time_scale = speeds[(speeds.find(time_scale) + 1) % speeds.size()]
		sp.text = tr("debug.speed") % ("x%d" % int(time_scale) if time_scale > 0.0 else "||"))
	var t: Timer = Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	parent.add_child(t)
	t.timeout.connect(func() -> void:
		lab.text = tr("debug.time") % ("%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)])
		if not sl.has_focus():
			sl.set_value_no_signal(hour))
