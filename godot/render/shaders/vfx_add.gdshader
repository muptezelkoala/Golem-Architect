shader_type spatial;
// Additive effect particles (sparks, flames, embers, glow decals, motes, shock rings): vfx_common.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://render/shaders/vfx_common.gdshaderinc"


void fragment() {
	vec4 t = texture(atlas, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * COLOR.a * v_fade * vfx_soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
}
