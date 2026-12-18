class_name MapWindow
extends Control
## Map (Aşama 24, TS-approved): drawn from world data (terrain heights, river / pond, roads; render-side image made
## once and cached), turned like the isometric camera (screen up on the map = screen up in the game). Golem, the
## village, camps as red dots: a camp's name and loot appear once the golem has come near it (Save.discovered).
## The allied village field (data/port/ui.json allianceVillage, Aşama 28) is drawn in blue when set.
## Pinch to zoom, drag to move. Aşama 25: tap a point -> destination marker + route line (Pathfind, same code the sim
## uses) -> "Go" closes the map and the golem walks there (Travel command, ends on joystick / enemy / arrival).
## Görev 16: the terrain is a tiled quadtree (MapTiles: only the visible tiles of the zoom's level, drawn within a
## frame budget, LRU) instead of one world-sized image; markers (settlements by kind, dungeons, borders, quest
## targets) come from data (MapMarkers, styles in ui.json mapMarkers). In big worlds a far destination is routed by
## NavGraph on a worker thread (its own Terrain and graph) and handed to the sim with the Travel command ("route").

static var _tiles: MapTiles
static var _tiles_key: String = ""
static var _nav: NavGraph
static var _nav_key: String = ""

var ui: GameUi
var zoom: float = 1.0
var center: Vector2 = Vector2.ZERO
var _fit_zoom: float = 1.0
var _touches: Dictionary = {}
var _font: Font
var _cfg: Dictionary = {}
var _press: Dictionary = {}
var _moved: Dictionary = {}
var _has_target: bool = false
var _target: Vector2 = Vector2.ZERO
var _route: PackedVector2Array = PackedVector2Array()
var _reached: bool = true
var _go: Button
var _clear: Button
## Görev 16: long route search in flight (WorkerThreadPool task id, -1 = none), its target, a tap waiting for it.
var _task: int = -1
var _task_res: Dictionary = {}
var _task_to: Vector2 = Vector2.ZERO
var _pending: Variant = null
var _long: bool = false
var _markers: Array[Dictionary] = []


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	_font = ThemeDB.fallback_font
	_cfg = Data.json("port/ui")
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	map_tiles()
	_markers = MapMarkers.collect(Sim.world.space, Sim.data.villages, Sim.gen.world_def.get("village", {}), Sim.data.quests, Sim.player(), SettlementReg.village_states(Sim.world))
	var p: SimEntity = Sim.player()
	center = Vector2(p.x, p.z)
	resized.connect(_refit)
	_go = UiKit.button(tr("map.go"), ui.k, ui.touch, _on_go, ui.touch * 2.6)
	_go.name = "Go"
	_go.visible = false
	add_child(_go)
	_clear = UiKit.button(tr("map.cancel"), ui.k, ui.touch, _on_clear, ui.touch * 2.0)
	_clear.name = "Clear"
	_clear.visible = false
	add_child(_clear)
	_refit()
	set_process(true)


## Görev 16: the map's terrain tiles (one per world, own Terrain instance: the sim thread has its own).
static func map_tiles() -> MapTiles:
	var key: String = "%s:%.1f" % [Sim.world.space.id if Sim.world.space != null else "", Sim.gen.half_size]
	if _tiles == null or _tiles_key != key:
		_tiles = MapTiles.create(Terrain.new(Sim.gen.terrain.def), Sim.gen.half_size)
		_tiles_key = key
	return _tiles


static func _nav_graph() -> NavGraph:
	var key: String = _tiles_key
	if _nav == null or _nav_key != key:
		_nav = NavGraph.create(Terrain.new(Sim.gen.terrain.def), Sim.world.space, Sim.gen.regions.statics if Sim.gen.regions != null else {}, Sim.world.walk_half)
		_nav_key = key
	return _nav


## World rect seen on screen (axis-aligned bounds of the turned view).
func view_rect() -> Rect2:
	var r: Rect2 = Rect2(to_world(Vector2.ZERO), Vector2.ZERO)
	for c: Vector2 in [Vector2(size.x, 0), Vector2(0, size.y), size]:
		r = r.expand(to_world(c))
	return r


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	var tl: MapTiles = map_tiles()
	var r: Rect2 = view_rect()
	var want: Array[Vector3i] = tl.visible(tl.levels - 1, r)
	want.append_array(tl.visible(tl.level_for(zoom), r))
	if tl.update(want, 6000):
		queue_redraw()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _has_target and _task_to == _target:
			_route = _task_res["points"]
			_reached = bool(_task_res["reached"])
			_long = true
			_go.visible = not _route.is_empty()
			queue_redraw()
		if _pending != null:
			var t: Vector2 = _pending
			_pending = null
			_route_to(t)


