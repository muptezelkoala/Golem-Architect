class_name UiLayout
extends RefCounted
## Aşama 30: one layout for every in-game UI element, from the measurement table data/port/ui.json "layout".
## Unit u = min(view height, capH) / 100 px times the effective UI size (UiTheme.scale_of_view). Each element has a
## default centre (joystick bottom left, moved in and up; attack bottom right, skills on an arc around it, dodge and
## interact next to it; tab bar centred between joystick and buttons; HUD top left; pause top right; quest tracker
## under it) that the player can move and resize in the UI editor (ui_editor.gd): Settings stores per view size a
## normalised centre and an element scale (multiplied with the global UI size). Elements are kept on the screen.
## Shapes (circles / rects) are used for hit areas, the fit check and the editor's no-overlap rule.

const IDS: Array[String] = ["joystick", "attack", "skills", "dodge", "interact", "tabs", "hud", "tracker", "pause"]
const TABS: int = 5


class Item:
	extends RefCounted
	var id: String = ""
	## Bounding rect (screen px).
	var rect: Rect2 = Rect2()
	## Round parts: Vector3(x, y, r) in screen px (joystick, buttons; tab circles).
	var circles: Array[Vector3] = []
	## Rect parts (tab cells, HUD, tracker, pause).
	var rects: Array[Rect2] = []
	## Size factor of the element: global UI size × element scale (multiply table u values by unit()).
	var scale: float = 1.0
	var el_scale: float = 1.0
	var u: float = 1.0

	func unit() -> float:
		return u * scale

	func center() -> Vector2:
		return rect.get_center()

	func moved(d: Vector2) -> void:
		rect.position += d
		for i: int in circles.size():
			circles[i] += Vector3(d.x, d.y, 0.0)
		for i: int in rects.size():
			rects[i].position += d


static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Data.json("port/ui").get("layout", {})
	return _cfg


static func _f(path: String, def: float = 0.0) -> float:
	var parts: PackedStringArray = path.split(".")
	var d: Variant = cfg()
	for p: String in parts:
		if not d is Dictionary or not (d as Dictionary).has(p):
			return def
		d = (d as Dictionary)[p]
	return float(d)


static func _v(path: String) -> Vector2:
	var parts: PackedStringArray = path.split(".")
	var d: Dictionary = cfg().get(parts[0], {})
	var a: Array = d.get(parts[1], [0, 0])
	return Vector2(float(a[0]), float(a[1]))


## Table unit (px per u at 100 %).
static func base_u(view: Vector2) -> float:
	return minf(view.y, _f("capH", 1500.0)) / 100.0


static func margin(view: Vector2) -> float:
	return base_u(view) * _f("margin", 4.0)


## Top inset in viewport px: display safe area; in a window (Samsung pop-up) at least 9 % of the height (caption).
static func top_inset(view: Vector2) -> float:
	if DisplayServer.get_name() == "headless":
		return 0.0
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	var top: float = 0.0
	if win.y > 0 and safe.size.y > 0:
		top = clampf(float(safe.position.y - DisplayServer.window_get_position().y), 0.0, float(win.y) * 0.2) * view.y / float(win.y)
	return maxf(top, view.y * Hud.CAPTION_FRAC) if Hud.is_windowed(win, DisplayServer.screen_get_size()) else top


