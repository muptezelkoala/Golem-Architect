extends SceneTree
## Tab icons (Aşama 25), drawn procedurally, seeded and reproducible (no ready-made art; replaces the Phosphor set):
##   godot --headless --path godot -s "$PWD/tools/art/make_icons.gd"
## -> godot/assets/icons/{map,bag,quests,codex,skills}.png, 128 px squares. Dark-fantasy engraved stone plate with an
## aged-metal glyph (bevel lit from the top left, tarnish noise, drop shadow). Accents: wax-red seal (quests), tarnished
## brass lock (codex), golem-blue rune glow (skills), faded red X (map). Shapes are defined in 0..1 space and
## rasterised at 3x then averaged (coverage), so edges are smooth at any UI scale.

const N: int = 128
const SS: int = 3
const OUT: String = "res://assets/icons/"
## Glyph scale about the centre: the icon fills the plate.
const ZOOM: float = 1.16

var A: GDScript

## Per icon: g = glyph polygons / discs, c = cuts (engraved lines), a = accent layers [colour, shapes].
var _g: PackedFloat32Array
var _c: PackedFloat32Array
var _acc: Array = []


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	for name: String in ["map", "bag", "quests", "codex", "skills"]:
		_icon(name)
	print("make_icons: ok")
	quit()


# ---- rasteriser -------------------------------------------------------------------------------------------------

func _layer() -> PackedFloat32Array:
	var a: PackedFloat32Array = PackedFloat32Array()
	a.resize(N * N * SS * SS)
	return a


func _poly(layer: PackedFloat32Array, pts: Array, v: float = 1.0) -> void:
	var w: int = N * SS
	var poly: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		poly.append(((p - Vector2(0.5, 0.5)) * ZOOM + Vector2(0.5, 0.5)) * float(w))
	var minx: int = w
	var maxx: int = 0
	var miny: int = w
	var maxy: int = 0
	for p2: Vector2 in poly:
		minx = mini(minx, int(floor(p2.x)))
		maxx = maxi(maxx, int(ceil(p2.x)))
		miny = mini(miny, int(floor(p2.y)))
		maxy = maxi(maxy, int(ceil(p2.y)))
	for y: int in range(maxi(miny, 0), mini(maxy, w - 1) + 1):
		for x: int in range(maxi(minx, 0), mini(maxx, w - 1) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x) + 0.5, float(y) + 0.5), poly):
				layer[y * w + x] = v


func _disc(layer: PackedFloat32Array, c: Vector2, r: float, v: float = 1.0, sx: float = 1.0, sy: float = 1.0) -> void:
	var pts: Array = []
	for i: int in 40:
		var a: float = TAU * float(i) / 40.0
		pts.append(c + Vector2(cos(a) * r * sx, sin(a) * r * sy))
	_poly(layer, pts, v)


func _rrect(layer: PackedFloat32Array, a: Vector2, b: Vector2, r: float, v: float = 1.0) -> void:
	var pts: Array = []
	var corners: Array = [[Vector2(b.x - r, a.y + r), -PI * 0.5], [Vector2(b.x - r, b.y - r), 0.0], [Vector2(a.x + r, b.y - r), PI * 0.5], [Vector2(a.x + r, a.y + r), PI]]
	for cr: Array in corners:
		for i: int in 7:
			var an: float = float(cr[1]) + PI * 0.5 * float(i) / 6.0
			pts.append((cr[0] as Vector2) + Vector2(cos(an), sin(an)) * r)
	_poly(layer, pts, v)


## Stroke = thin quad (round-ish via width) between two points.
func _line(layer: PackedFloat32Array, p: Vector2, q: Vector2, w: float, v: float = 1.0) -> void:
	var d: Vector2 = (q - p).normalized()
	var n: Vector2 = Vector2(-d.y, d.x) * w * 0.5
	_poly(layer, [p + n - d * w * 0.3, q + n + d * w * 0.3, q - n + d * w * 0.3, p - n - d * w * 0.3], v)


func _arc(layer: PackedFloat32Array, c: Vector2, r: float, a0: float, a1: float, w: float, v: float = 1.0) -> void:
	var prev: Vector2 = c + Vector2(cos(a0), sin(a0)) * r
	for i: int in range(1, 17):
		var a: float = lerpf(a0, a1, float(i) / 16.0)
		var cur: Vector2 = c + Vector2(cos(a), sin(a)) * r
		_line(layer, prev, cur, w, v)
		prev = cur


func _acc_layer(col: Color) -> PackedFloat32Array:
	var l: PackedFloat32Array = _layer()
	_acc.append([col, l])
	return l


