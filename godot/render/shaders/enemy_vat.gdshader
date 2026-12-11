shader_type spatial;
// VAT enemy (VatEnemyView): bone matrices baked per frame into bone_tex (3 texels = rows of a 3x4 matrix per
// skin bind, one texture row per frame); CUSTOM0 = 4 bind indices, CUSTOM1 = weights; INSTANCE_CUSTOM.r = frame
// row; instance COLOR = tint. One MultiMesh draw per enemy type.
#include "res://render/shaders/enemy_common.gdshaderinc"

uniform sampler2D bone_tex : filter_nearest, repeat_disable;

mat4 bone(int b, int row) {
	vec4 r0 = texelFetch(bone_tex, ivec2(b * 3, row), 0);
	vec4 r1 = texelFetch(bone_tex, ivec2(b * 3 + 1, row), 0);
	vec4 r2 = texelFetch(bone_tex, ivec2(b * 3 + 2, row), 0);
	return mat4(vec4(r0.x, r1.x, r2.x, 0.0), vec4(r0.y, r1.y, r2.y, 0.0), vec4(r0.z, r1.z, r2.z, 0.0), vec4(r0.w, r1.w, r2.w, 1.0));
}

void vertex() {
	int row = int(INSTANCE_CUSTOM.r + 0.5);
	mat4 m = bone(int(CUSTOM0.x + 0.5), row) * CUSTOM1.x;
	if (CUSTOM1.y > 0.0) { m += bone(int(CUSTOM0.y + 0.5), row) * CUSTOM1.y; }
	if (CUSTOM1.z > 0.0) { m += bone(int(CUSTOM0.z + 0.5), row) * CUSTOM1.z; }
	if (CUSTOM1.w > 0.0) { m += bone(int(CUSTOM0.w + 0.5), row) * CUSTOM1.w; }
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((m * vec4(NORMAL, 0.0)).xyz);
	v_tint = COLOR;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	enemy_fragment(UV, ALBEDO, EMISSION);
	EMISSION += rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_glow;
	RIM = 0.45;
	RIM_TINT = 0.3;
	enemy_surface(UV, ROUGHNESS, METALLIC);
	SPECULAR = 0.4;
}