func _refit() -> void:
	var span: float = Sim.gen.half_size * 2.0 * 1.4142
	_fit_zoom = minf(size.x, size.y) / maxf(1.0, span)
	zoom = _fit_zoom * 1.6
	if _go != null:
		_go.position = Vector2(size.x * 0.5 - _go.custom_minimum_size.x - 8.0 * ui.k, size.y - ui.touch * 1.9)
		_clear.position = Vector2(size.x * 0.5 + 8.0 * ui.k, size.y - ui.touch * 1.9)
	queue_redraw()


## World -> map point (isometric turn: world (1, -1) is screen right, (1, 1) screen down).
func to_map(x: float, z: float) -> Vector2:
	var dx: float = x - center.x
	var dz: float = z - center.y
	return size * 0.5 + Vector2(dx - dz, dx + dz) * 0.70710678 * zoom


## Map point -> world (inverse of to_map).
func to_world(p: Vector2) -> Vector2:
	var s: Vector2 = (p - size * 0.5) / (0.70710678 * zoom)
	return center + Vector2((s.x + s.y) * 0.5, (s.y - s.x) * 0.5)


func _on_clear() -> void:
	_has_target = false
	_long = false
	_route = PackedVector2Array()
	_go.visible = false
	_clear.visible = false
	queue_redraw()


func _on_go() -> void:
	if not _has_target or _route.is_empty():
		return
	var flat: Array = []
	for p: Vector2 in _route:
		flat.append(p.x)
		flat.append(p.y)
	var end: Vector2 = _route[_route.size() - 1]
	var gu: GameUi = ui
	gu.close()
	if _long:
		Sim.enqueue({"type": "Travel", "entity": Sim.player_id, "x": end.x, "z": end.y, "route": flat})
		return
	Sim.enqueue({"type": "Travel", "entity": Sim.player_id, "x": end.x, "z": end.y, "points": flat})


## A tap: destination marker and route (computed here, handed to the sim by Go).
func _tap(at: Vector2) -> void:
	var w: Vector2 = to_world(at)
	var lim: float = Sim.world.walk_half - 1.0
	w = Vector2(clampf(w.x, -lim, lim), clampf(w.y, -lim, lim))
	_target = w
	_has_target = true
	_clear.visible = true
	_route_to(w)


