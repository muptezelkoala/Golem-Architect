shader_type spatial;
// Alpha-blended effect particles (smoke, dust, bone dust, chips, cracks, scorch): vfx_common.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://render/shaders/vfx_common.gdshaderinc"


void fragment() {
	vec4 t = texture(atlas, UV);
	ALBEDO = t.rgb * COLOR.rgb * light_tint;
	ALPHA = t.a * COLOR.a * v_fade * vfx_soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
}
