class_name ArtDirector
extends Node3D
## Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the
## WorldEnvironment and the sun, and applies the one world look from data/themes/world.json (Aşama 23.8: a single
## dark gothic-heath language; styles S1/S2, lighting sets and model variants removed). Corruption blends toward the
## theme's "freed" block; the day-night cycle (render/day_night.gd) drives sun / sky / fog / exposure on top.

signal theme_changed(id: String)
## Görev 20f: only the corruption grade moved (set_corruption: ambient / background / fog / grade / sun of the "freed"
## block); the models, decor and lights stay. theme_changed rebuilt the whole world art at each 5 % step (Realme 8:
## ~5 s freeze per step, ~20 steps after the village raid).
signal grade_changed
## Görev 09: graphics values changed in game (apply_live): views that read them per world re-read the live ones.
signal live_changed

const THEME: String = "world"
const TERRAIN_SHADER: Shader = preload("res://render/shaders/terrain.gdshader")
const MODEL_SHADER: Shader = preload("res://render/shaders/model.gdshader")
const TEX: String = "res://assets/gen/tex/"
## Aşama 28 PBR families (tools/art/make-pbr -> assets/gen/pbr; data/art/pbr.json).
const PBR_SHADER: Shader = preload("res://render/shaders/pbr.gdshader")
const PBR_TEX: String = "res://assets/gen/pbr/tex/"
## Aşama 30.5+31 CC0 material library (tools/assets/process.py, docs/art/MATERIALS.md).
const LIB: String = "res://assets/materials/"

static var terrain_mat: ShaderMaterial
static var model_mat: ShaderMaterial
## Aşama 31.1 ground mist sheets (render/shaders/fog_sheet.gdshader; colour per hour from DayNight, fires from SceneLights).
static var mist_mat: ShaderMaterial
## Aşama 29: model material with the foreground dither around the golem (trees, houses only).
static var occluder_mat: ShaderMaterial
## Aşama 30: river / pond surface shader (render/shaders/water.gdshader).
static var water_mat: ShaderMaterial
static var golem_mat: ShaderMaterial
## Aşama 27: model shader with the cloth sway on (Legion / village banners).
static var banner_mat: ShaderMaterial
## Materials registered with a theme group: "models" (decor, assets) or "enemy".
static var _groups: Dictionary = {}
static var _pbr: Dictionary = {}
static var theme: Dictionary = {}
static var theme_id: String = ""
## 1 = Bone Lord occupation (theme values), 0 = freed (theme "freed" block); linear blend (--corruption).
static var corruption: float = 1.0
## Perf diagnosis flags (launch arg --art-diag a,b): noshadow, split1, shadow2k, detail0|detail1|detail2, nofog,
## noadjust, noclutter (Aşama 29 ground cover); Aşama 30.5+31: agx|aces, nolut, norefl, nossao, noprobe, nolocalsh; Aşama 32.3b-2:
## nocover / nocover2 (cover off), lb / nolb (Low colour map: baked cover LB or plain L0). Debug only; the defaults come from quality.
static var diag: PackedStringArray = PackedStringArray()

## Legacy quality class (Graphics.tier_class: 0 Minimum / Low, 1 Medium, 2 High / Ultra) for the older branches.
static var quality: int = 1
## Görev 09: graphics tier (Graphics.TIERS index) and the resolved render settings of this world (Graphics.resolve);
## quality_settings() returns them. `applied` = the player-facing values in effect (checked against Settings).
static var tier: int = 2
## The ArtDirector of the running world (Görev 09: Settings window live changes).
static var current: ArtDirector
static var gfx: Dictionary = {}
static var applied: Dictionary = {}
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
	mist_mat = ShaderMaterial.new()
	mist_mat.shader = load("res://render/shaders/fog_sheet.gdshader")
	mist_mat.render_priority = 1
	register(model_mat, "models")
	occluder_mat = ShaderMaterial.new()
	occluder_mat.shader = load("res://render/shaders/model_occluder.gdshader")
	register(occluder_mat, "models")
	banner_mat = ShaderMaterial.new()
	banner_mat.shader = MODEL_SHADER
	banner_mat.set_shader_parameter("sway", 1.0)
	register(banner_mat, "models")
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://render/shaders/water.gdshader")
	# Aşama 28: the golem is a PBR hero asset (tools/art/blender/golem.py: baked atlas, no triplanar). Its theme
	# values at creation: the main menu preview draws it before any apply().
	golem_mat = pbr_mat("golem")
	var tm: Dictionary = _json("res://data/themes/world.json")
	if tm.has("golem"):
		_apply_grade(golem_mat, tm["golem"], tm["models"])


