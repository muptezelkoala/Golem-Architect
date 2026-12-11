class_name ArtDirector
extends Node3D
## Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the
## WorldEnvironment and the sun, and applies a theme from data/themes/<id>.json. Switching a theme only changes
## uniforms / environment values, so it works live (debug button, --theme a|b|c).

signal theme_changed(id: String)

const THEMES: PackedStringArray = ["s1_forest", "s2_ash", "s3_ruins"]
const TERRAIN_SHADER: Shader = preload("res://render/shaders/terrain.gdshader")
const MODEL_SHADER: Shader = preload("res://render/shaders/model.gdshader")
const GOLEM_SHADER: Shader = preload("res://render/shaders/golem.gdshader")
const TEX: String = "res://assets/gen/tex/"

static var terrain_mat: ShaderMaterial
static var model_mat: ShaderMaterial
static var water_mat: StandardMaterial3D
static var golem_mat: ShaderMaterial
## Materials registered with a theme group: "models" (decor, assets) or "enemy".
static var _groups: Dictionary = {}
static var theme: Dictionary = {}
static var theme_id: String = ""
## 1 = Bone Lord occupation (theme values), 0 = freed (theme "freed" block); linear blend (--corruption).
static var corruption: float = 1.0
## Lighting set of the theme (Aşama 23.7, S3 only: theme "lighting" L1 / L2 / L3; "" = the theme's own values).
## Default: data/art/choices.json lighting.choice or provisionalLighting; debug button / --lighting.
static var lighting_id: String = ""
## Perf diagnosis flags (launch arg --art-diag a,b): noshadow, split1, shadow2k, detail0|detail1|detail2, nofog,
## noadjust. Debug only; the defaults come from quality.
static var diag: PackedStringArray = PackedStringArray()

static var quality: int = 1
var env: Environment
var sun: DirectionalLight3D


## Shared materials (created once; usable without a director, e.g. in tests).
static func ensure_materials() -> void:
	if terrain_mat != null:
		return
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = TERRAIN_SHADER
	model_mat = ShaderMaterial.new()
	model_mat.shader = MODEL_SHADER
	register(model_mat, "models")
	water_mat = StandardMaterial3D.new()
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.7
	water_mat.metallic_specular = 0.2
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	golem_mat = ShaderMaterial.new()
	golem_mat.shader = GOLEM_SHADER
	golem_mat.set_shader_parameter("rock_tex", load(TEX + "rock_albedo.png"))


static func register(m: ShaderMaterial, group: String) -> void:
	if not _groups.has(group):
		_groups[group] = [] as Array[ShaderMaterial]
	var arr: Array[ShaderMaterial] = _groups[group]
	arr.append(m)
	if not theme.is_empty():
		_apply_grade(m, theme.get(group, theme["models"]))
		if group == "enemy":
			var rd: Dictionary = theme.get("readability", {})
			m.set_shader_parameter("rim_glow", float(rd.get("rimGlow", 0.0)))
			m.set_shader_parameter("rim_color", Color(str(rd.get("rimColor", "#8aa4c8"))))
			m.set_shader_parameter("eye_boost", float(rd.get("eyeBoost", 1.0)))


static func _apply_grade(m: ShaderMaterial, g: Dictionary) -> void:
	var base: Dictionary = theme["models"]
	m.set_shader_parameter("art_saturation", float(g.get("saturation", base["saturation"])))
	m.set_shader_parameter("art_tint", Color(str(g.get("tint", base["tint"]))))
	m.set_shader_parameter("art_brightness", float(g.get("brightness", base["brightness"])))
	m.set_shader_parameter("art_grime", float(g.get("grime", base["grime"])))
	m.set_shader_parameter("art_dust", Color(str(g.get("dust", base["dust"]))))
	m.set_shader_parameter("art_dust_amount", float(g.get("dustAmount", base["dustAmount"])))


static func index_of(id: String) -> int:
	return maxi(0, THEMES.find(id))


## "a" / "b" / "c" or a full id -> theme id.
static func resolve(name: String) -> String:
	for t: String in THEMES:
		if t == name or t.begins_with(name + "_"):
			return t
	return THEMES[0]