## Route to w: a short one here (Pathfind, as before); a far one in a big world on a worker thread (NavGraph).
func _route_to(w: Vector2) -> void:
	var p: SimEntity = Sim.player()
	_long = false
	if TravelSys.big_world(Sim.world) and Sim.world.space != null and Vector2(p.x, p.z).distance_to(w) > TravelSys.LONG:
		if _task >= 0:
			_pending = w
			return
		_route = PackedVector2Array()
		_go.visible = false
		_task_to = w
		var nav: NavGraph = _nav_graph()
		var from: Vector2 = Vector2(p.x, p.z)
		_task = WorkerThreadPool.add_task(func() -> void: _task_res = nav.route(from, w))
		queue_redraw()
		return
	var r: Dictionary = Pathfind.find(Sim.world, Vector2(p.x, p.z), w)
	_route = r["points"]
	_reached = bool(r["reached"])
	_has_target = not _route.is_empty()
	_go.visible = _has_target
	_clear.visible = _has_target
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.BG)
	# Terrain: the cached tiles, coarse to fine (a missing fine tile shows its coarser one), each a turned quad.
	var tl: MapTiles = map_tiles()
	var vr: Rect2 = view_rect()
	for lv: int in range(tl.levels - 1, tl.level_for(zoom) - 1, -1):
		var tm: float = MapTiles.tile_m(lv)
		for tk: Vector3i in tl.visible(lv, vr):
			var tex: ImageTexture = tl.texture(tk)
			if tex == null:
				continue
			var og: Vector2 = tl.origin(tk)
			draw_set_transform(to_map(og.x, og.y), PI * 0.25, Vector2(zoom, zoom))
			draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(tm, tm)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var k: float = ui.k
	var fs: int = UiTheme.font(UiTheme.LABEL, k)
	var fb: int = UiTheme.font(UiTheme.BODY, k)
	_draw_markers(k, fs, fb)
	var al: Variant = _cfg.get("allianceVillage", null)
	if al is Dictionary:
		var ap: Vector2 = to_map(float(al["x"]), float(al["z"]))
		draw_circle(ap, 9.0 * k, Color("#4a8ae8"))
		_text(ap + Vector2(0, -14.0 * k), str(al.get("name", tr("map.alliance"))), fb, Color("#9cc4ff"))
	# Discovered gathering nodes (TS map icons): small diamonds in the node type's map colour.
	var types: Dictionary = Sim.data.nodes["types"]
	var seen: Array = Save.codex.get("nodes", [])
	var nd: float = 4.0 * k
	for n: Dictionary in Sim.world.nodes:
		if n.is_empty():  # Görev 14: freed region slot
			continue
		if not seen.has(str(n["id"])):
			continue
		var np: Vector2 = to_map(float(n["x"]), float(n["z"]))
		var nc: Color = Color(str((types.get(n["type"], {}) as Dictionary).get("mapColor", "#c8c4ba")))
		var dia: PackedVector2Array = PackedVector2Array([np + Vector2(0, -nd), np + Vector2(nd, 0), np + Vector2(0, nd), np + Vector2(-nd, 0)])
		draw_colored_polygon(dia, nc)
		draw_polyline(dia + PackedVector2Array([dia[0]]), Color(0, 0, 0, 0.7), 1.0 * k, true)
	# Camps.
	for c: SimWorld.CampState in Sim.world.camps:
		var cp: Vector2 = to_map(c.x, c.z)
		draw_circle(cp, 8.0 * k, Color("#d0403a"))
		draw_arc(cp, 8.0 * k, 0.0, TAU, 20, Color("#1a0c0c"), 1.5 * k, true)
		if Save.discovered.has(c.id):
			_text(cp + Vector2(0, -14.0 * k), tr("camp." + c.id), fb, UiTheme.TEXT)
			_text(cp + Vector2(0, 20.0 * k + fs), tr("map.loot") % ", ".join(camp_loot(c)), fs, UiTheme.TEXT_DIM)
		else:
			_text(cp + Vector2(0, -14.0 * k), tr("map.camp_unknown"), fs, UiTheme.TEXT_DIM)
	# Golem: arrow along its facing.
	var p: SimEntity = Sim.player()
	var gp: Vector2 = to_map(p.x, p.z)
	var f: Vector2 = to_map(p.x + cos(p.facing), p.z + sin(p.facing)) - gp
	f = f.normalized() if f.length() > 0.0 else Vector2.UP
	var sd: Vector2 = Vector2(-f.y, f.x)
	var r: float = 11.0 * k
	draw_colored_polygon(PackedVector2Array([gp + f * r * 1.3, gp + sd * r * 0.75 - f * r * 0.7, gp - sd * r * 0.75 - f * r * 0.7]), Color("#8cc8ff"))
	draw_polyline(PackedVector2Array([gp + f * r * 1.3, gp + sd * r * 0.75 - f * r * 0.7, gp - sd * r * 0.75 - f * r * 0.7, gp + f * r * 1.3]), Color("#0c1420"), 1.5 * k, true)
	if _has_target and not _route.is_empty():
		var pts: PackedVector2Array = PackedVector2Array([gp])
		for rp: Vector2 in _route:
			pts.append(to_map(rp.x, rp.y))
		draw_polyline(pts, Color(0, 0, 0, 0.8), 5.0 * k, true)
		draw_polyline(pts, Color("#f2c94c"), 2.5 * k, true)
		var tp: Vector2 = pts[pts.size() - 1]
		draw_circle(tp, 6.0 * k, Color("#f2c94c"))
		draw_arc(tp, 11.0 * k, 0.0, TAU, 24, Color("#f2c94c"), 2.0 * k, true)
		draw_arc(tp, 11.0 * k, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 1.0 * k, true)
		if not _reached:
			_text(Vector2(size.x * 0.5, size.y - ui.touch * 2.1), tr("map.unreachable"), fs, UiTheme.DANGER)
	if _task >= 0:
		_text(Vector2(size.x * 0.5, size.y - ui.touch * 2.1), tr("map.routing"), fs, UiTheme.TEXT_DIM)
	_text(Vector2(size.x * 0.5, size.y - 10.0 * k), tr("map.hint"), fs, UiTheme.TEXT_DIM)