## PBR family material (Aşama 28): one per family, shared by every model whose glTF surface is named after it
## (stone_brick, wood, metal, rock, props_trim, cloth, bone, golem). Settings: data/art/pbr.json families.
static func pbr_mat(family: String, occlude: bool = false) -> ShaderMaterial:
	var key := family + ("_occlusion" if occlude else "")
	if _pbr.has(key):
		return _pbr[key]
	var fams: Dictionary = (_json("res://data/art/pbr.json") as Dictionary).get("families", {})
	var f: Dictionary = fams.get(family, fams.get("stone_brick", {}))
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/pbr_occluder.gdshader") if occlude else PBR_SHADER
	var t: String = str(f.get("tex", family))
	var lib: String = str(f.get("lib", ""))
	for k: String in ["albedo", "normal", "orm"]:
		# Aşama 30.5+31: "lib" = CC0 library material (assets/materials/<lib>/), else the generated family set.
		var path: String = (LIB + lib + "/" + k + ".webp") if lib != "" else PBR_TEX + t + "_" + k + ".png"
		if ResourceLoader.exists(path):
			m.set_shader_parameter(k + "_tex", load(path))
	var uvs: float = float(f.get("uvScale", 1.0))
	m.set_shader_parameter("uv_scale", Vector2(uvs, uvs))
	m.set_shader_parameter("normal_strength", float(f.get("normal", 1.0)))
	m.set_shader_parameter("rough_mul", float(f.get("roughMul", 1.0)))
	m.set_shader_parameter("rough_add", float(f.get("roughAdd", 0.0)))
	m.set_shader_parameter("metal_mul", float(f.get("metalMul", 1.0)))
	m.set_shader_parameter("ao_albedo", float(f.get("aoAlbedo", 0.6)))
	m.set_shader_parameter("specular", float(f.get("specular", 0.35)))
	if f.has("emission"):
		var glow: Array = f["emission"]
		m.set_shader_parameter("glow_color", Vector3(glow[0], glow[1], glow[2]))
	if f.get("sway", false):
		m.set_shader_parameter("sway", true)
	if f.has("moss"):
		m.set_shader_parameter("moss_color", Color(str(f["moss"])))
	_pbr_quality(m)
	_pbr[key] = m
	var group: String = str(f.get("group", "pbr"))
	if group == "golem":
		return m
	if theme.is_empty():
		# Main menu / tests: the theme's grade straight from the file (no apply() yet).
		var tm: Dictionary = _json("res://data/themes/world.json")
		if tm.has("models"):
			_apply_grade(m, tm.get(group, tm["models"]), tm["models"])
	register(m, group)
	return m


static func _pbr_quality(m: ShaderMaterial) -> void:
	# Low quality: no normal maps (albedo + ORM only).
	m.set_shader_parameter("use_normal", quality > 0)


static func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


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


static func _apply_grade(m: ShaderMaterial, g: Dictionary, base0: Dictionary = {}) -> void:
	var base: Dictionary = base0 if not base0.is_empty() else theme["models"]
	m.set_shader_parameter("art_saturation", float(g.get("saturation", base["saturation"])))
	m.set_shader_parameter("art_tint", Color(str(g.get("tint", base["tint"]))))
	m.set_shader_parameter("art_brightness", float(g.get("brightness", base["brightness"])))
	m.set_shader_parameter("art_grime", float(g.get("grime", base["grime"])))
	m.set_shader_parameter("art_dust", Color(str(g.get("dust", base["dust"]))))
	m.set_shader_parameter("art_dust_amount", float(g.get("dustAmount", base["dustAmount"])))


