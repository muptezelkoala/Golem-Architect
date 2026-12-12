extends SceneTree
## Procedural textures (Aşama 23.6; one ground set since Aşama 23.8), seeded and tileable, 512 px:
##   godot --headless --path godot -s "$PWD/tools/art/make_textures.gd"
## -> godot/assets/gen/tex/ground_{base,earth,path,veg}_{albedo,normal}.png (terrain slots base / earth / path / veg,
##    data/themes/world.json terrain.layers) (Aşama 28: the golem's triplanar rock_albedo.png is gone; PBR textures come from tools/art/make-pbr).
## One dark gothic-heath language everywhere (Aşama 23.8): every layer is the same grey-brown family and brightness,
## so regions differ only softly (density, moisture, corruption). Alpha = dryness (1 dry, 0 wet: puddles / damp mud
## -> lower roughness, specular glints in the terrain shader).
## Road (Aşama 23.8): packed earth / mud with a few small sunk pebbles (2–12 cm at the 4 m tile, never paving), faint
## footprint dents, low-contrast mottling; no cells, no joints. Wheel ruts, the grass middle strip and the mossy soft
## edge are drawn by the terrain shader from the road-distance attribute (they follow the road's direction).
## terrain_noise.png (Aşama 28, linear data, lossless): the terrain shader's former per-pixel procedural work baked
## into one tileable 8-cell texture: R flagstone mask (Worley F2 - F1 joint), G stone cell id, B rock value noise
## (two octaves, 8 + 28 cells), A smooth value noise (8 cells; rock patches, strata wobble, moss tops, cloud shadow).
## Imported with mipmaps + anisotropic filtering + VRAM compression (project.godot importer_defaults).

const OUT: String = "res://assets/gen/tex/"
const SIZE: int = 512

