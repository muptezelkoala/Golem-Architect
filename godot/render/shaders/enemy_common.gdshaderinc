// Enemy look (Aşama 23.5): KayKit atlas -> theme "enemy" grade (pale, dirty); tint rgb <= 1 multiplies albedo
// (blind grey, corpse dark), the part above 1 is a white hit flash (emission).
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

varying vec3 v_wpos;
varying vec3 v_wnormal;
varying vec4 v_tint;

void enemy_fragment(vec2 uv, out vec3 albedo, out vec3 emission) {
	vec3 c = texture(albedo_tex, uv).rgb * min(v_tint.rgb, vec3(1.0));
	albedo = art_grade(c, v_wpos, v_wnormal);
	emission = max(v_tint.rgb - vec3(1.0), vec3(0.0)) * 1.5;
}