## Görev 09: p_tier = graphics tier (Graphics.TIERS); e = its player-facing values (Settings.graphics() for the stored
## tier, else the preset). quality = the legacy class of the tier.
func setup(p_tier: int, e: Dictionary = {}) -> void:
	current = self
	tier = clampi(p_tier, 0, Graphics.TIERS.size() - 1)
	quality = Graphics.tier_class(tier)
	applied = e.duplicate() if not e.is_empty() else Graphics.preset(tier)
	gfx = Graphics.resolve(applied, tier)
	ensure_materials()
	# Materials outlive a scene reload (quality change): refresh the quality-dependent PBR switches.
	for fam: String in _pbr:
		_pbr_quality(_pbr[fam])
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Aşama 30.5+31: tone mapper from data (AgX: softer highlight roll-off, no hue skew on fire; ACES kept as option).
	var rc: Dictionary = RenderFx.render_cfg()
	var tm: String = "agx" if "agx" in diag else ("aces" if "aces" in diag else str(rc.get("tonemap", "aces")))
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if tm == "agx" else Environment.TONE_MAPPER_ACES
	env.tonemap_white = float(rc.get("tonemapWhite", 16.0))
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = not "noadjust" in diag
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	var q: Dictionary = quality_settings()
	var rc2: Dictionary = RenderFx.render_cfg()
	# Aşama 30.5+31: cascades fitted to the fixed game camera (near the golem sharp, far soft), split blend on High,
	# bias tuned against acne / peter-panning (daynight.json render.shadow).
	var sh: Dictionary = rc2.get("shadow", {})
	sun.directional_shadow_split_1 = float(sh.get("split1", 0.1))
	sun.directional_shadow_split_2 = float(sh.get("split2", 0.2))
	sun.directional_shadow_split_3 = float(sh.get("split3", 0.5))
	sun.directional_shadow_fade_start = float(sh.get("fadeStart", 0.8))
	sun.shadow_bias = float(sh.get("bias", 0.12))
	sun.shadow_normal_bias = float(sh.get("normalBias", 2.0))
	# Forward+ only: SSAO on High (Mobile has none; there the ground gets baked contact AO, PBR models baked AO).
	var ss: Dictionary = rc2.get("ssao", {})
	env.ssao_enabled = RenderFx.forward_plus() and bool(q.get("ssao", false)) and not "nossao" in diag
	env.ssao_radius = float(ss.get("radius", 1.4))
	env.ssao_intensity = float(ss.get("intensity", 1.6))
	env.ssao_power = float(ss.get("power", 1.4))
	env.ssao_detail = float(ss.get("detail", 0.5))
	env.ssao_light_affect = float(ss.get("lightAffect", 0.1))
	add_child(sun)
	apply_render()
	if OS.is_debug_build() and get_viewport() != null:
		_print_view.call_deferred(get_viewport())
	apply()


## Görev 09: the live part of the graphics settings (also at setup): 3D scale + upscaler + dynamic resolution, frame
## cap, anti-aliasing, texture mip bias + anisotropy, sun shadows, fog, terrain shader path. Debug diag flags win.
func apply_render() -> void:
	var q: Dictionary = quality_settings()
	var splits: int = 1 if "split1" in diag else int(q["shadowSplits"])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if splits <= 1 else (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if splits == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	RenderingServer.directional_shadow_atlas_set_size(2048 if "shadow2k" in diag else int(q["shadowSize"]), true)
	sun.directional_shadow_blend_splits = bool(q.get("shadowBlend", false))
	Engine.max_fps = int(q.get("fpsCap", 0)) if not "nofpscap" in diag else 0
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var ms: int = int(q["msaa"])
	vp.msaa_3d = Viewport.MSAA_DISABLED if ms == 0 or "nomsaa" in diag else (Viewport.MSAA_2X if ms == 2 else Viewport.MSAA_4X)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(q.get("fxaa", false)) else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.texture_mipmap_bias = float(q.get("mipBias", 0.0))
	var an: int = int(q.get("aniso", 0))
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED if an <= 1 else (Viewport.ANISOTROPY_2X if an == 2 else (Viewport.ANISOTROPY_4X if an == 4 else (Viewport.ANISOTROPY_8X if an == 8 else Viewport.ANISOTROPY_16X)))
	# 3D scale is relative to the window (= screen on Android; canvas_items stretch: the 1920x1200 base is only the
	# logical 2D size, UI draws at full window resolution). Mobile only supports bilinear below native resolution.
	var sc: float = float(q["scale"])
	var fixed: bool = "noautoscale" in diag
	for d: String in ["scale85", "scale75", "scale67"]:
		if d in diag:
			sc = float(d.substr(5)) / 100.0
			fixed = true
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if OS.is_debug_build() and "fsrtest" in diag:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	elif OS.is_debug_build() and "fsr2test" in diag and RenderingServer.get_current_rendering_method() == "forward_plus":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	var auto: AutoScale = get_node_or_null("AutoScale") as AutoScale
	var smin: float = float(q.get("scaleMin", 0.0))
	if not fixed and smin > 0.0 and smin < sc:
		if auto == null:
			vp.scaling_3d_scale = sc
			auto = AutoScale.new()
			auto.name = "AutoScale"
			add_child(auto)
		else:
			vp.scaling_3d_scale = clampf(vp.scaling_3d_scale, smin, sc)
		auto.scale_max = sc
		auto.scale_min = smin
		auto.budget = float(q.get("gpuBudget", 14.0))
	else:
		if auto != null:
			auto.free()
		vp.scaling_3d_scale = sc
	if env != null:
		env.fog_enabled = bool(q.get("fog", quality > 0)) and not "nofog" in diag
		env.glow_enabled = bool(q.get("glow", quality > 0)) and not "noglow" in diag
		if env.sky != null:
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if int(q.get("reflection", 0)) >= 1 and not "norefl" in diag else Environment.REFLECTION_SOURCE_DISABLED
	var soft: int = int(q.get("softShadow", quality))
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if soft >= 2 else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if soft == 1 else RenderingServer.SHADOW_QUALITY_HARD))
	if sun != null and not theme.is_empty():
		sun.shadow_enabled = bool(theme["sun"]["shadow"]) and bool(q.get("shadowsOn", quality > 0)) and not "noshadow" in diag
		sun.directional_shadow_max_distance = minf(float(theme["sun"]["shadowDistance"]), float(q.get("shadowDistance", 1000.0)))
	_terrain_quality()