## Element shape around its centre (local coordinates) at size factor sc.
static func _shape(id: String, u: float, sc: float) -> Item:
	var it: Item = Item.new()
	it.id = id
	var k: float = u * sc
	match id:
		"joystick":
			it.circles = [Vector3(0, 0, _f("joystick.r", 14.0) * k)]
		"attack":
			it.circles = [Vector3(0, 0, _f("attack.r", 9.3) * k)]
		"dodge", "interact":
			it.circles = [Vector3(0, 0, _f(id + ".r", 5.4) * k)]
		"skills":
			var big: float = _f("attack.r", 9.3) * k
			var small: float = _f("skill.r", 5.4) * k
			var arc_r: float = big + small * 2.0
			var pts: Array[Vector2] = []
			for a: Variant in cfg().get("skill", {}).get("angles", [188, 220, 252, 284]):
				var ar: float = deg_to_rad(float(a))
				pts.append(Vector2(cos(ar), sin(ar)) * arc_r)
			var c: Vector2 = Vector2.ZERO
			var bb: Rect2 = Rect2(pts[0], Vector2.ZERO)
			for p: Vector2 in pts:
				bb = bb.expand(p)
			c = bb.get_center()
			for p: Vector2 in pts:
				it.circles.append(Vector3(p.x - c.x, p.y - c.y, small))
		"tabs":
			var d: float = _f("tab.d", 10.8) * k
			var gap: float = _f("tab.gap", 1.4) * k
			var lh: float = _f("tab.label", 1.35) * k * 1.4
			var w: float = d * TABS + gap * (TABS - 1)
			var h: float = d + lh
			for i: int in TABS:
				var x0: float = -w * 0.5 + float(i) * (d + gap)
				it.rects.append(Rect2(x0, -h * 0.5, d, h))
				it.circles.append(Vector3(x0 + d * 0.5, -h * 0.5 + d * 0.5, d * 0.5))
		"hud":
			var w2: float = _f("hud.w", 32.0) * k
			var h2: float = _f("hud.h", 6.6) * k
			it.rects = [Rect2(-w2 * 0.5, -h2 * 0.5, w2, h2)]
		"tracker":
			var lw: float = _f("tracker.w", 40.0) * k
			var lh2: float = _f("tracker.font", 1.4) * k * 1.46 * _f("tracker.lines", 2.0)
			it.rects = [Rect2(-lw * 0.5, -lh2 * 0.5, lw, lh2)]
		"pause":
			var pd: float = _f("pause.d", 7.0) * k
			it.rects = [Rect2(-pd * 0.5, -pd * 0.5, pd, pd)]
	var r: Rect2 = Rect2()
	var first: bool = true
	for c3: Vector3 in it.circles:
		var cr: Rect2 = Rect2(c3.x - c3.z, c3.y - c3.z, c3.z * 2.0, c3.z * 2.0)
		r = cr if first else r.merge(cr)
		first = false
	for rr: Rect2 in it.rects:
		r = rr if first else r.merge(rr)
		first = false
	it.rect = r
	return it


## Default element centres at global size s (offsets scale with s; the margin does not).
static func default_centers(view: Vector2, s: float, top: float) -> Dictionary:
	var u: float = base_u(view)
	var m: float = margin(view)
	var k: float = u * s
	var out: Dictionary = {}
	var jr: float = _f("joystick.r", 14.0) * k
	var ins: Vector2 = _v("joystick.inset") * u
	var joy: Vector2 = Vector2(m + jr + ins.x, view.y - m - jr - ins.y)
	out["joystick"] = joy
	var big: float = _f("attack.r", 9.3) * k
	var att: Vector2 = Vector2(view.x - m - big * 1.15, view.y - m - big * 1.15)
	out["attack"] = att
	# The skills item is centred on its bounding box: shift back to the attack-relative arc.
	var small: float = _f("skill.r", 5.4) * k
	var arc_r: float = big + small * 2.0
	var bb: Rect2 = Rect2()
	var first: bool = true
	for a: Variant in cfg().get("skill", {}).get("angles", [188, 220, 252, 284]):
		var ar: float = deg_to_rad(float(a))
		var p: Vector2 = Vector2(cos(ar), sin(ar)) * arc_r
		bb = Rect2(p, Vector2.ZERO) if first else bb.expand(p)
		first = false
	out["skills"] = att + bb.get_center()
	out["dodge"] = att + _v("dodge.at") * k
	out["interact"] = att + _v("interact.at") * k
	# Tabs: centred between the joystick and the left edge of the right-hand buttons, bottom aligned.
	var left_btn: float = INF
	for c3: Vector3 in _placed("skills", out["skills"], u, s).circles + _placed("dodge", out["dodge"], u, s).circles + _placed("attack", att, u, s).circles:
		left_btn = minf(left_btn, c3.x - c3.z * 1.15)
	var tb: Item = _shape("tabs", u, s)
	var lx: float = joy.x + jr
	out["tabs"] = Vector2((lx + left_btn) * 0.5, view.y - m * 0.6 - tb.rect.size.y * 0.5)
	var hd: Item = _shape("hud", u, s)
	out["hud"] = Vector2(0.4 * k + hd.rect.size.x * 0.5, top + 0.4 * k + hd.rect.size.y * 0.5)
	var pd: float = _f("pause.d", 7.0) * k
	var edge: float = _f("pause.edge", 1.6) * k
	out["pause"] = Vector2(view.x - edge - pd * 0.5, top + edge + pd * 0.5)
	var tr2: Item = _shape("tracker", u, s)
	out["tracker"] = Vector2(view.x - edge - tr2.rect.size.x * 0.5, top + edge + pd + 0.6 * k + tr2.rect.size.y * 0.5)
	return out


