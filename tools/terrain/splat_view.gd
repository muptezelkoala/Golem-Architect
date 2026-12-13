extends SceneTree
## Debug: top-down PNG of the baked splat (dominant layer colour, shaded by the relief normal) over a rect.
##   godot --headless --path godot -s ../tools/terrain/splat_view.gd -- OUT.png [x0 z0 x1 z1]
const COLS: Array[Color] = [Color("5a4632"), Color("a08860"), Color("3a2c22"), Color("4f7a3a"), Color("b0662a"), Color("9a8a3a"), Color("7fc04f"), Color("9a9a9a"), Color("e0d8c0"), Color("606070"), Color("4060c0"), Color("ff00ff")]

func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var r: Array[float] = [-77.0, -109.0, 73.0, 41.0]
	if a.size() >= 5:
		r = [float(a[1]), float(a[2]), float(a[3]), float(a[4])]
	var b: TerrainBake = TerrainBake.load_for(DataStore.load_json("world"))
	var gl: GroundLayers = GroundLayers.new(null)
	var w: int = int((r[2] - r[0]) / 0.5)
	var h: int = int((r[3] - r[1]) / 0.5)
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	var cnt: PackedInt32Array = PackedInt32Array()
	cnt.resize(12)
	for j: int in h:
		for i: int in w:
			var x: float = r[0] + i * 0.5
			var z: float = r[1] + j * 0.5
			var ws: PackedFloat32Array = b.weights(x, z, gl.layer_count())
			var bi: int = 0
			for q: int in ws.size():
				if ws[q] > ws[bi]:
					bi = q
			cnt[bi] += 1
			var nrm: Vector3 = b.normal(x, z)
			var sh: float = clampf(nrm.dot(Vector3(-0.5, 0.7, -0.5).normalized()) * 1.1, 0.3, 1.2)
			img.set_pixel(i, j, COLS[bi] * sh)
	img.save_png(a[0])
	var s: String = ""
	for q: int in gl.layer_count():
		s += "%s %.0f%%  " % [gl.layer_names[q], 100.0 * cnt[q] / float(w * h)]
	print("SPLATVIEW " + s)
	quit()