var A: GDScript


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	# Base: dark heath soil with sparse dry grass. Earth: damp mud with puddles. Path: packed track earth.
	# Veg: heather + dry grass tufts. All around sRGB luma 0.27–0.33.
	_layer("ground_base", "heathsoil", [Color("#34302a"), Color("#4c463c"), Color("#5f5848")], 801)
	_layer("ground_earth", "mud", [Color("#2c2722"), Color("#433b33"), Color("#574d42")], 802)
	_layer("ground_path", "track", [Color("#3e382f"), Color("#544c40"), Color("#6a6050")], 803)
	_layer("ground_veg", "heath", [Color("#33302a"), Color("#463c36"), Color("#575040")], 804)
	_noise_tex()
	print("make_textures: %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _noise_tex() -> void:
	var img: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var u: float = (float(x) + 0.5) / float(SIZE)
			var v: float = (float(y) + 0.5) / float(SIZE)
			var w: Array = A.tworley(u, v, 8, 911)
			var stone: float = smoothstep(0.04, 0.12, float(w[1]) - float(w[0]))
			var rn: float = A.tnoise2(u * 8.0, v * 8.0, 8, 913) * 0.6 + A.tnoise2(u * 28.0, v * 28.0, 28, 917) * 0.4
			var an: float = A.tnoise2(u * 8.0, v * 8.0, 8, 919)
			img.set_pixel(x, y, Color(stone, float(w[2]), rn, an))
	A.save_png(img, OUT + "terrain_noise.png")
	print("  terrain_noise")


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
		A.save_png(A.normal_from_height(hm, SIZE, 5.0), OUT + name + "_normal.png")
	print("  ", name)


## Small sunk pebbles: Worley cells, only some hold a stone, stone radius a fraction of the cell (random size and
## squash per cell, so no grid reads). Returns [mask 0..1, stone tone 0..1].
func _pebbles(u: float, v: float, p: int, keep: float, rad: float, sd: int) -> Array:
	var c: Array = A.tworley(u, v, p, sd)
	var id: float = c[2]
	if id > keep:
		return [0.0, 0.0]
	var r: float = rad * (0.55 + 0.9 * fmod(id * 7.13, 1.0))
	var m: float = 1.0 - smoothstep(r * 0.55, r, float(c[0]))
	return [m, fmod(id * 13.7, 1.0)]


## [height 0..1, tone 0..1, alpha (dryness), optional overlay color, overlay weight]
func _sample(kind: String, u: float, v: float, sd: int) -> Array:
	var grain: float = A.tfbm(u, v, 64, 2, sd + 900) - 0.5
	match kind:
		"heathsoil":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var clumps: float = A.tfbm(u, v, 12, 3, sd + 5)
			var blades: float = smoothstep(0.6, 0.72, A.tfbm(u * 1.0, v * 1.0, 40, 2, sd + 11)) * smoothstep(0.4, 0.6, clumps)
			var peb: Array = _pebbles(u, v, 22, 0.06, 0.32, sd + 21)
			var h: float = f * 0.6 + clumps * 0.25 + blades * 0.25 + float(peb[0]) * 0.3
			var tone: float = clampf(0.3 + f * 0.35 + blades * 0.2 + float(peb[0]) * (0.1 + float(peb[1]) * 0.2) + grain * 0.06, 0.0, 1.0)
			return [h, tone, 1.0, Color("#55553f"), blades * 0.45]
		"mud":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var puddle: float = smoothstep(0.58, 0.66, A.tfbm(u, v, 3, 4, sd + 3))
			var peb: Array = _pebbles(u, v, 26, 0.08, 0.3, sd + 23)
			var h: float = f * 0.7 * (1.0 - puddle * 0.7) + float(peb[0]) * 0.25
			var tone: float = clampf(0.28 + f * 0.35 - puddle * 0.18 + float(peb[0]) * 0.2 + grain * 0.05, 0.0, 1.0)
			return [h, tone, clampf(1.0 - puddle * 0.75 - (1.0 - f) * 0.15, 0.15, 1.0)]
		"track":
			# Packed earth: low-frequency mottling, faint dents (footprints, hooves), sparse small pebbles at two sizes.
			var f: float = A.tfbm(u, v, 3, 5, sd)
			var mott: float = A.tfbm(u, v, 9, 3, sd + 4)
			var dent: Array = A.tworley(u, v, 14, sd + 8)
			var dents: float = (1.0 - smoothstep(0.08, 0.3, float(dent[0]))) * (1.0 if float(dent[2]) < 0.25 else 0.0)
			var p1: Array = _pebbles(u, v, 30, 0.22, 0.3, sd + 31)
			var p2: Array = _pebbles(u, v, 11, 0.07, 0.26, sd + 37)
			var stones: float = maxf(float(p1[0]), float(p2[0]))
			var st: float = float(p1[1]) if float(p1[0]) > float(p2[0]) else float(p2[1])
			var damp: float = smoothstep(0.55, 0.7, A.tfbm(u, v, 2, 3, sd + 12))
			var h: float = f * 0.45 + mott * 0.15 - dents * 0.12 + stones * 0.35
			var tone: float = clampf(0.36 + f * 0.25 + mott * 0.12 - dents * 0.1 - damp * 0.08 + stones * (0.08 + st * 0.32) + grain * 0.05, 0.0, 1.0)
			return [h, tone, clampf(1.0 - damp * 0.6 - dents * 0.3, 0.15, 1.0)]
		"heath":
			var f: float = A.tfbm(u, v, 4, 4, sd)
			var tuft: float = smoothstep(0.52, 0.64, A.tfbm(u, v, 24, 3, sd + 7))
			var dry: float = smoothstep(0.5, 0.65, A.tfbm(u, v, 6, 3, sd + 9))
			return [f * 0.5 + tuft * 0.5, clampf(0.25 + f * 0.3 + tuft * 0.3, 0.0, 1.0), 1.0, Color("#55533f"), dry * tuft * 0.35]
		"rock":
			var f: float = A.tfbm(u, v, 4, 5, sd)
			var cell: Array = A.tworley(u, v, 5, sd + 1)
			var crack: float = 1.0 - smoothstep(0.0, 0.04, float(cell[1]) - float(cell[0]))
			return [f, clampf(0.3 + f * 0.6 - crack * 0.4 + grain * 0.05, 0.0, 1.0), 1.0]
	return [0.5, 0.5, 1.0]
