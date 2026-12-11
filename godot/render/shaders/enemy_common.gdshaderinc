// Enemy look (Aşama 23.5): KayKit atlas -> theme "enemy" grade (pale, dirty); tint rgb <= 1 multiplies albedo
// (blind grey, corpse dark), the part above 1 is a white hit flash (emission).
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

varying vec3 v_wpos;
varying vec3 v_wnormal;
// Eye glow (rank color per enemy type, data/art/view.json eyes): atlas column of the eye balls (make_skeleton.gd U_EYE).
uniform vec3 eye_color : source_color = vec3(0.4, 0.8, 1.0);
uniform float eye_strength = 5.0;
uniform vec2 eye_u = vec2(0.755, 0.805);
// Readability (Aşama 23.7 lighting sets): rim glow as emission (independent of scene lights), eye brightness.
uniform float rim_glow = 0.0;
uniform vec3 rim_color : source_color = vec3(0.54, 0.64, 0.78);
uniform float eye_boost = 1.0;
varying vec4 v_tint;

// Surface (Aşama 23.8): metal and rusty armour are smoother / metallic (moon and sun glints), bone and cloth matte.
void enemy_surface(vec2 uv, out float rough, out float metal) {
	float m = step(0.83, uv.x) * step(uv.x, 0.87);
	float r = step(0.91, uv.x);
	rough = mix(mix(0.88, 0.42, m), 0.7, r);
	metal = m * 0.55 + r * 0.2;
}

void enemy_fragment(vec2 uv, out vec3 albedo, out vec3 emission) {
	vec3 c = texture(albedo_tex, uv).rgb * min(v_tint.rgb, vec3(1.0));
	albedo = art_grade(c, v_wpos, v_wnormal);
	emission = max(v_tint.rgb - vec3(1.0), vec3(0.0)) * 1.5;
	float eye = step(eye_u.x, uv.x) * step(uv.x, eye_u.y);
	emission += eye_color * eye * eye_strength * eye_boost;
}
