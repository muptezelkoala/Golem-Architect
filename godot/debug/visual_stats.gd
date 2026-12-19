extends RefCounted
## Görev 20h visual check pixel measures (no autoload / scene dependencies: also usable from a -s SceneTree script,
## tools/visual_compare.gd). Used by debug/visual_probe.gd.

## Block luminance range below which a block counts as flat (void / sky).
const FLAT_RANGE: float = 2.5 / 255.0


## Frame statistics: luminance std, distinct colours (6-bit, sampled), share of lower-half 8 px blocks with texture.
static func image_stats(img: Image) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var sum: float = 0.0
	var sum2: float = 0.0
	var n: int = 0
	var colors: Dictionary = {}
	for y: int in range(0, h, maxi(1, h / 60)):
		for x: int in range(0, w, maxi(1, w / 96)):
			var c: Color = img.get_pixel(x, y)
			var l: float = c.get_luminance()
			sum += l
			sum2 += l * l
			n += 1
			colors[(int(c.r * 63.0) << 12) | (int(c.g * 63.0) << 6) | int(c.b * 63.0)] = true
	var mean: float = sum / float(n)
	var blocks: int = 0
	var textured: int = 0
	for by: int in range(h / 2, h - 8, 8):
		for bx: int in range(0, w - 8, 8):
			var lo: float = 1.0
			var hi: float = 0.0
			for yy: int in range(by, by + 8, 2):
				for xx: int in range(bx, bx + 8, 2):
					var l2: float = img.get_pixel(xx, yy).get_luminance()
					lo = minf(lo, l2)
					hi = maxf(hi, l2)
			blocks += 1
			if hi - lo >= FLAT_RANGE:
				textured += 1
	return {"std": snappedf(sqrt(maxf(0.0, sum2 / float(n) - mean * mean)), 0.001), "colors": colors.size(),
		"ground": snappedf(float(textured) / maxf(1.0, float(blocks)), 0.001)}


## Mean absolute colour difference of two frames (downscaled 160 x 100): tier comparison (tools/visual-check).
static func frame_diff(a: Image, b: Image) -> float:
	var x: Image = a.duplicate() as Image
	var y: Image = b.duplicate() as Image
	x.resize(160, 100, Image.INTERPOLATE_BILINEAR)
	y.resize(160, 100, Image.INTERPOLATE_BILINEAR)
	var s: float = 0.0
	for j: int in 100:
		for i: int in 160:
			var c: Color = x.get_pixel(i, j)
			var d: Color = y.get_pixel(i, j)
			s += (absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b)) / 3.0
	return s / 16000.0
