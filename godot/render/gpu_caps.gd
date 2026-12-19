class_name GpuCaps
extends RefCounted
## Görev 20h (D): device-independent rendering. The paths that can differ between GPUs are checked once at start
## against the device's limits; an unsupported feature falls back to a safe path and logs ONE logcat line
## (GOLEM_GPU_WARN ...). describe() = the start log line (GPU, vendor, API, driver).
##   - Texture2DArray layers: the ground window (K x K slots x 6 planes) -> fallback: vertex-colour ground.
##   - RGBA32F sampling: the enemy bone textures (VAT).
##   - Compressed textures: the APK ships ETC2 + ASTC (export preset); without either the imported textures fail.
##   - 2D texture size: the cover atlas and the baked terrain maps are 2048 px; a lower limit fails the upload.
##   - Depth precision: 24-bit depth (D24 / D32F) for the 2 km camera far plane; 16-bit z-fights.
## A missing RenderingDevice (Compatibility renderer, headless) reports "unknown" and changes nothing.

## Needed by the game's textures (ground array 9 layers; splat window slots x 6; atlases 2048 px).
const NEED_LAYERS: int = 64
const NEED_TEX2D: int = 2048

static var _checked: bool = false
static var warnings: PackedStringArray = []
## Safe-path switches the render code reads (true = the feature is usable on this GPU).
static var splat_window_ok: bool = true


static func describe() -> String:
	check()
	var driver: PackedStringArray = OS.get_video_adapter_driver_info()
	return "gpu=\"%s\" vendor=\"%s\" api=\"%s\" driver=\"%s\" method=%s warn=%d" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version(),
		" ".join(driver), RenderingServer.get_current_rendering_method(), warnings.size()]


## Runs once: compares the device limits to what the game needs; each failure -> one warning line + safe switch.
static func check() -> void:
	if _checked:
		return
	_checked = true
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd == null:
		return
	var layers: int = int(rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_ARRAY_LAYERS))
	if layers > 0 and layers < NEED_LAYERS:
		splat_window_ok = false
		_warn("texture array layers %d < %d: ground window off, vertex-colour ground" % [layers, NEED_LAYERS])
	var t2d: int = int(rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_SIZE_2D))
	if t2d > 0 and t2d < NEED_TEX2D:
		_warn("max 2D texture %d < %d: atlases are downscaled by the driver" % [t2d, NEED_TEX2D])
	var usage: int = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var etc2: bool = rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_ETC2_R8G8B8A8_UNORM_BLOCK, usage)
	var astc: bool = rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_ASTC_4x4_UNORM_BLOCK, usage)
	var bc: bool = rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_BC7_UNORM_BLOCK, usage)
	if not etc2 and not astc and not bc:
		_warn("no ETC2 / ASTC / BC texture compression: imported textures may not load")
	if not rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT, usage):
		_warn("no RGBA32F sampling: baked enemy animation may not play")
	var d24: bool = rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D24_UNORM_S8_UINT, RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT)
	var d32: bool = rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D32_SFLOAT, RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT)
	if not d24 and not d32:
		_warn("no 24/32-bit depth buffer: distant ground may z-fight")


static func _warn(msg: String) -> void:
	warnings.append(msg)
	print("GOLEM_GPU_WARN " + msg)
