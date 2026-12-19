extends SceneTree
## Görev 58a Play Store graphics from the game's own art. Reproducible:
##   godot --headless --path godot -s "$PWD/tools/art/make_store.gd" -- OUTDIR [SHOT.png ...]
## -> OUTDIR/icon-512.png (the app icon, 512x512, 24-bit), OUTDIR/feature-1024x500.png (the boot-splash key art cropped
## to the 2.048:1 band, the whole stone head and the fire kept), OUTDIR/screenshot-N.png (each SHOT.png as 24-bit RGB,
## unscaled: Play takes 16:9..16:10 landscape up to 3840 px).


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "."
	DirAccess.make_dir_recursive_absolute(out)
	var icon: Image = Image.load_from_file(ProjectSettings.globalize_path("res://guardian.png"))
	icon.convert(Image.FORMAT_RGB8)
	icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	icon.save_png(out.path_join("icon-512.png"))
	var key: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/splash.png"))
	key.convert(Image.FORMAT_RGB8)
	var band: Image = key.get_region(Rect2i(0, 157, 1920, 937))
	band.resize(1024, 500, Image.INTERPOLATE_LANCZOS)
	band.save_png(out.path_join("feature-1024x500.png"))
	for i: int in range(1, a.size()):
		var s: Image = Image.load_from_file(a[i])
		s.convert(Image.FORMAT_RGB8)
		s.save_png(out.path_join("screenshot-%d.png" % i))
	quit()
