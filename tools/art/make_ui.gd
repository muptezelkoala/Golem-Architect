extends SceneTree
## UI skin (Aşama 27), drawn procedurally, seeded and reproducible (no ready-made art):
##   godot --headless --path godot -s "$PWD/tools/art/make_ui.gd"
## -> godot/assets/gen/ui/*.png. One language: dark stone fill, wrought-iron frame with a lit top-left bevel, an
## engraved inner groove, thin copper corner ornaments with rivets; red / copper accents only.
##   panel.png (opaque window), panel_glass.png (translucent: dialog, HUD), button.png / button_down.png /
##   button_sel.png (copper rim), bar.png (HP / XP frame), ring.png (skill button stone ring, translucent face),
##   ring_lock.png, joy_base.png, joy_knob.png, rune_<attack|dodge|s0..s3|gather|talk>.png (white glyphs).
## Every frame is a 9-slice: data/port/ui.json "skin" holds the margins.

const OUT: String = "res://assets/gen/ui/"
const SS: int = 3

const STONE_A: Color = Color("#1d1c1f")
const STONE_B: Color = Color("#2a282b")
const IRON: Color = Color("#2f2c2b")
const IRON_HI: Color = Color("#5a534d")
const IRON_LO: Color = Color("#0e0d0e")
const COPPER: Color = Color("#a5653d")
const COPPER_HI: Color = Color("#d89a63")
const COPPER_LO: Color = Color("#5a3019")
const GROOVE: Color = Color("#0b0a0b")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_frame("panel", 96, 1.0, 7.0, true)
	_frame("panel_glass", 96, 0.8, 7.0, true)
	_frame("button", 64, 1.0, 4.0, false)
	_frame("button_down", 64, 1.0, 4.0, false, 0.65)
	_frame("button_sel", 64, 1.0, 4.0, true, 1.12)
	_bar()
	_ring("ring", 128, false)
	_ring("ring_lock", 128, true)
	_joy_base()
	_joy_knob()
	for r: String in ["attack", "dodge", "s0", "s1", "s2", "s3", "gather", "talk"]:
		_rune(r)
	print("make_ui: ok")
	quit()


# ---- noise ------------------------------------------------------------------------------------------------------

func _h(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _vn(x: float, y: float, s: int) -> float:
	var ix: int = floori(x)
	var iy: int = floori(y)
	var fx: float = x - ix
	var fy: float = y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(_h(ix, iy, s), _h(ix + 1, iy, s), fx), lerpf(_h(ix, iy + 1, s), _h(ix + 1, iy + 1, s), fx), fy)


## Stone fill: two octaves + speckle, tileable enough for a 9-slice centre.
func _stone(x: float, y: float, s: int) -> Color:
	var n: float = _vn(x * 0.09, y * 0.09, s) * 0.6 + _vn(x * 0.31, y * 0.31, s + 7) * 0.3 + _h(int(x), int(y), s + 3) * 0.1
	return STONE_A.lerp(STONE_B, n)


# ---- frame ------------------------------------------------------------------------------------------------------