## Görev 16 markers (MapMarkers): a village as before (ring of its radius + name; Görev 18a: ring colour by its state,
## ui.json mapMarkers.village.states); other kinds by ui.json mapMarkers
## {kind: {color, size}}: border = rect outline, others = a dot with their label (or the kind's name).
func _draw_markers(k: float, fs: int, fb: int) -> void:
	var styles: Dictionary = _cfg.get("mapMarkers", {})
	for m: Dictionary in _markers:
		var kind: String = m["kind"]
		var mp: Vector2 = to_map(float(m["x"]), float(m["z"]))
		var st: Dictionary = styles.get(kind, {})
		var col: Color = Color(str(st.get("color", "#c8b48a")))
		var label: String = tr(str(m["label"])) if str(m["label"]) != "" else tr("map." + kind)
		if kind == "village":
			var r: float = float(m["r"])
			var ring: Color = Color(str((st.get("states", {}) as Dictionary).get(str(m.get("state", "")), st.get("color", "#c8b48a"))))
			draw_arc(mp, r * zoom, 0.0, TAU, 48, ring, 2.0 * k, true)
			# Görev 19: the tier as a centre dot in the style of that tier id (ui.json mapMarkers.tiers -> hamlet .. capital)
			var ts: Dictionary = styles.get(str((styles.get("tiers", {}) as Dictionary).get(str(m.get("tier", "")), "")), {})
			if ts.has("size"):
				var tsz: float = float(ts["size"]) * k
				draw_circle(mp, tsz, Color(str(ts.get("color", "#c8b48a"))))
				draw_arc(mp, tsz, 0.0, TAU, 20, Color(0, 0, 0, 0.7), 1.5 * k, true)
			_text(mp + Vector2(0, -r * zoom - 8.0 * k), label, fb, Color("#e8dcc0"))
		elif kind == "border":
			var rc: PackedFloat64Array = m["rect"]
			var pts: PackedVector2Array = PackedVector2Array([to_map(rc[0], rc[1]), to_map(rc[2], rc[1]), to_map(rc[2], rc[3]), to_map(rc[0], rc[3]), to_map(rc[0], rc[1])])
			draw_polyline(pts, col, float(st.get("size", 2.0)) * k, true)
		else:
			var sz: float = float(st.get("size", 7.0)) * k
			if m["r"] > 0.0:
				draw_arc(mp, float(m["r"]) * zoom, 0.0, TAU, 48, col, 2.0 * k, true)
			draw_circle(mp, sz, col)
			draw_arc(mp, sz, 0.0, TAU, 20, Color(0, 0, 0, 0.7), 1.5 * k, true)
			if kind != "quest":
				_text(mp + Vector2(0, -sz - 8.0 * k), label, fb, col.lightened(0.3))


## Material names a camp's members drop (loot.json), for the discovered label.
func camp_loot(c: SimWorld.CampState) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var drops: Dictionary = Sim.data.loot.get("drops", {})
	for s: SimWorld.CampSlot in c.slots:
		for d: Dictionary in drops.get(s.enemy, []):
			var n: String = tr("material." + str(d["material"]))
			if not out.has(n):
				out.append(n)
	return out


func _text(at: Vector2, s: String, fs: int, col: Color) -> void:
	var w: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p: Vector2 = at - Vector2(w * 0.5, 0)
	draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.75))
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			_touches[t.index] = t.position
			_press[t.index] = t.position
			_moved[t.index] = _touches.size() > 1
		else:
			# A short tap with one finger sets the destination.
			if _press.has(t.index) and not bool(_moved.get(t.index, false)) and _touches.size() == 1 and (_press[t.index] as Vector2).distance_to(t.position) < 14.0 * ui.k + 8.0:
				_tap(t.position)
			_touches.erase(t.index)
			_press.erase(t.index)
			_moved.erase(t.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if _press.has(d.index) and (_press[d.index] as Vector2).distance_to(d.position) > 14.0 * ui.k + 8.0:
			_moved[d.index] = true
		if _touches.size() >= 2 and _touches.has(d.index):
			var ids: Array = _touches.keys()
			var other: Vector2 = _touches[ids[0] if ids[0] != d.index else ids[1]]
			var before: float = (_touches[d.index] as Vector2).distance_to(other)
			var after: float = d.position.distance_to(other)
			if before > 1.0:
				zoom_at((d.position + other) * 0.5, after / before)
		else:
			pan(d.relative)
		_touches[d.index] = d.position
		accept_event()
	elif event is InputEventMagnifyGesture:
		zoom_at((event as InputEventMagnifyGesture).position, (event as InputEventMagnifyGesture).factor)
	elif event is InputEventPanGesture:
		pan(-(event as InputEventPanGesture).delta * 8.0)


## Move the map by a screen delta.
func pan(d: Vector2) -> void:
	# Inverse of to_map's turn.
	var w: Vector2 = Vector2(d.x + d.y, -d.x + d.y) * 0.70710678 / zoom
	var lim: float = Sim.gen.half_size
	center = Vector2(clampf(center.x - w.x, -lim, lim), clampf(center.y - w.y, -lim, lim))
	queue_redraw()


## Zoom by factor f keeping the point `at` fixed.
func zoom_at(at: Vector2, f: float) -> void:
	var nz: float = clampf(zoom * f, _fit_zoom, maxf(_fit_zoom * 8.0, 6.0))
	var before: Vector2 = at - size * 0.5
	var w: Vector2 = Vector2(before.x + before.y, -before.x + before.y) * 0.70710678
	center += w * (1.0 / zoom - 1.0 / nz)
	zoom = nz
	queue_redraw()
