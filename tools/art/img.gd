extends SceneTree
## Image helper (Aşama 30.5+31): PNG -> JPG (scaled), side-by-side strips.
##   godot --headless -s tools/art/img.gd -- jpg IN.png OUT.jpg [WIDTH] [QUALITY]
##   godot --headless -s tools/art/img.gd -- strip OUT.jpg WIDTH A.png B.png [C.png ...]   (horizontal, each WIDTH px wide)


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() >= 3 and a[0] == "jpg":
		var img: Image = Image.load_from_file(a[1])
		var w: int = a[3].to_int() if a.size() > 3 else 1600
		var q: float = a[4].to_float() if a.size() > 4 else 0.85
		if img.get_width() > w:
			img.resize(w, int(img.get_height() * float(w) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(a[2], q)
	elif a.size() >= 4 and a[0] == "strip":
		var w2: int = a[2].to_int()
		var ims: Array[Image] = []
		var h: int = 0
		for i: int in range(3, a.size()):
			var im: Image = Image.load_from_file(a[i])
			im.convert(Image.FORMAT_RGB8)
			im.resize(w2, int(im.get_height() * float(w2) / im.get_width()), Image.INTERPOLATE_LANCZOS)
			h = maxi(h, im.get_height())
			ims.append(im)
		var out: Image = Image.create(w2 * ims.size() + 6 * (ims.size() - 1), h, false, Image.FORMAT_RGB8)
		out.fill(Color(0.05, 0.05, 0.05))
		for i: int in ims.size():
			out.blit_rect(ims[i], Rect2i(0, 0, w2, ims[i].get_height()), Vector2i(i * (w2 + 6), 0))
		out.save_jpg(a[1], 0.85)
	elif a.size() >= 5 and a[0] == "grid":
		# grid OUT COLS CELL files...: contact sheet, row-major
		var cols: int = a[2].to_int()
		var cell: int = a[3].to_int()
		var n: int = a.size() - 4
		var rows: int = int(ceil(float(n) / cols))
		var g: Image = Image.create(cols * (cell + 4), rows * (cell + 4), false, Image.FORMAT_RGB8)
		g.fill(Color(0.1, 0.1, 0.1))
		for i: int in n:
			var im2: Image = Image.load_from_file(a[4 + i])
			if im2 == null:
				continue
			im2.convert(Image.FORMAT_RGB8)
			im2.resize(cell, cell, Image.INTERPOLATE_BILINEAR)
			g.blit_rect(im2, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * (cell + 4), (i / cols) * (cell + 4)))
		g.save_jpg(a[1], 0.85)
	elif a.size() >= 2 and a[0] == "stats":
		# stats IN [x0 y0 x1 y1 as 0..1 fractions]: sRGB luma p10/p25/p50/p75/p90/p98, mean, mean colour, 8-bin histogram
		var im3: Image = Image.load_from_file(a[1])
		im3.convert(Image.FORMAT_RGB8)
		var r: Array[float] = [0.0, 0.0, 1.0, 1.0]
		for i: int in 4:
			if a.size() > 2 + i:
				r[i] = a[2 + i].to_float()
		var ls: PackedFloat32Array = PackedFloat32Array()
		var sum: Color = Color(0, 0, 0)
		var hist: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
		var sat_sum: float = 0.0
		var warm_n: int = 0
		var far_l: PackedFloat32Array = PackedFloat32Array()
		var near_l: PackedFloat32Array = PackedFloat32Array()
		var w3: int = im3.get_width()
		var h3: int = im3.get_height()
		for y: int in range(int(r[1] * h3), int(r[3] * h3), 4):
			for x: int in range(int(r[0] * w3), int(r[2] * w3), 4):
				var c: Color = im3.get_pixel(x, y)
				var l: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				ls.append(l)
				sum += c
				sat_sum += c.s
				if l > 0.4 and c.r > c.b * 1.5 and c.s > 0.35:
					warm_n += 1
				var fy: float = float(y - int(r[1] * h3)) / maxf(1.0, (r[3] - r[1]) * h3)
				if fy < 0.3:
					far_l.append(l)
				elif fy > 0.7:
					near_l.append(l)
				hist[mini(int(l * 8.0), 7)] += 1
		ls.sort()
		var n: int = ls.size()
		sum /= float(n)
		var hs: Array[String] = []
		for i: int in 8:
			hs.append("%d" % roundi(100.0 * hist[i] / n))
		print("EXTRA sat %.3f warm%% %.2f far_std %.3f near_std %.3f far_mean %.3f" % [sat_sum / n, 100.0 * warm_n / n, _std(far_l), _std(near_l), _mean(far_l)])
		print("STATS p10 %.3f p25 %.3f p50 %.3f p75 %.3f p90 %.3f p98 %.3f mean_rgb %.3f %.3f %.3f hist%% %s" % [ls[n / 10], ls[n / 4], ls[n / 2], ls[n * 3 / 4], ls[n * 9 / 10], ls[n * 98 / 100], sum.r, sum.g, sum.b, "/".join(hs)])
	else:
		push_error("usage: jpg IN OUT [W] [Q] | strip OUT W A B ...")
	quit()


func _mean(a: PackedFloat32Array) -> float:
	var t: float = 0.0
	for v: float in a:
		t += v
	return t / maxf(1.0, float(a.size()))


func _std(a: PackedFloat32Array) -> float:
	var m: float = _mean(a)
	var t: float = 0.0
	for v: float in a:
		t += (v - m) * (v - m)
	return sqrt(t / maxf(1.0, float(a.size())))