## A 9-slice frame of size n: iron rim width `rim`, groove inset, copper corners. alpha = centre opacity.
func _frame(name: String, n: int, alpha: float, rim: float, corners: bool, tone: float = 1.0) -> void:
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var acc: Color = Color(0, 0, 0, 0)
			for sy: int in SS:
				for sx: int in SS:
					var px: float = x + (sx + 0.5) / SS
					var py: float = y + (sy + 0.5) / SS
					acc += _frame_px(px, py, float(n), alpha, rim, corners, tone)
			img.set_pixel(x, y, acc / float(SS * SS))
	# Stored at 2x (cubic): the rim and the ornaments stay visible on 1440p+ screens (margins in ui_theme double).
	img.resize(n * 2, n * 2, Image.INTERPOLATE_CUBIC)
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _frame_px(x: float, y: float, n: float, alpha: float, rim: float, corners: bool, tone: float) -> Color:
	var d: float = minf(minf(x, y), minf(n - x, n - y))
	# Rounded outer corner (radius 3).
	var cx: float = clampf(x, 3.0, n - 3.0)
	var cy: float = clampf(y, 3.0, n - 3.0)
	if Vector2(x - cx, y - cy).length() > 3.0:
		return Color(0, 0, 0, 0)
	var c: Color
	if d < rim:
		# Iron rim: bevel lit from the top left, dark bottom right, hammer noise.
		var t: float = d / rim
		var lit: float = 0.0
		if x < n * 0.5 and x <= y and x <= n - y:
			lit = 1.0
		elif y < n * 0.5 and y <= x and y <= n - x:
			lit = 1.0
		else:
			lit = -1.0
		c = IRON.lerp(IRON_HI if lit > 0.0 else IRON_LO, (1.0 - abs(t - 0.5) * 2.0) * 0.0 + (1.0 - t) * 0.65)
		c = c.lerp(IRON_LO, 0.3 * _vn(x * 0.7, y * 0.7, 5))
		if d < 1.0:
			c = IRON_LO
		c.a = 1.0
	else:
		c = _stone(x, y, 11)
		# Engraved groove two px inside the rim: dark line, lit line under it.
		var g: float = d - rim
		if g > 2.0 and g < 3.2:
			c = GROOVE
		elif g >= 3.2 and g < 4.0:
			c = c.lerp(Color("#3c393a"), 0.6)
		# Inner shadow under the rim.
		c = c.darkened(0.35 * (1.0 - smoothstep(0.0, 6.0, g)))
		c.a = alpha
	if corners:
		var cc: Color = _corner(x, y, n, rim)
		if cc.a > 0.0:
			c = c.lerp(cc, cc.a)
			c.a = maxf(c.a, cc.a)
	c = Color(c.r * tone, c.g * tone, c.b * tone, c.a)
	return c


## Copper corner bracket: an L along both edges with a rivet and a small leaf curl.
func _corner(x: float, y: float, n: float, rim: float) -> Color:
	var lx: float = minf(x, n - x)
	var ly: float = minf(y, n - y)
	var arm: float = rim + 10.0
	var w: float = 2.2
	var inset: float = rim * 0.5
	var hit: float = 0.0
	if lx < arm and absf(ly - inset) < w * 0.5 and lx > 1.0:
		hit = 1.0
	if ly < arm and absf(lx - inset) < w * 0.5 and ly > 1.0:
		hit = 1.0
	# Leaf curl: quarter circle at the end of each arm.
	var r1: float = Vector2(lx - arm, ly - inset - 2.0).length()
	if absf(r1 - 2.0) < 0.8 and lx > arm - 1.0:
		hit = 1.0
	var r2: float = Vector2(lx - inset - 2.0, ly - arm).length()
	if absf(r2 - 2.0) < 0.8 and ly > arm - 1.0:
		hit = 1.0
	var rv: float = Vector2(lx - inset, ly - inset).length()
	if rv < 2.6:
		var sh: float = clampf(1.0 - rv / 2.6, 0.0, 1.0)
		return Color(COPPER.lerp(COPPER_HI, sh), 1.0)
	if hit > 0.0:
		var lit: float = 0.5 + 0.5 * sin((lx + ly) * 0.4)
		return Color(COPPER_LO.lerp(COPPER, 0.6 + 0.4 * lit), 1.0)
	return Color(0, 0, 0, 0)


# ---- bar --------------------------------------------------------------------------------------------------------

func _bar() -> void:
	var w: int = 96
	var h: int = 24
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var d: float = minf(minf(x + 0.5, y + 0.5), minf(w - x - 0.5, h - y - 0.5))
			var c: Color
			if d < 3.0:
				var top: bool = y < h * 0.5
				c = IRON.lerp(IRON_HI if top else IRON_LO, (1.0 - d / 3.0) * 0.6)
				if d < 1.0:
					c = IRON_LO
				c.a = 1.0
			else:
				c = Color(0.03, 0.03, 0.035, 0.82)
			img.set_pixel(x, y, c)
	# Copper studs at both ends.
	for sx: float in [5.0, w - 5.0]:
		for y: int in h:
			for x: int in w:
				var r: float = Vector2(x + 0.5 - sx, y + 0.5 - h * 0.5).length()
				if r < 2.4:
					img.set_pixel(x, y, Color(COPPER.lerp(COPPER_HI, 1.0 - r / 2.4), 1.0))
	img.resize(w * 2, h * 2, Image.INTERPOLATE_CUBIC)
	img.save_png(ProjectSettings.globalize_path(OUT + "bar.png"))