func setup(p_quality: int, id: String) -> void:
	quality = p_quality
	ensure_materials()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 16.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = not "noadjust" in diag
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	var q: Dictionary = quality_settings()
	var one: bool = int(q["shadowSplits"]) <= 1 or "split1" in diag
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if one else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_shadow_atlas_set_size(2048 if "shadow2k" in diag else int(q["shadowSize"]), true)
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.0
	add_child(sun)
	var vp: Viewport = get_viewport()
	if vp != null:
		var ms: int = int(q["msaa"])
		vp.msaa_3d = Viewport.MSAA_DISABLED if ms == 0 or "nomsaa" in diag else (Viewport.MSAA_2X if ms == 2 else Viewport.MSAA_4X)
		vp.scaling_3d_scale = float(q["scale"])
		for sc: String in ["scale85", "scale75", "scale67"]:
			if sc in diag:
				vp.scaling_3d_scale = float(sc.substr(5)) / 100.0
	apply(id)


## Lighting ids of the current theme (empty: the theme has none).
static func lighting_options() -> Array:
	var l: Dictionary = Data.json("themes/" + theme_id).get("lighting", {})
	return l.get("options", [])


static func default_lighting() -> String:
	var ch: Dictionary = Data.json("art/choices")
	var pick: String = str((ch.get("lighting", {}) as Dictionary).get("choice", ""))
	return pick if pick != "" else str(ch.get("provisionalLighting", "L1"))


## The active lighting set (points, glow, readability, ambientFx, particleTint); {} when the theme has none.
static func lighting() -> Dictionary:
	return theme.get("_lighting", {})


func next_lighting() -> void:
	var opts: Array = lighting_options()
	if opts.is_empty():
		return
	lighting_id = str(opts[(opts.find(lighting_id) + 1) % opts.size()])
	apply(theme_id)


func set_lighting(id: String) -> void:
	lighting_id = id
	apply(theme_id)


