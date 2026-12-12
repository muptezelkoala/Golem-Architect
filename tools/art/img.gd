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
	else:
		push_error("usage: jpg IN OUT [W] [Q] | strip OUT W A B ...")
	quit()