# ---- rings ------------------------------------------------------------------------------------------------------

func _ring(name: String, n: int, locked: bool) -> void:
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c0: float = n * 0.5
	var ro: float = c0 - 1.5
	var ri: float = ro * 0.8
	for y: int in n:
		for x: int in n:
			var acc: Color = Color(0, 0, 0, 0)
			for sy: int in SS:
				for sx: int in SS:
					var px: float = x + (sx + 0.5) / SS - c0
					var py: float = y + (sy + 0.5) / SS - c0
					var r: float = sqrt(px * px + py * py)
					var c: Color = Color(0, 0, 0, 0)
					if r < ro:
						if r > ri:
							# Stone ring: chiselled segments (8 blocks), bevel lit from the top left.
							var a: float = atan2(py, px)
							var seg: float = fposmod(a / TAU * 8.0 + 0.5, 1.0)
							c = _stone(px * 3.0 + 200.0, py * 3.0 + 200.0, 23).lightened(0.18)
							var t: float = (r - ri) / (ro - ri)
							var lit: float = -(px + py) / maxf(1.0, r) * 0.7071
							c = c.lerp(Color("#6a6460") if lit > 0.0 else IRON_LO, absf(lit) * (1.0 - absf(t - 0.5) * 2.0) * 0.55)
							if seg < 0.03 or seg > 0.97:
								c = GROOVE
							if t < 0.08 or t > 0.92:
								c = IRON_LO
							c.a = 1.0
						else:
							# Face: dark translucent glass of stone; inner rim shadow.
							c = Color(0.06, 0.06, 0.07, 0.62 if not locked else 0.8)
							c = c.darkened(0.4 * (1.0 - smoothstep(0.0, 6.0, ri - r)))
					acc += c
			img.set_pixel(x, y, acc / float(SS * SS))
	if not locked:
		# Copper keystone at the top.
		for y: int in n:
			for x: int in n:
				var px: float = x + 0.5 - c0
				var py: float = y + 0.5 - c0
				var r: float = sqrt(px * px + py * py)
				if r > ri - 1.0 and r < ro - 1.0 and absf(px) < 4.0 and py < 0.0:
					img.set_pixel(x, y, Color(COPPER.lerp(COPPER_HI, 0.5 + 0.5 * (r - ri) / (ro - ri)), 1.0))
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _joy_base() -> void:
	var n: int = 256
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c0: float = n * 0.5
	for y: int in n:
		for x: int in n:
			var px: float = x + 0.5 - c0
			var py: float = y + 0.5 - c0
			var r: float = sqrt(px * px + py * py)
			var c: Color = Color(0, 0, 0, 0)
			if r < c0 - 2.0:
				c = Color(0.05, 0.05, 0.06, 0.38)
				if r > c0 - 12.0:
					var lit: float = -(px + py) / maxf(1.0, r) * 0.7071
					c = IRON.lerp(IRON_HI if lit > 0.0 else IRON_LO, absf(lit) * 0.6)
					c.a = 0.92
					if r > c0 - 4.0 or r < c0 - 11.0:
						c = Color(IRON_LO, 0.95)
				# Four copper notches (N, E, S, W).
				var a: float = fposmod(atan2(py, px) + PI * 0.25, PI * 0.5) - PI * 0.25
				if absf(a) < 0.05 and r > c0 - 24.0 and r < c0 - 12.0:
					c = Color(COPPER, 0.95)
			img.set_pixel(x, y, c)
	img.save_png(ProjectSettings.globalize_path(OUT + "joy_base.png"))


