shader_type spatial;
// Models (procedural vertex-colored meshes and textured CC0 assets): one look via art_grade (Aşama 23.5).
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal = false;
uniform bool vertex_color_srgb = true;
uniform float roughness_value = 0.92;

varying vec3 v_wpos;
varying vec3 v_wnormal;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 vc = vertex_color_srgb ? art_srgb_to_linear(COLOR.rgb) : COLOR.rgb;
	vec3 c = texture(albedo_tex, UV).rgb * vc;
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = roughness_value;
	SPECULAR = 0.25;
}
