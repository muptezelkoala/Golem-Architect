extends SceneTree
## Aşama 32.3a cover visibility analysis (headless, CPU only; atlas from tools/terrain/cover_cards.py, cache outside
## the repo). Per atlas cell: alpha coverage (texels the card shader keeps: alpha >= 0.4, clutter_card.gdshader) at
## every mip level as Godot generates them, the opaque area in m², the mean linear luminance of the kept texels before
## and after the card shader's common grade (saturation 0.55, tint, vertex AO average), the luminance contrast to a
## ground albedo, and the mip level a camera reads at a given on-screen height.
## Usage: godot --headless -s tools/art/cover-vis.gd -- ATLAS.png ATLAS.json GROUND_SRGB(r,g,b 0-1) PX [PX ..]
##   PX: on-screen card heights to evaluate (e.g. the GOLEM_VIS median at camera A and B).
## Prints one GOLEM_CELL line per cell and GOLEM_VIS_DONE.

const THRESH: float = 0.4
const TINT: Vector3 = Vector3(0.74, 0.73, 0.66)
const SAT: float = 0.55
const VC: float = 0.81 # mean vertex colour: root 0.62 -> tip 1.0 (x g ~ 1), mean of the two ends


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 4:
		push_error("usage: -- ATLAS.png ATLAS.json R,G,B PX..")
		quit(1)
		return
	var img: Image = Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	var gs: PackedStringArray = a[2].split(",")
	var ground: float = _lum(Color(float(gs[0]), float(gs[1]), float(gs[2])).srgb_to_linear())
	# 32.3b-1: env MIP_ALPHA = clutter_card.gdshader mip_alpha (alpha x (1 + lod x k) before the test)
	var mip_alpha: float = float(OS.get_environment("MIP_ALPHA")) if OS.has_environment("MIP_ALPHA") else 0.0
	var pxs: Array[float] = []
	for i: int in range(3, a.size()):
		pxs.append(float(a[i]))
	# mip chain as Godot builds it (generate_mipmaps: box filter), kept as separate images
	var mips: Array[Image] = [img]
	var m: Image = img
	while m.get_width() > 8:
		var n: Image = m.duplicate()
		n.resize(m.get_width() / 2, m.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		mips.append(n)
		m = n
	print("GOLEM_GROUND lum=%.4f" % ground)
	for c: Dictionary in meta["cells"]:
		var uv: Array = c["uv"]
		var cov: PackedFloat32Array = PackedFloat32Array()
		# 32.3b-2: colour drift per mip = largest channel change of the mean kept colour vs mip 0 (neighbour-cell bleed)
		var drift: PackedStringArray = PackedStringArray()
		var mean0: Color = Color()
		var lum0: float = 0.0
		var lumg: float = 0.0
		for li: int in mips.size():
			var im: Image = mips[li]
			var w: int = im.get_width()
			var h: int = im.get_height()
			var x0: int = int(float(uv[0]) * w)
			var y0: int = int(float(uv[1]) * h)
			var x1: int = maxi(x0 + 1, int(float(uv[2]) * w))
			var y1: int = maxi(y0 + 1, int(float(uv[3]) * h))
			var k: int = 0
			var tot: int = 0
			var ls: float = 0.0
			var lg: float = 0.0
			var cs_: Color = Color(0, 0, 0, 0)
			for y: int in range(y0, y1):
				for x: int in range(x0, x1):
					var p: Color = im.get_pixel(x, y)
					tot += 1
					if minf(1.0, p.a * (1.0 + float(li) * mip_alpha)) >= THRESH:
						k += 1
						cs_ += Color(p.r, p.g, p.b, 0.0)
						if li == 0:
							var lin: Color = p.srgb_to_linear()
							var l: float = _lum(lin)
							ls += l
							# shader grade: mix(lum, c, sat) * tint * vertex colour * brightness variation (mean 0.875)
							var g: Vector3 = Vector3(l, l, l).lerp(Vector3(lin.r, lin.g, lin.b), SAT) * TINT * VC * 0.875
							lg += 0.2126 * g.x + 0.7152 * g.y + 0.0722 * g.z
			cov.append(float(k) / float(maxi(tot, 1)))
			var mc: Color = cs_ / float(maxi(k, 1))
			if li == 0:
				mean0 = mc
			elif li <= 6:
				drift.append("%.0f" % (255.0 * maxf(absf(mc.r - mean0.r), maxf(absf(mc.g - mean0.g), absf(mc.b - mean0.b))) if k > 0 else -1.0))
			if li == 0:
				lum0 = ls / float(maxi(k, 1))
				lumg = lg / float(maxi(k, 1))
		var area: float = cov[0] * float(c["w_m"]) * float(c["h_m"])
		var hpx: float = (float(uv[3]) - float(uv[1])) * float(img.get_height())
		var at: PackedStringArray = PackedStringArray()
		for px: float in pxs:
			var lv: float = clampf(log(hpx / maxf(px, 1.0)) / log(2.0), 0.0, float(mips.size() - 1))
			var li2: int = int(round(lv))
			at.append("%dpx:mip%.1f cov%.0f%%" % [int(px), lv, 100.0 * cov[li2] / maxf(cov[0], 0.0001)])
		var cs: PackedStringArray = PackedStringArray()
		for i2: int in mini(cov.size(), 7):
			cs.append("%.0f" % (100.0 * cov[i2]))
		print("GOLEM_CELL %s src=%s kind=%s w=%.2f h=%.2f cov0=%.0f%% area=%.3fm2 lum=%.3f graded=%.3f contrast=%.2f mips=[%s] drift=[%s] %s" % [
			c["id"], c["src"], c["kind"], float(c["w_m"]), float(c["h_m"]), 100.0 * cov[0], area, lum0, lumg, lumg / maxf(ground, 0.0001),
			",".join(cs), ",".join(drift), " ".join(at)])
	print("GOLEM_VIS_DONE")
	quit(0)


static func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