func _joy_knob() -> void:
	var n: int = 128
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c0: float = n * 0.5
	for y: int in n:
		for x: int in n:
			var acc: Color = Color(0, 0, 0, 0)
			for sy: int in SS:
				for sx: int in SS:
					var px: float = x + (sx + 0.5) / SS - c0
					var py: float = y + (sy + 0.5) / SS - c0
					var r: float = sqrt(px * px + py * py)
					var c: Color = Color(0, 0, 0, 0)
					if r < c0 - 2.0:
						c = _stone(px * 2.0 + 90.0, py * 2.0 + 90.0, 31).lightened(0.25)
						var lit: float = -(px + py) / maxf(1.0, c0) * 0.7071
						c = c.lightened(maxf(0.0, lit) * 0.25).darkened(maxf(0.0, -lit) * 0.4)
						if r > c0 - 8.0:
							c = COPPER_LO.lerp(COPPER, 0.5 + 0.5 * maxf(0.0, lit * 2.0))
						if r > c0 - 3.0:
							c = IRON_LO
						c.a = 0.95
					acc += c
			img.set_pixel(x, y, acc / float(SS * SS))
	img.save_png(ProjectSettings.globalize_path(OUT + "joy_knob.png"))


# ---- runes ------------------------------------------------------------------------------------------------------

## Rune glyphs as stroked segments in 0..1 (white; tinted at draw time). Chiselled look: thick strokes with
## wedge ends.
const RUNES: Dictionary = {
	"attack": [[0.2, 0.8, 0.78, 0.22], [0.62, 0.22, 0.78, 0.22], [0.78, 0.22, 0.78, 0.38], [0.3, 0.58, 0.42, 0.7], [0.18, 0.82, 0.28, 0.72]],
	"dodge": [[0.22, 0.5, 0.7, 0.5], [0.55, 0.32, 0.75, 0.5], [0.55, 0.68, 0.75, 0.5], [0.2, 0.3, 0.38, 0.3], [0.2, 0.7, 0.38, 0.7]],
	"s0": [[0.5, 0.18, 0.5, 0.82], [0.22, 0.82, 0.78, 0.82], [0.28, 0.45, 0.5, 0.18], [0.72, 0.45, 0.5, 0.18]],
	"s1": [[0.3, 0.2, 0.3, 0.8], [0.3, 0.2, 0.7, 0.42], [0.7, 0.42, 0.3, 0.6], [0.3, 0.6, 0.72, 0.8]],
	"s2": [[0.5, 0.15, 0.5, 0.85], [0.22, 0.35, 0.78, 0.65], [0.78, 0.35, 0.22, 0.65]],
	"s3": [[0.25, 0.8, 0.5, 0.2], [0.5, 0.2, 0.75, 0.8], [0.35, 0.56, 0.65, 0.56], [0.5, 0.2, 0.5, 0.05]],
	"gather": [[0.3, 0.82, 0.62, 0.3], [0.52, 0.22, 0.78, 0.36], [0.52, 0.22, 0.6, 0.4], [0.78, 0.36, 0.6, 0.4]],
	"talk": [[0.2, 0.25, 0.8, 0.25], [0.8, 0.25, 0.8, 0.62], [0.8, 0.62, 0.45, 0.62], [0.45, 0.62, 0.3, 0.8], [0.3, 0.8, 0.32, 0.62], [0.2, 0.25, 0.2, 0.62], [0.2, 0.62, 0.32, 0.62]],
}


func _rune(name: String) -> void:
	var n: int = 96
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var segs: Array = RUNES[name]
	var w: float = 0.085
	for y: int in n:
		for x: int in n:
			var cov: float = 0.0
			var shade: float = 0.0
			for sy: int in SS:
				for sx: int in SS:
					var p: Vector2 = Vector2((x + (sx + 0.5) / SS) / n, (y + (sy + 0.5) / SS) / n)
					var best: float = 9.0
					var side: float = 0.0
					for s: Array in segs:
						var a: Vector2 = Vector2(s[0], s[1])
						var b: Vector2 = Vector2(s[2], s[3])
						var ab: Vector2 = b - a
						var t: float = clampf((p - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
						# Wedge: a little thinner toward the end of every stroke.
						var dd: float = (p - (a + ab * t)).length() / (1.0 - 0.3 * t)
						if dd < best:
							best = dd
							side = (p - (a + ab * t)).dot(Vector2(-0.7071, -0.7071))
					if best < w * 0.5:
						cov += 1.0
						shade += 1.0 if side > 0.0 else 0.72
			if cov > 0.0:
				var v: float = shade / cov
				img.set_pixel(x, y, Color(v, v, v, cov / float(SS * SS)))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	img.save_png(ProjectSettings.globalize_path(OUT + "rune_" + name + ".png"))