static func _placed(id: String, c: Vector2, u: float, sc: float) -> Item:
	var it: Item = _shape(id, u, sc)
	it.moved(c)
	return it


## All items for a view, global size s, top inset and the player's overrides ({id: {"c": [fx, fy], "s": es}}).
static func build(view: Vector2, s: float, top: float, user: Dictionary) -> Dictionary:
	var u: float = base_u(view)
	var defs: Dictionary = default_centers(view, s, top)
	var out: Dictionary = {}
	var es_range: Array = cfg().get("elementScale", [0.6, 1.5])
	var lo: float = float(es_range[0])
	var hi: float = float(es_range[1])
	var screen: Rect2 = Rect2(Vector2(0, top), Vector2(view.x, view.y - top))
	for id: String in IDS:
		var o: Dictionary = user.get(id, {})
		var es: float = clampf(float(o.get("s", 1.0)), lo, hi)
		var it: Item = _shape(id, u, s * es)
		it.u = u
		it.scale = s * es
		it.el_scale = es
		var c: Vector2 = defs[id]
		if o.has("c"):
			var a: Array = o["c"]
			c = Vector2(float(a[0]) * view.x, float(a[1]) * view.y)
		it.moved(c)
		it.moved(clamp_delta(it.rect, screen))
		out[id] = it
	return out


## Shift that brings r inside screen (r larger than the screen: aligned to its top left).
static func clamp_delta(r: Rect2, screen: Rect2) -> Vector2:
	var d: Vector2 = Vector2.ZERO
	if r.position.x < screen.position.x:
		d.x = screen.position.x - r.position.x
	elif r.end.x > screen.end.x:
		d.x = screen.end.x - r.end.x
	if r.position.y < screen.position.y:
		d.y = screen.position.y - r.position.y
	elif r.end.y > screen.end.y:
		d.y = screen.end.y - r.end.y
	return d


## Two items overlap (circle / rect parts; buttons with a small tap margin).
static func overlaps(a: Item, b: Item) -> bool:
	if not a.rect.grow(2.0).intersects(b.rect):
		return false
	for ca: Vector3 in a.circles:
		for cb: Vector3 in b.circles:
			if Vector2(ca.x, ca.y).distance_to(Vector2(cb.x, cb.y)) < ca.z + cb.z:
				return true
		for rb: Rect2 in b.rects:
			if _circle_rect(ca, rb):
				return true
	for ra: Rect2 in a.rects:
		for cb2: Vector3 in b.circles:
			if _circle_rect(cb2, ra):
				return true
		for rb2: Rect2 in b.rects:
			if ra.intersects(rb2):
				return true
	return false


static func _circle_rect(c: Vector3, r: Rect2) -> bool:
	var q: Vector2 = Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return q.distance_to(Vector2(c.x, c.y)) < c.z


## Default layout at size s fits: every element on the screen, none overlapping.
static func fits(view: Vector2, s: float) -> bool:
	var items: Dictionary = build(view, s, 0.0, {})
	var screen: Rect2 = Rect2(Vector2.ZERO, view)
	for i: int in IDS.size():
		var a: Item = items[IDS[i]]
		if not screen.grow(0.5).encloses(a.rect):
			return false
		for j: int in range(i + 1, IDS.size()):
			if overlaps(a, items[IDS[j]]):
				return false
	# The tab bar keeps a visible gap from the joystick and the right-hand buttons (reads as its own row).
	var sep: float = _f("tab.sep", 3.0) * base_u(view) * s
	var wide: Item = Item.new()
	wide.rect = (items["tabs"] as Item).rect.grow(sep)
	wide.rects = [wide.rect]
	for o: String in ["joystick", "attack", "skills", "dodge"]:
		if overlaps(wide, items[o]):
			return false
	return true


## Items for a view with the current Settings (effective UI size, the player's layout for this view size).
static func current(view: Vector2) -> Dictionary:
	var s: float = UiTheme.scale_of_view(view)
	var top: float = top_inset(view)
	var key: String = "%d:%d:%.3f:%.1f:%d" % [view.x, view.y, s, top, Settings.layout_rev]
	if key != _cur_key:
		_cur_key = key
		_cur = build(view, s, top, Settings.layout_for(view))
	return _cur


static var _cur_key: String = ""
static var _cur: Dictionary = {}


static func item(view: Vector2, id: String) -> Item:
	return current(view)[id]
