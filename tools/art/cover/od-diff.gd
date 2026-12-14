extends SceneTree
## Aşama 32.3b-1: overdraw frames vs the no-cover V0 frame (same camera): share of the screen where cover quads add
## layers (luma +0.02) and the mean luma there (V0 -> profile). Usage: godot --headless -s od-diff.gd -- V0.jpg A.jpg [B.jpg..]
func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var base: Image = Image.load_from_file(a[0])
	for i: int in range(1, a.size()):
		var im: Image = Image.load_from_file(a[i])
		var n: int = 0
		var hit: int = 0
		var l0: float = 0.0
		var l1: float = 0.0
		for y: int in range(0, mini(im.get_height(), base.get_height()) - 40, 2):
			for x: int in range(0, mini(im.get_width(), base.get_width()), 2):
				var c0: float = base.get_pixel(x, y).get_luminance()
				var c1: float = im.get_pixel(x, y).get_luminance()
				n += 1
				if c1 > c0 + 0.02:
					hit += 1
					l0 += c0
					l1 += c1
		print("OD %s share=%.1f%% luma %.2f -> %.2f" % [a[i].get_file(), 100.0 * hit / maxf(n, 1), l0 / maxf(hit, 1), l1 / maxf(hit, 1)])
	quit()
