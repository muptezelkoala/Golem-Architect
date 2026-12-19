extends SceneTree
## Görev 20i boot splash (replaces the Godot logo): the game's own key art (godot/guardian.png, the app icon) centred
## on a dark background, its edges fading into the dark through a soft round vignette, so the start reads as the
## game from the first frame. Reproducible:
##   godot --headless --path godot -s "$PWD/tools/art/make_splash.gd"
## -> godot/assets/splash.png (1920 x 1200, the project's viewport; shown "fit" on any screen, the bg colour fills).

const W: int = 1920
const H: int = 1200
## Art size (px) and vignette: fully opaque inside R0, gone at R1 (fractions of the art's half size).
const ART: int = 900
const R0: float = 0.62
const R1: float = 1.0
const BG: Color = Color(0.043, 0.039, 0.035)


func _init() -> void:
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path("res://guardian.png"))
	src.convert(Image.FORMAT_RGBA8)
	src.resize(ART, ART, Image.INTERPOLATE_LANCZOS)
	var out: Image = Image.create(W, H, false, Image.FORMAT_RGB8)
	out.fill(BG)
	var ox: int = (W - ART) / 2
	var oy: int = (H - ART) / 2
	var half: float = ART * 0.5
	for y: int in ART:
		for x: int in ART:
			var d: float = Vector2(x + 0.5 - half, y + 0.5 - half).length() / half
			var a: float = 1.0 - smoothstep(R0, R1, d)
			if a <= 0.0:
				continue
			# slightly darker and cooler than the icon: dark fantasy, the warm fire stays the only accent
			var c: Color = src.get_pixel(x, y)
			c = Color(c.r * 0.9, c.g * 0.9, c.b * 0.92)
			out.set_pixel(ox + x, oy + y, BG.lerp(c, a))
	var path: String = ProjectSettings.globalize_path("res://assets/splash.png")
	out.save_png(path)
	print("make_splash: ", path)
	quit()