# ---- icons ------------------------------------------------------------------------------------------------------

func _icon(name: String) -> void:
	_g = _layer()
	_c = _layer()
	_acc = []
	match name:
		"map":
			_poly(_g, [Vector2(0.10, 0.27), Vector2(0.36, 0.17), Vector2(0.64, 0.29), Vector2(0.90, 0.19), Vector2(0.90, 0.74), Vector2(0.64, 0.84), Vector2(0.36, 0.72), Vector2(0.10, 0.82)])
			_line(_c, Vector2(0.36, 0.19), Vector2(0.36, 0.71), 0.02)
			_line(_c, Vector2(0.64, 0.30), Vector2(0.64, 0.83), 0.02)
			# Dotted trail ending at the X.
			for i: int in 5:
				var t: float = float(i) / 4.0
				_disc(_c, Vector2(0.19, 0.64).lerp(Vector2(0.52, 0.4), t) + Vector2(0.0, -0.06 * sin(t * PI)), 0.017)
			var x: PackedFloat32Array = _acc_layer(Color("#9a3a2c"))
			_line(x, Vector2(0.69, 0.35), Vector2(0.81, 0.5), 0.045)
			_line(x, Vector2(0.81, 0.35), Vector2(0.69, 0.5), 0.045)
		"bag":
			# Aşama 26: a clear backpack (carry loop, body, front flap + brass buckle, front pocket, side straps).
			_arc(_g, Vector2(0.5, 0.235), 0.075, PI * 1.05, TAU - PI * 0.05, 0.035)
			_line(_g, Vector2(0.43, 0.235), Vector2(0.43, 0.27), 0.035)
			_line(_g, Vector2(0.57, 0.235), Vector2(0.57, 0.27), 0.035)
			_disc(_g, Vector2(0.5, 0.36), 0.25, 1.0, 1.0, 0.62)
			_rrect(_g, Vector2(0.25, 0.36), Vector2(0.75, 0.88), 0.08)
			_rrect(_g, Vector2(0.17, 0.52), Vector2(0.27, 0.80), 0.035)
			_rrect(_g, Vector2(0.73, 0.52), Vector2(0.83, 0.80), 0.035)
			# Rounded flap edge with stitches.
			_arc(_c, Vector2(0.5, 0.30), 0.25, 0.08 * PI, 0.92 * PI, 0.022)
			for i: int in 7:
				var sa: float = lerpf(0.18 * PI, 0.82 * PI, float(i) / 6.0)
				_disc(_c, Vector2(0.5, 0.30) + Vector2(cos(sa), sin(sa)) * 0.205, 0.01)
			# Front pocket outline.
			_line(_c, Vector2(0.33, 0.66), Vector2(0.67, 0.66), 0.018)
			_line(_c, Vector2(0.33, 0.66), Vector2(0.33, 0.82), 0.018)
			_line(_c, Vector2(0.67, 0.66), Vector2(0.67, 0.82), 0.018)
			_line(_c, Vector2(0.33, 0.82), Vector2(0.67, 0.82), 0.018)
			# Side strap seams.
			_line(_c, Vector2(0.17, 0.62), Vector2(0.25, 0.62), 0.014)
			_line(_c, Vector2(0.75, 0.62), Vector2(0.83, 0.62), 0.014)
			var buckle: PackedFloat32Array = _acc_layer(Color("#9a8040"))
			_line(buckle, Vector2(0.5, 0.40), Vector2(0.5, 0.52), 0.045)
			_rrect(buckle, Vector2(0.44, 0.50), Vector2(0.56, 0.62), 0.02)
			_rrect(_c, Vector2(0.47, 0.535), Vector2(0.53, 0.59), 0.01)
		"quests":
			_rrect(_g, Vector2(0.20, 0.28), Vector2(0.80, 0.72), 0.02)
			_rrect(_g, Vector2(0.11, 0.22), Vector2(0.27, 0.78), 0.07)
			_rrect(_g, Vector2(0.73, 0.22), Vector2(0.89, 0.78), 0.07)
			_disc(_c, Vector2(0.19, 0.5), 0.032, 1.0, 1.0, 1.7)
			_disc(_c, Vector2(0.81, 0.5), 0.032, 1.0, 1.0, 1.7)
			for yy: float in [0.37, 0.45, 0.61]:
				_line(_c, Vector2(0.34, yy), Vector2(0.66, yy), 0.016)
			var seal: PackedFloat32Array = _acc_layer(Color("#8a2a22"))
			_disc(seal, Vector2(0.5, 0.55), 0.13)
			_poly(seal, [Vector2(0.44, 0.64), Vector2(0.4, 0.86), Vector2(0.47, 0.8), Vector2(0.5, 0.88), Vector2(0.53, 0.8), Vector2(0.6, 0.86), Vector2(0.56, 0.64)])
			_disc(_c, Vector2(0.5, 0.55), 0.075, 1.0)
			var core: PackedFloat32Array = _acc_layer(Color("#a6382c"))
			_disc(core, Vector2(0.5, 0.55), 0.055)
		"codex":
			_rrect(_g, Vector2(0.20, 0.14), Vector2(0.80, 0.86), 0.035)
			_line(_c, Vector2(0.31, 0.16), Vector2(0.31, 0.84), 0.02)
			for yy: float in [0.26, 0.74]:
				_line(_c, Vector2(0.20, yy), Vector2(0.31, yy), 0.014)
			for yy: float in [0.2, 0.8]:
				_line(_c, Vector2(0.4, yy), Vector2(0.72, yy), 0.012)
			# Corner studs.
			for cp: Vector2 in [Vector2(0.72, 0.22), Vector2(0.72, 0.78)]:
				_disc(_c, cp, 0.016)
			# Padlock.
			var lock: PackedFloat32Array = _acc_layer(Color("#9a8040"))
			_arc(lock, Vector2(0.55, 0.45), 0.085, PI, TAU, 0.04)
			_line(lock, Vector2(0.465, 0.45), Vector2(0.465, 0.5), 0.04)
			_line(lock, Vector2(0.635, 0.45), Vector2(0.635, 0.5), 0.04)
			_rrect(lock, Vector2(0.45, 0.5), Vector2(0.65, 0.7), 0.025)
			var hole: PackedFloat32Array = _acc_layer(Color("#1a1612"))
			_disc(hole, Vector2(0.55, 0.57), 0.026)
			_poly(hole, [Vector2(0.535, 0.58), Vector2(0.565, 0.58), Vector2(0.575, 0.65), Vector2(0.525, 0.65)])
		"skills":
			_poly(_g, [Vector2(0.5, 0.09), Vector2(0.74, 0.2), Vector2(0.81, 0.52), Vector2(0.72, 0.84), Vector2(0.55, 0.92), Vector2(0.36, 0.9), Vector2(0.22, 0.72), Vector2(0.2, 0.36), Vector2(0.3, 0.17)])
			_line(_c, Vector2(0.3, 0.19), Vector2(0.36, 0.34), 0.012)
			_line(_c, Vector2(0.72, 0.8), Vector2(0.62, 0.7), 0.012)
			var rune: PackedFloat32Array = _acc_layer(Color("#5ab4ff"))
			_line(rune, Vector2(0.5, 0.26), Vector2(0.5, 0.76), 0.055)
			_line(rune, Vector2(0.5, 0.42), Vector2(0.67, 0.3), 0.05)
			_line(rune, Vector2(0.5, 0.56), Vector2(0.33, 0.44), 0.05)
			_line(rune, Vector2(0.5, 0.64), Vector2(0.66, 0.76), 0.05)
	_compose(name)


