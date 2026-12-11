shader_type spatial;
// Skinned enemy (SkinnedEnemyView): Godot skins the mesh; tint is a per-instance uniform.
#include "res://render/shaders/enemy_common.gdshaderinc"

instance uniform vec4 tint = vec4(1.0);

void vertex() {
	v_tint = tint;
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
