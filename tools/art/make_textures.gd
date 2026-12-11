extends SceneTree
## Procedural textures (Aşama 23.6), seeded and tileable, 512 px:
##   godot --headless --path godot -s "$PWD/tools/art/make_textures.gd"
## -> godot/assets/gen/tex/<style>_<layer>_{albedo,normal}.png for the terrain layer slots of each world style
##    (slot order base / earth / path / veg, see data/themes/s*.json terrain.layers) and rock_{albedo}.png (golem).
## Road fix (Aşama 23.6): path layers are LOW frequency (stones 0.4–0.8 m at the default 4–5 m tile), fine grain
## amplitude ≤ 0.05, so mipmapped minification stays calm; the old photo gravel was pure high-frequency speckle and
## was imported without mipmaps (textures assigned from code -> no 3D detection; now importer_defaults in project.godot).
## S2 veg layer alpha = ember mask (terrain shader emission).

const OUT: String = "res://assets/gen/tex/"
const SIZE: int = 512

var A: GDScript


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	# S1 cursed forest: moss ground, dark soil, packed mud path with sunk stones, needles + roots.
	_layer("s1_base", "moss", [Color("#2f3a2c"), Color("#4a5a3f"), Color("#5e6b4a")], 101)
	_layer("s1_earth", "soil", [Color("#2b2520"), Color("#3f362d"), Color("#54493b")], 102)
	_layer("s1_path", "mudpath", [Color("#3e3529"), Color("#5a4e3e"), Color("#6f6556")], 103)
	_layer("s1_veg", "needles", [Color("#2a2219"), Color("#4b3a28"), Color("#3b4a30")], 104)
	# S2 ash wastes: ash, burnt soil with cracks, cinder road, char + embers (alpha).
	_layer("s2_base", "ash", [Color("#55524e"), Color("#7a7670"), Color("#9a958c")], 201)
	_layer("s2_earth", "burnt", [Color("#1d1b1a"), Color("#33302d"), Color("#4a4540")], 202)
	_layer("s2_path", "cinder", [Color("#2a2826"), Color("#45413c"), Color("#5f5952")], 203)
	_layer("s2_veg", "char", [Color("#231f1c"), Color("#3a3430"), Color("#544b43")], 204)
	# S3 gothic ruins + heath: cold soil, frosty grey earth, flagstone road, dry heath tufts.
	_layer("s3_base", "soil", [Color("#3a3833"), Color("#57534b"), Color("#6c675d")], 301)
	_layer("s3_earth", "frost", [Color("#4a4c4e"), Color("#676a6b"), Color("#85888a")], 302)
	_layer("s3_path", "flagstone", [Color("#4b4a48"), Color("#6a6865"), Color("#8a8682")], 303)
	_layer("s3_veg", "heath", [Color("#3a2a2c"), Color("#5a4038"), Color("#6e5a44")], 304)
	# Golem stone (triplanar in the golem shader).
	_layer("rock", "rock", [Color("#4d4a46"), Color("#6f6a63"), Color("#8f897f")], 401)
	print("make_textures: %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _layer(name: String, kind: String, pal: Array, sd: int) -> void:
	var hm: PackedFloat32Array = PackedFloat32Array()
	hm.resize(SIZE * SIZE)
	var img: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var c0: Color = pal[0]
	var c1: Color = pal[1]
	var c2: Color = pal[2]
	for y: int in SIZE:
		for x: int in SIZE:
			var u: float = (float(x) + 0.5) / float(SIZE)
			var v: float = (float(y) + 0.5) / float(SIZE)
			var r: Array = _sample(kind, u, v, sd)
			var h: float = r[0]
			var tone: float = r[1]
			var alpha: float = r[2]
			hm[y * SIZE + x] = h
			var col: Color = c0.lerp(c1, clampf(tone * 2.0, 0.0, 1.0)) if tone < 0.5 else c1.lerp(c2, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
			if r.size() > 3:
				col = col.lerp(r[3] as Color, float(r[4]))
			col.a = alpha
			img.set_pixel(x, y, col)
	A.save_png(img, OUT + name + "_albedo.png")
	if name != "rock":
		A.save_png(A.normal_from_height(hm, SIZE, 6.0), OUT + name + "_normal.png")
	print("  ", name)


## [height 0..1, tone 0..1, alpha, optional overlay color, overlay weight]
func _sample(kind: String, u: float, v: float, sd: int) -> Array:
	var grain: float = A.tfbm(u, v, 64, 2, sd + 900) - 0.5
	match kind:
		"soil":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var clumps: float = A.tfbm(u, v, 12, 3, sd + 5)
			var h: float = f * 0.7 + clumps * 0.3
			return [h, clamp(h + grain * 0.08, 0.0, 1.0), 1.0]
		"moss":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var moss: float = smoothstep(0.45, 0.62, A.tfbm(u, v, 3, 4, sd + 3))
			var h: float = f * 0.6 + moss * 0.4
			return [h, clampf(0.25 + f * 0.4 + grain * 0.06, 0.0, 1.0), 1.0, Color("#54663f"), moss * 0.55]
		"mudpath":
			# Rubble stones = Voronoi cells (polygonal) with rounded edges; ~half the cells are mud.
			var f: float = A.tfbm(u, v, 3, 4, sd)
			var cell: Array = A.tworley(u, v, 8, sd + 1)
			var stone: float = smoothstep(0.03, 0.14, float(cell[1]) - float(cell[0])) * (1.0 if float(cell[2]) > 0.5 else 0.0)
			var h: float = f * 0.5 + stone * 0.5
			var tone: float = clampf(0.28 + f * 0.3 + stone * (0.12 + float(cell[2]) * 0.3) + grain * 0.05, 0.0, 1.0)
			return [h, tone, 1.0]
		"needles":
			var f: float = A.tfbm(u, v, 4, 4, sd)
			var lit: Array = A.tworley(u, v, 18, sd + 2)
			var leaf: float = smoothstep(0.02, 0.1, float(lit[1]) - float(lit[0])) * float(lit[2])
			var roots: float = 1.0 - smoothstep(0.0, 0.03, absf(A.tfbm(u, v, 3, 3, sd + 9) - 0.5))
			var h: float = f * 0.6 + leaf * 0.25 + roots * 0.4
			return [h, clampf(0.2 + f * 0.35 + leaf * 0.3, 0.0, 1.0), 1.0, Color("#4e3d2a"), roots * 0.8]
		"ash":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var streak: float = smoothstep(0.55, 0.7, A.tfbm(u * 1.0, v * 1.0, 5, 3, sd + 4))
			return [f, clampf(0.3 + f * 0.6 - streak * 0.35 + grain * 0.05, 0.0, 1.0), 1.0]
		"burnt":
			var f: float = A.tfbm(u, v, 4, 4, sd)
			var cell: Array = A.tworley(u, v, 6, sd + 1)
			var crack: float = 1.0 - smoothstep(0.0, 0.05, float(cell[1]) - float(cell[0]))
			return [f * (1.0 - crack * 0.6), clampf(0.3 + f * 0.5 - crack * 0.4, 0.0, 1.0), 1.0]
		"cinder":
			var cell: Array = A.tworley(u, v, 10, sd + 1)
			var stone: float = smoothstep(0.02, 0.12, float(cell[1]) - float(cell[0]))
			var f: float = A.tfbm(u, v, 4, 3, sd)
			return [stone * 0.6 + f * 0.4, clampf(0.18 + stone * (0.1 + float(cell[2]) * 0.35) + f * 0.25 + grain * 0.04, 0.0, 1.0), 1.0]
		"char":
			var f: float = A.tfbm(u, v, 4, 4, sd)
			var cell: Array = A.tworley(u, v, 10, sd + 1)
			var ember: float = (1.0 - smoothstep(0.03, 0.09, float(cell[0]))) * (1.0 if float(cell[2]) > 0.8 else 0.0)
			return [f, clampf(0.2 + f * 0.6, 0.0, 1.0), ember, Color("#6a2a10"), ember * 0.8]
		"frost":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var rime: float = smoothstep(0.55, 0.75, A.tfbm(u, v, 8, 3, sd + 6))
			return [f, clampf(0.25 + f * 0.5 + rime * 0.3, 0.0, 1.0), 1.0]
		"flagstone":
			var cell: Array = A.tworley(u, v, 5, sd + 1)
			var edge: float = float(cell[1]) - float(cell[0])
			var mortar: float = 1.0 - smoothstep(0.03, 0.08, edge)
			var f: float = A.tfbm(u, v, 6, 3, sd)
			var tone: float = clampf(0.35 + float(cell[2]) * 0.35 + f * 0.2 - mortar * 0.45, 0.0, 1.0)
			return [(1.0 - mortar) * (0.7 + f * 0.3), tone, 1.0, Color("#3a4a33"), mortar * 0.35]
		"heath":
			var f: float = A.tfbm(u, v, 4, 4, sd)
			var tuft: float = smoothstep(0.52, 0.64, A.tfbm(u, v, 24, 3, sd + 7))
			return [f * 0.5 + tuft * 0.5, clampf(0.2 + f * 0.3 + tuft * 0.5, 0.0, 1.0), 1.0]
		"rock":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var cell: Array = A.tworley(u, v, 5, sd + 1)
			var crack: float = 1.0 - smoothstep(0.0, 0.04, float(cell[1]) - float(cell[0]))
			return [f, clampf(0.3 + f * 0.6 - crack * 0.4 + grain * 0.05, 0.0, 1.0), 1.0]
	return [0.5, 0.5, 1.0]