## Görev 09: graphics values in game. Live keys apply now; returns the keys that need a world rebuild (empty = done).
## The applied values are checked against the requested ones (a mismatch is an error, never silent).
func apply_live(e: Dictionary, p_tier: int) -> PackedStringArray:
	var re: PackedStringArray = Graphics.needs_reload(applied, e, tier, p_tier)
	if not re.is_empty():
		return re
	tier = p_tier
	applied = e.duplicate()
	gfx = Graphics.resolve(e, p_tier)
	apply_render()
	live_changed.emit()
	return re


## Debug: render sizes for resolution checks (Aşama 32.0). "logical" is the stretch base (UI layout units), not a
## render size; 2D/UI renders at win, 3D at win x scale3d.
func _print_view(vp: Viewport) -> void:
	await get_tree().create_timer(3.0).timeout
	var w: Vector2i = DisplayServer.window_get_size()
	print("GOLEM_VIEW logical=%dx%d win=%dx%d screen=%dx%d scale3d=%.2f render3d=%dx%d" % [vp.get_visible_rect().size.x,
		vp.get_visible_rect().size.y, w.x, w.y, DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y,
		vp.scaling_3d_scale, roundi(w.x * vp.scaling_3d_scale), roundi(w.y * vp.scaling_3d_scale)])
	print("GOLEM_GFX tier=%s custom=%s auto=%s gpu=\"%s\" refresh=%.0f caps=%s" % [Graphics.TIERS[tier], str(Settings.gfx_custom), Graphics.TIERS[Graphics.auto_tier()], RenderingServer.get_video_adapter_name(), DisplayServer.screen_get_refresh_rate(), str(Graphics.fps_caps())])


## Fire lights, glow, readability, ambient effects, particle tint (theme keys points / glow / readability / ambientFx /
## particleTint).
static func lighting() -> Dictionary:
	return theme