## Deep overlay: dictionaries merge, everything else is replaced by b.
static func overlay(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate(true)
	for k: String in b:
		if b[k] is Dictionary and out.get(k) is Dictionary:
			out[k] = overlay(out[k], b[k])
		else:
			out[k] = b[k].duplicate(true) if (b[k] is Dictionary or b[k] is Array) else b[k]
	return out


func next_theme() -> void:
	apply(THEMES[(index_of(theme_id) + 1) % THEMES.size()])


## Default world style: the user's choice (data/art/choices.json style.choice) or the provisional style.
static func default_theme() -> String:
	var ch: Dictionary = Data.json("art/choices")
	var pick: String = str((ch.get("style", {}) as Dictionary).get("choice", ""))
	return pick if pick != "" else str(ch.get("provisionalStyle", THEMES[0]))


## Theme values at the current corruption: occupied values blended toward the "freed" block (numbers, colors).
static func mix(raw: Dictionary, freed: Dictionary, k: float) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	for key: String in freed:
		var a: Variant = out.get(key)
		var b: Variant = freed[key]
		if b is Dictionary and a is Dictionary:
			out[key] = mix(a, b, k)
		elif (b is float or b is int) and (a is float or a is int):
			out[key] = lerpf(float(a), float(b), k)
		elif b is String and a is String and str(b).begins_with("#"):
			out[key] = "#" + Color(str(a)).lerp(Color(str(b)), k).to_html(false)
		elif k >= 0.5:
			out[key] = b
	return out


func set_corruption(c: float) -> void:
	corruption = clampf(c, 0.0, 1.0)
	apply(theme_id)


func apply(id: String) -> void:
	theme_id = resolve(id)
	var raw: Dictionary = Data.json("themes/" + theme_id)
	var lsets: Dictionary = raw.get("lighting", {})
	if lighting_id == "" or not lsets.has(lighting_id):
		lighting_id = default_lighting() if lsets.has(default_lighting()) else ""
	if lighting_id != "":
		raw = overlay(raw, lsets[lighting_id])
		raw["_lighting"] = lsets[lighting_id]
	theme = mix(raw, raw.get("freed", {}), 1.0 - corruption)
	var t: Dictionary = theme["terrain"]
	# Layer slots base / earth / path / veg (shader names sand / earth / gravel / grass), generated textures.
	var layers: Array = t["layers"]
	for i: int in 4:
		var slot: String = ["sand", "earth", "gravel", "grass"][i]
		terrain_mat.set_shader_parameter(slot + "_tex", load(TEX + str(layers[i]) + "_albedo.png"))
		terrain_mat.set_shader_parameter(slot + "_nrm", load(TEX + str(layers[i]) + "_normal.png"))
	for n: String in ["sand", "earth", "gravel", "grass"]:
		terrain_mat.set_shader_parameter(n + "_tint", Color(str(t[n])))
	var gb: Array = t["grassBand"]
	var eb: Array = t["earthBand"]
	terrain_mat.set_shader_parameter("grass_band", Vector3(float(gb[0]), float(gb[1]), float(gb[2])))
	terrain_mat.set_shader_parameter("earth_band", Vector3(float(eb[0]), float(eb[1]), float(eb[2])))
	terrain_mat.set_shader_parameter("uv_scale", float(t["uvScale"]))
	terrain_mat.set_shader_parameter("saturation", float(t["saturation"]))
	terrain_mat.set_shader_parameter("brightness", float(t["brightness"]))
	terrain_mat.set_shader_parameter("normal_depth", float(t["normal"]) if quality > 0 else 0.0)
	var detail: int = int(quality_settings()["terrainDetail"])
	for k: int in 3:
		if ("detail%d" % k) in diag:
			detail = k
	terrain_mat.set_shader_parameter("detail", detail)
	terrain_mat.set_shader_parameter("macro", float(t["macro"]))
	terrain_mat.set_shader_parameter("path_scale", float(t.get("pathScale", 0.14)))
	var em: Dictionary = t.get("ember", {})
	terrain_mat.set_shader_parameter("ember_color", Color(str(em.get("color", "#ff6a20"))))
	terrain_mat.set_shader_parameter("ember_strength", float(em.get("strength", 0.0)))
	for group: String in _groups:
		for m: ShaderMaterial in _groups[group]:
			_apply_grade(m, theme.get(group, theme["models"]))
	var w: Dictionary = theme["water"]
	var wc: Color = Color(str(w["color"]))
	wc.a = float(w["alpha"])
	water_mat.albedo_color = wc
	var g: Dictionary = theme["golem"]
	_apply_grade(golem_mat, theme["models"])
	golem_mat.set_shader_parameter("art_grime", float(g.get("grime", 0.2)))
	golem_mat.set_shader_parameter("art_brightness", float(g.get("brightness", 1.0)))
	golem_mat.set_shader_parameter("art_tint", Color(str(g["tint"])))
	golem_mat.set_shader_parameter("energy_color", Color(str(g["energy"])))
	golem_mat.set_shader_parameter("energy_strength", float(g["energyStrength"]) if bool(g.get("energyOn", false)) else 0.0)
	# Readability in the dark (lighting set): rim glow (emission) on enemies and the golem, eye brightness.
	var rd: Dictionary = theme.get("readability", {})
	golem_mat.set_shader_parameter("rim_glow", float(rd.get("golemRim", 0.0)))
	golem_mat.set_shader_parameter("rim_color", Color(str(rd.get("rimColor", "#8aa4c8"))))
	for m: ShaderMaterial in _groups.get("enemy", []):
		m.set_shader_parameter("rim_glow", float(rd.get("rimGlow", 0.0)))
		m.set_shader_parameter("rim_color", Color(str(rd.get("rimColor", "#8aa4c8"))))
		m.set_shader_parameter("eye_boost", float(rd.get("eyeBoost", 1.0)))
	if env != null:
		_apply_environment()
	theme_changed.emit(theme_id)


func _apply_environment() -> void:
	var bg: Color = Color(str(theme["background"]))
	env.background_color = bg
	var amb: Dictionary = theme["ambient"]
	env.ambient_light_color = Color(str(amb["color"]))
	env.ambient_light_energy = float(amb["energy"])
	var gr: Dictionary = theme["grade"]
	env.tonemap_exposure = float(gr["exposure"])
	env.adjustment_brightness = float(gr["brightness"])
	env.adjustment_contrast = float(gr["contrast"])
	env.adjustment_saturation = float(gr["saturation"])
	var fog: Dictionary = theme["fog"]
	env.fog_enabled = quality > 0 and not "nofog" in diag
	env.fog_light_color = Color(str(fog["color"]))
	env.fog_depth_begin = IsoCamera.DISTANCE + float(fog["near"])
	env.fog_depth_end = IsoCamera.DISTANCE + float(fog["far"])
	env.fog_density = float(fog["density"])
	var s: Dictionary = theme["sun"]
	sun.light_color = Color(str(s["color"]))
	sun.light_energy = float(s["energy"])
	sun.rotation_degrees = Vector3(-float(s["elevation"]), float(s["azimuth"]), 0.0)
	sun.shadow_enabled = bool(s["shadow"]) and quality > 0 and not "noshadow" in diag
	sun.shadow_opacity = float(s["shadowOpacity"])
	sun.directional_shadow_max_distance = float(s["shadowDistance"])


## Render settings for the current quality (data/art/view.json quality).
static func quality_settings() -> Dictionary:
	return Data.json("art/view")["quality"][["low", "medium", "high"][clampi(quality, 0, 2)]]


## Whether models should cast shadows (theme sun shadow + quality).
static func shadows_on(p_quality: int) -> bool:
	return p_quality > 0 and (theme.is_empty() or bool(theme["sun"]["shadow"]))
