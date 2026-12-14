extends SceneTree
## Effect sprite atlas (Aşama 23.7), seeded: godot --headless --path godot -s "$PWD/tools/art/make_vfx.gd"
## -> godot/assets/gen/tex/vfx_atlas.png, 512 px, 4 x 4 cells of 128 px. RGB white (tinted by the particle color)
## except the flame cell (white core -> yellow -> orange); alpha = shape. Cell order = render/vfx.gd CELL_*:
##   0 soft dot · 1 spark streak · 2 smoke puff · 3 dust puff · 4 flame · 5 ring · 6 cracks · 7 glow ·
##   8 light shaft · 9 bone chip · 10 fog panel · 11 ember · 12 scorch · 13 smoke 2 · 14 dust 2 · 15 cracks 2

const OUT: String = "res://assets/gen/tex/vfx_atlas.png"
const CELL: int = 128

var A: GDScript


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	var img: Image = Image.create(CELL * 4, CELL * 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var shapes: Array[Callable] = [_dot, _spark, _smoke.bind(11), _dust.bind(21), _flame, _ring, _cracks.bind(41), _glow,
		_shaft, _chip, _fog, _ember, _scorch, _smoke.bind(13), _dust.bind(23), _cracks.bind(47)]
	for i: int in 16:
		var ox: int = (i % 4) * CELL
		var oy: int = (i / 4) * CELL
		for y: int in CELL:
			for x: int in CELL:
				# u, v in -1..1, v up.
				var u: float = (float(x) + 0.5) / float(CELL) * 2.0 - 1.0
				var v: float = 1.0 - (float(y) + 0.5) / float(CELL) * 2.0
				var c: Color = shapes[i].call(u, v)
				# Keep a clear border so mipmaps never bleed into the next cell.
				var edge: float = clampf((1.0 - maxf(absf(u), absf(v))) / 0.06, 0.0, 1.0)
				c.a *= edge
				img.set_pixel(ox + x, oy + y, c)
	A.save_png(img, OUT)
	print("make_vfx: %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _white(a: float) -> Color:
	return Color(1, 1, 1, clampf(a, 0.0, 1.0))


func _dot(u: float, v: float) -> Color:
	return _white(exp(-(u * u + v * v) * 4.5))


func _spark(u: float, v: float) -> Color:
	# Streak along v: bright head (top), thin.
	var w: float = exp(-u * u * 90.0)
	var l: float = smoothstep(-0.95, 0.2, v) * (1.0 - smoothstep(0.7, 0.95, v))
	return _white(w * l * 1.4)


func _blob(u: float, v: float, s: int, lump: float, soft: float) -> float:
	var r: float = sqrt(u * u + v * v)
	var ang: float = atan2(v, u)
	var n: float = A.noise2(cos(ang) * 1.6 + 7.0, sin(ang) * 1.6 + 3.0, s)
	var edge: float = minf(0.82, 0.55 + (n - 0.5) * lump)
	var body: float = 1.0 - smoothstep(edge - soft, edge, r)
	var fill: float = A.noise2(u * 5.0 + 11.0, v * 5.0 - 4.0, s + 1) * 0.55 + A.noise2(u * 11.0, v * 11.0, s + 2) * 0.25 + 0.35
	return body * fill * (1.0 - smoothstep(0.2, 0.85, r) * 0.6)


func _smoke(u: float, v: float, s: int) -> Color:
	return _white(_blob(u, v, s, 0.45, 0.35) * 0.95)


func _dust(u: float, v: float, s: int) -> Color:
	var b: float = _blob(u, v, s, 0.7, 0.25)
	var grain: float = A.noise2(u * 24.0, v * 24.0, s + 5)
	return _white(b * (0.55 + grain * 0.6))


func _flame(u: float, v: float) -> Color:
	# Aşama 28: soft licking tongue (was a narrow hard spike that read as a yellow cone): rounded wide base, body
	# swaying with height, ragged noisy edges that split into small tongues near the top, soft alpha falloff over
	# the whole width, warm core only in the lower half.
	var y: float = (v + 1.0) * 0.5
	var sway: float = (A.noise2(y * 2.6, 1.0, 72) - 0.5) * 0.42 * y + (A.noise2(y * 6.5, 4.0, 73) - 0.5) * 0.14 * y
	var x: float = u - sway
	var body: float = 0.78 * pow(maxf(0.0, 1.0 - y), 0.75) * sqrt(smoothstep(-0.02, 0.2, y))
	var rag: float = 0.72 + 0.56 * A.noise2(x * 3.5 + 7.0, y * 4.0, 74)
	var half: float = body * lerpf(1.0, rag, smoothstep(0.25, 0.7, y))
	var d: float = absf(x) / maxf(0.001, half)
	var a: float = (1.0 - smoothstep(0.15, 1.0, d)) * (1.0 - smoothstep(0.78, 1.0, y)) * 0.92
	var core: float = clampf(1.0 - d * 1.25, 0.0, 1.0) * (1.0 - smoothstep(0.15, 0.6, y))
	var col: Color = Color(0.95, 0.42, 0.12).lerp(Color(1.0, 0.72, 0.32), clampf(core * 1.4, 0.0, 1.0)).lerp(Color(1.0, 0.93, 0.75), core * core)
	col.a = a
	return col


func _ring(u: float, v: float) -> Color:
	var r: float = sqrt(u * u + v * v)
	var band: float = exp(-pow((r - 0.8) / 0.07, 2.0)) + exp(-pow((r - 0.8) / 0.22, 2.0)) * 0.35
	return _white(band * float(r < 0.97))


func _cracks(u: float, v: float, s: int) -> Color:
	# Radial cracks from the centre: 7 jagged rays + branching, fading out.
	var r: float = sqrt(u * u + v * v)
	var ang: float = atan2(v, u)
	var a: float = 0.0
	for k: int in 7:
		var base: float = TAU * (float(k) + A.h2(k, 1, s) * 0.6) / 7.0
		var wob: float = (A.noise2(r * 6.0, float(k) * 3.1, s) - 0.5) * 0.5
		var dang: float = absf(wrapf(ang - base - wob, -PI, PI)) * r
		var width: float = 0.022 * (1.0 - r * 0.7)
		a = maxf(a, (1.0 - smoothstep(width * 0.4, width, dang)) * float(r < 0.55 + A.h2(k, 2, s) * 0.4))
	var shade: float = (1.0 - smoothstep(0.0, 0.35, r)) * 0.35
	return Color(1, 1, 1, clampf(maxf(a, shade) * (1.0 - smoothstep(0.75, 0.95, r)), 0.0, 1.0))


func _glow(u: float, v: float) -> Color:
	# Aşama 32.1: gaussian pool, no visible rim (the flat decal is cut where the ground rises through it)
	var r: float = sqrt(u * u + v * v)
	return _white(exp(-5.0 * r * r) * (1.0 - smoothstep(0.6, 1.0, r)))


func _shaft(u: float, v: float) -> Color:
	var side: float = 1.0 - smoothstep(0.25, 0.95, absf(u))
	var ln: float = smoothstep(-1.0, -0.4, v) * (1.0 - smoothstep(0.3, 1.0, v))
	var streak: float = 0.75 + 0.25 * A.noise2(u * 9.0, 0.5, 81)
	return _white(side * ln * streak)


func _chip(u: float, v: float) -> Color:
	# Angular shard (bone fragment).
	var p: Vector2 = Vector2(u, v).rotated(0.6)
	var d: float = maxf(absf(p.x) * 1.0 + absf(p.y) * 0.45, absf(p.y) * 0.9)
	return _white(1.0 - smoothstep(0.5, 0.58, d))


func _fog(u: float, v: float) -> Color:
	var r: float = sqrt(u * u + v * v)
	var n: float = A.noise2(u * 2.2 + 3.0, v * 2.2, 91) * 0.6 + A.noise2(u * 5.0, v * 5.0, 92) * 0.4
	return _white((1.0 - smoothstep(0.3, 1.0, r)) * (0.35 + n * 0.65))


func _ember(u: float, v: float) -> Color:
	var r2: float = u * u + v * v
	return _white(exp(-r2 * 30.0) + exp(-r2 * 6.0) * 0.25)


func _scorch(u: float, v: float) -> Color:
	var r: float = sqrt(u * u + v * v)
	var n: float = A.noise2(u * 6.0, v * 6.0, 101)
	return _white((1.0 - smoothstep(0.35 + n * 0.3, 0.95, r)) * 0.9)