## Deep overlay: dictionaries merge, everything else is replaced by b.
static func overlay(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate(true)
	for k: String in b:
		if b[k] is Dictionary and out.get(k) is Dictionary:
			out[k] = overlay(out[k], b[k])
		else:
			out[k] = b[k].duplicate(true) if (b[k] is Dictionary or b[k] is Array) else b[k]
	return out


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


## Sets a terrain material's biome inputs (layer arrays, metres per tile, wet slots); returns the biome's grade.
## biome "" = the default (placed) biome. Used by the world terrain and the debug biome test area.
static func apply_biome(m: ShaderMaterial, biome: String) -> Dictionary:
	var all: Dictionary = DataStore.load_json("biomes")
	var id: String = biome if biome != "" else str(all.get("default", "temperate"))
	var b: Dictionary = (all["biomes"] as Dictionary)[id]
	m.set_shader_parameter("layer_alb", load(LIB + "biomes/" + id + "_alb.webp"))
	m.set_shader_parameter("layer_nrm", load(LIB + "biomes/" + id + "_nrm.webp"))
	var tiles: PackedFloat32Array = PackedFloat32Array()
	tiles.resize(12)
	var wet: PackedFloat32Array = PackedFloat32Array()
	wet.resize(12)
	var layers: Array = b["layers"]
	for i: int in mini(layers.size(), 12):
		tiles[i] = float((layers[i] as Dictionary).get("tile", 2.5))
		wet[i] = float((layers[i] as Dictionary).get("wet", 0.0))
	m.set_shader_parameter("layer_tile", tiles)
	# Aşama 32.1 tone pull per layer (baked with the Low colour map; 1 without data/terrain/low.bin)
	m.set_shader_parameter("layer_gain", TerrainBake.gains12() if id == str(all.get("default", "temperate")) else PackedVector3Array([Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE]))
	var road_i: int = -1
	for li: int in mini(layers.size(), 12):
		if str((layers[li] as Dictionary).get("mat", "")) == "paving":
			road_i = li
	m.set_shader_parameter("road_layer", road_i)
	m.set_shader_parameter("wet_mask0", Vector4(wet[0], wet[1], wet[2], wet[3]))
	m.set_shader_parameter("wet_mask1", Vector4(wet[4], wet[5], wet[6], wet[7]))
	m.set_shader_parameter("wet_mask2", Vector4(wet[8], wet[9], wet[10], wet[11]))
	return b.get("grade", {})


func set_corruption(c: float) -> void:
	corruption = clampf(c, 0.0, 1.0)
	apply(false)


## rebuild: emit theme_changed (world art rebuilt); false = grade_changed only (Görev 20f, set_corruption).
func apply(rebuild: bool = true) -> void:
	theme_id = THEME
	var raw: Dictionary = Data.json("themes/" + THEME)
	theme = mix(raw, raw.get("freed", {}), 1.0 - corruption)
	var t: Dictionary = theme["terrain"]
	# Aşama 30.5+31: biome ground layer arrays (CC0 library, data/biomes.json) + triplanar library rock on steep faces.
	var bgrade: Dictionary = apply_biome(terrain_mat, "")
	terrain_mat.set_shader_parameter("rock_alb", load(LIB + "rock/albedo.webp"))
	terrain_mat.set_shader_parameter("rock_nrm", load(LIB + "rock/normal.webp"))
	terrain_mat.set_shader_parameter("noise_tex", load(TEX + "terrain_noise.png"))
	terrain_mat.set_shader_parameter("tile_m", float(t.get("tileM", 4.0)))
	terrain_mat.set_shader_parameter("rock_tile_m", float(t.get("rockTileM", 3.0)))
	terrain_mat.set_shader_parameter("saturation", float(bgrade.get("saturation", t["saturation"])))
	terrain_mat.set_shader_parameter("brightness", float(t["brightness"]) * float(bgrade.get("brightness", 1.0)))
	terrain_mat.set_shader_parameter("rock_brightness", float(t.get("rockBrightness", 0.55)))
	terrain_mat.set_shader_parameter("normal_depth", float(t["normal"]))
	terrain_mat.set_shader_parameter("macro", float(bgrade.get("macro", t["macro"])))
	terrain_mat.set_shader_parameter("reflections", 1.0 if int(quality_settings().get("reflection", 0)) >= 1 else 0.0)
	terrain_mat.set_shader_parameter("contact_ao", float(RenderFx.render_cfg().get("contactAO", 0.55)) if bool(quality_settings().get("contactAO", true)) else 0.0)
	if t.has("moss"):
		terrain_mat.set_shader_parameter("moss_tint", Color(str(t["moss"])))
	_terrain_quality()
	for group: String in _groups:
		for m: ShaderMaterial in _groups[group]:
			_apply_grade(m, theme.get(group, theme["models"]))
	var w: Dictionary = theme["water"]
	water_mat.set_shader_parameter("noise_tex", load(TEX + "terrain_noise.png"))
	mist_mat.set_shader_parameter("noise_tex", load(TEX + "terrain_noise.png"))
	mist_mat.set_shader_parameter("density", float(quality_settings().get("mist", 0.0)))
	water_mat.set_shader_parameter("deep", Color(str(w.get("deep", w["color"]))))
	water_mat.set_shader_parameter("shallow", Color(str(w.get("shallow", "#2b2a22"))))
	water_mat.set_shader_parameter("sky_tint", Color(str(w.get("sky", "#525c66"))))
	water_mat.set_shader_parameter("alpha", float(w["alpha"]))
	for key: String in ["speed", "wave", "gloss", "spec"]:
		if w.has(key):
			water_mat.set_shader_parameter(key, float(w[key]))
	_apply_grade(golem_mat, theme["golem"])
	# Readability in the dark (lighting set): rim glow (emission) on enemies, eye brightness (Aşama 27: none on the golem).
	var rd: Dictionary = theme.get("readability", {})
	for m: ShaderMaterial in _groups.get("enemy", []):
		m.set_shader_parameter("rim_glow", float(rd.get("rimGlow", 0.0)))
		m.set_shader_parameter("rim_color", Color(str(rd.get("rimColor", "#8aa4c8"))))
		m.set_shader_parameter("eye_boost", float(rd.get("eyeBoost", 1.0)))
	if env != null:
		_apply_environment()
	if rebuild:
		theme_changed.emit(theme_id)
	else:
		grade_changed.emit()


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
	env.fog_enabled = bool(quality_settings().get("fog", quality > 0)) and not "nofog" in diag
	env.fog_light_color = Color(str(fog["color"]))
	env.fog_depth_begin = IsoCamera.distance + float(fog["near"])
	env.fog_depth_end = IsoCamera.distance + float(fog["far"])
	env.fog_density = float(fog["density"])
	var s: Dictionary = theme["sun"]
	sun.light_color = Color(str(s["color"]))
	sun.light_energy = float(s["energy"])
	sun.rotation_degrees = Vector3(-float(s["elevation"]), float(s["azimuth"]), 0.0)
	sun.shadow_enabled = bool(s["shadow"]) and bool(quality_settings().get("shadowsOn", quality > 0)) and not "noshadow" in diag
	sun.shadow_opacity = float(s["shadowOpacity"])
	# Görev 07 / 09: the graphics shadow distance caps the theme value
	sun.directional_shadow_max_distance = minf(float(s["shadowDistance"]), float(quality_settings().get("shadowDistance", 1000.0)))


## Render settings for the current quality (data/art/view.json quality).
static func quality_settings() -> Dictionary:
	# Görev 09: the resolved graphics settings of this world (before any setup: the preset of the tier)
	if gfx.is_empty():
		gfx = Graphics.resolve(Graphics.preset(tier), tier)
	return gfx


## Whether models should cast shadows (theme sun shadow + graphics shadows; the argument is kept for old callers).
static func shadows_on(_p_quality: int = -1) -> bool:
	return bool(quality_settings().get("shadowsOn", false)) and (theme.is_empty() or bool(theme["sun"]["shadow"]))


## Terrain shader path from the graphics settings (apply, apply_render): baked colour / 2 layers / full blend, normals,
## sky reflections on wet ground. Diag flags win.
func _terrain_quality() -> void:
	if terrain_mat == null:
		return
	var detail: int = int(quality_settings()["terrainDetail"])
	for k: int in 3:
		if ("detail%d" % k) in diag:
			detail = k
	if "terrainflat" in diag:
		detail = -1
	terrain_mat.set_shader_parameter("detail", detail)
	terrain_mat.set_shader_parameter("dbg", 8 if "nospec" in diag else 0)  # Görev 08 H3 diagnosis: ground without specular
	# Aşama 32: full normal / AO / height of the dominant layer at detail 0 (Medium / High; "nofulldom" diag off)
	terrain_mat.set_shader_parameter("full_dominant", bool(quality_settings().get("fullDominant", false)) and not "nofulldom" in diag)
	# Görev 06: baked macro ground beyond terrainMacro (x live camera distance, IsoCamera sets macro_dist; full layer blend only near), cheap 2nd
	# layer (grid A only) where terrainCheap2; diag "nomacro" / "nocheap2" for A/B
	var mr: Array = quality_settings().get("terrainMacro", [])
	var mv: Vector2 = Vector2(float(mr[0]), float(mr[1])) if mr.size() == 2 and not "nomacro" in diag else Vector2.ZERO
	terrain_mat.set_shader_parameter("macro_range", mv)
	terrain_mat.set_shader_parameter("cheap_second", bool(quality_settings().get("terrainCheap2", false)) and not "nocheap2" in diag)
	terrain_mat.set_shader_parameter("reflections", 1.0 if int(quality_settings().get("reflection", 0)) >= 1 else 0.0)
	if not TerrainBake.low_data().is_empty():
		terrain_mat.set_shader_parameter("low_path", bool(quality_settings().get("terrainLow", false)) and not "nolow" in diag)