# ---- composition ------------------------------------------------------------------------------------------------

func _down(layer: PackedFloat32Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(N * N)
	var w: int = N * SS
	for y: int in N:
		for x: int in N:
			var s: float = 0.0
			for j: int in SS:
				for i: int in SS:
					s += layer[(y * SS + j) * w + x * SS + i]
			out[y * N + x] = s / float(SS * SS)
	return out


func _blur(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(N * N)
	var tmp: PackedFloat32Array = PackedFloat32Array()
	tmp.resize(N * N)
	for y: int in N:
		for x: int in N:
			var s: float = 0.0
			for d: int in range(-r, r + 1):
				s += a[y * N + clampi(x + d, 0, N - 1)]
			tmp[y * N + x] = s / float(2 * r + 1)
	for y: int in N:
		for x: int in N:
			var s2: float = 0.0
			for d: int in range(-r, r + 1):
				s2 += tmp[clampi(y + d, 0, N - 1) * N + x]
			out[y * N + x] = s2 / float(2 * r + 1)
	return out


func _compose(name: String) -> void:
	var g: PackedFloat32Array = _down(_g)
	var c: PackedFloat32Array = _down(_c)
	var gb: PackedFloat32Array = _blur(g, 2)
	var shadow: PackedFloat32Array = _blur(g, 4)
	var accs: Array = []
	var seed: int = 7000 + name.hash() % 997
	var acc_cov: PackedFloat32Array = PackedFloat32Array()
	acc_cov.resize(N * N)
	for a: Array in _acc:
		var cov: PackedFloat32Array = _down(a[1])
		accs.append([a[0], cov, _blur(cov, 1)])
		for i: int in N * N:
			acc_cov[i] = maxf(acc_cov[i], cov[i])
	var img: Image = Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y: int in N:
		for x: int in N:
			var i: int = y * N + x
			var u: float = float(x) / float(N)
			var v: float = float(y) / float(N)
			# Engraved stone plate.
			var n1: float = A.noise2(u * 9.0, v * 9.0, seed) * 0.6 + A.noise2(u * 31.0, v * 31.0, seed + 1) * 0.4
			var plate: Color = Color("#1d1c1a").lerp(Color("#3a3833"), clampf(n1, 0.0, 1.0))
			plate = plate * (0.72 + 0.28 * (1.0 - clampf(Vector2(u - 0.5, v - 0.5).length() * 1.5, 0.0, 1.0)))
			# Chisel scratches.
			var sc: float = A.noise2(u * 3.0 + v * 40.0, v * 3.0 - u * 6.0, seed + 2)
			if sc > 0.78:
				plate = plate * 0.82
			var col: Color = plate
			# Drop shadow of the glyph (down-right).
			var sx: int = clampi(x - 2, 0, N - 1)
			var sy: int = clampi(y - 3, 0, N - 1)
			col = col * (1.0 - 0.6 * shadow[sy * N + sx])
			# Metal glyph: bevel from the blurred coverage gradient, light from the top left.
			var gx: float = gb[y * N + clampi(x + 1, 0, N - 1)] - gb[y * N + clampi(x - 1, 0, N - 1)]
			var gy: float = gb[clampi(y + 1, 0, N - 1) * N + x] - gb[clampi(y - 1, 0, N - 1) * N + x]
			var shade: float = clampf(0.62 - (gx + gy) * 2.2, 0.15, 1.35)
			var tarn: float = A.noise2(u * 14.0, v * 14.0, seed + 3) * 0.5 + A.noise2(u * 48.0, v * 48.0, seed + 4) * 0.5
			var metal: Color = Color("#5d5a52").lerp(Color("#a09a88"), clampf(tarn * 1.2, 0.0, 1.0)) * shade
			# Verdigris / rust in the low spots.
			if tarn < 0.34:
				metal = metal.lerp(Color("#4a5c50") * shade, 0.45)
			metal.a = 1.0
			col = col.lerp(metal, g[i])
			# Engraved cuts: dark groove with a thin lit lower edge.
			var cut: float = c[i]
			var cb: float = c[clampi(y - 1, 0, N - 1) * N + x]
			col = col.lerp(Color("#0d0c0b"), cut * 0.9 * g[i])
			col = col.lerp(col * 1.3, clampf(cb - cut, 0.0, 1.0) * 0.5 * g[i])
			# Accents (wax, brass, rune glow, X) with the same bevel.
			for a: Array in accs:
				var cov: float = (a[1] as PackedFloat32Array)[i]
				if cov <= 0.0:
					continue
				var ab: PackedFloat32Array = a[2]
				var ax: float = ab[y * N + clampi(x + 1, 0, N - 1)] - ab[y * N + clampi(x - 1, 0, N - 1)]
				var ay: float = ab[clampi(y + 1, 0, N - 1) * N + x] - ab[clampi(y - 1, 0, N - 1) * N + x]
				var ash: float = clampf(0.85 - (ax + ay) * 1.4, 0.45, 1.3)
				var ac: Color = a[0]
				var lit: Color = ac * ash
				lit.a = 1.0
				col = col.lerp(lit, cov)
			# Rune glow (halo around the blue accent only).
			if name == "skills":
				var halo: float = (accs[0][2] as PackedFloat32Array)[i]
				col = col + Color("#5ab4ff") * halo * 0.25 * (1.0 - acc_cov[i])
			# Plate frame: lit top-left edge, dark bottom-right, 2 px.
			var e: int = mini(mini(x, y), mini(N - 1 - x, N - 1 - y))
			if e < 2:
				var lit_edge: bool = x < 2 or y < 2
				col = col.lerp(Color("#6a655a") if lit_edge else Color("#0a0908"), 0.7)
			col.a = 1.0
			# Rounded corners.
			var rr: float = 12.0
			var cx: float = maxf(rr - float(mini(x, N - 1 - x)) - 0.5, 0.0)
			var cy: float = maxf(rr - float(mini(y, N - 1 - y)) - 0.5, 0.0)
			col.a = clampf(rr - sqrt(cx * cx + cy * cy) + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, col)
	A.save_png(img, OUT + name + ".png")
	print("  ", name)
