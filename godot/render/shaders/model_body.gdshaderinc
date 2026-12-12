// Models (procedural and generated vertex-colored meshes): one look via art_grade (Aşama 23.5). Vertex alpha < 1 marks
// fire (torch flame, lit window): warm emission (1 - alpha) with flicker, the only warm accent (ART_DIRECTION).
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal = false;
uniform bool vertex_color_srgb = true;
uniform float roughness_value = 0.92;
uniform float fire_strength = 4.0;
uniform float rim_amount = 0.25;
// Aşama 27 banner cloth sway (banner material only): vertices away from the pole (local +x) below the crossbar.
uniform float sway = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnormal;

void vertex() {
	if (sway > 0.0) {
		float w = clamp((VERTEX.x - 0.08) / 1.15, 0.0, 1.0) * (1.0 - smoothstep(3.2, 3.42, VERTEX.y));
		float ph = TIME * 2.1 + (MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.37 + VERTEX.y * 1.3 - VERTEX.x * 1.7;
		VERTEX.z += sin(ph) * 0.17 * w * sway;
		VERTEX.x -= (1.0 - cos(ph)) * 0.04 * w * sway;
	}
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
#ifdef ART_OCCLUDE
	if (art_occluded(v_wpos, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
#endif
	vec3 vc = vertex_color_srgb ? art_srgb_to_linear(COLOR.rgb) : COLOR.rgb;
	vec3 c = texture(albedo_tex, UV).rgb * vc;
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	float fire = 1.0 - COLOR.a;
	if (fire > 0.01) {
		float fl = 0.8 + 0.2 * sin(TIME * 9.0 + v_wpos.x * 3.1) * sin(TIME * 5.3 + v_wpos.z * 2.3);
		EMISSION = vc * fire * fire_strength * fl;
	}
	RIM = rim_amount;
	RIM_TINT = 0.4;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.25;
}
