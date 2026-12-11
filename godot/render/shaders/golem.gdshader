shader_type spatial;
// Golem stone (Aşama 23.5): photogrammetry rock texture, triplanar in object space (moves with the parts), pale
// blue energy lines along noise contours (pulse), hit flash.
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_scale = 0.9;
uniform float tex_gain = 1.0;
// Weathering (Aşama 23.9): dirt blotches low on the body, moss on upward faces, fine dark cracks.
uniform vec3 moss_color : source_color = vec3(0.22, 0.25, 0.19);
uniform vec3 dirt_color : source_color = vec3(0.24, 0.21, 0.18);
uniform float weather = 1.0;
uniform vec3 energy_color : source_color = vec3(0.55, 0.75, 0.92);
uniform float energy_strength = 1.2;
uniform float line_scale = 2.6;
uniform float line_width = 0.05;
uniform float flash = 0.0;
// Readability (Aşama 23.7 lighting sets): rim glow as emission.
uniform float rim_glow = 0.0;
// Eye hollow glow (Aşama 23.8): very faint, pale (no blue energy).
uniform float eye_glow = 0.06;
uniform vec3 rim_color : source_color = vec3(0.54, 0.64, 0.78);

varying vec3 v_lpos;
varying vec3 v_lnormal;
varying vec3 v_wpos;
varying vec3 v_wnormal;

void vertex() {
	v_lpos = VERTEX;
	v_lnormal = NORMAL;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 b = pow(abs(v_lnormal), vec3(4.0));
	b /= (b.x + b.y + b.z);
	vec3 p = v_lpos * tex_scale + vec3(0.17, 0.31, 0.53) * COLOR.a * 7.0;
	vec3 c = texture(rock_tex, p.zy).rgb * b.x + texture(rock_tex, p.xz).rgb * b.y + texture(rock_tex, p.xy).rgb * b.z;
	// Part tone only nudges the stone (vertex colors are light greys); texture brightened to the terrain level.
	c = c * tex_gain * mix(vec3(1.0), art_srgb_to_linear(COLOR.rgb) / 0.58, 0.7);
	float n1 = art_noise(v_lpos * 3.1 + vec3(7.0));
	float n2 = art_noise(v_lpos * 9.0 + vec3(1.3));
	// Dirt: blotches, stronger toward the feet (world height above the ground under the golem ~ v_wpos.y - feet).
	float low = 1.0 - smoothstep(0.0, 1.4, v_lpos.y + 0.9);
	float dirt = smoothstep(0.45, 0.75, n1 * 0.7 + n2 * 0.3 + low * 0.35) * weather;
	c = mix(c, c * dirt_color * 2.4, dirt * 0.55);
	// Moss on faces that look up, in noisy patches.
	float up = smoothstep(0.35, 0.85, v_wnormal.y);
	float moss = up * smoothstep(0.35, 0.6, art_noise(v_lpos * 4.3 + vec3(2.0)) * 0.8 + n2 * 0.2) * weather;
	c = mix(c, moss_color, moss * 0.7);
	// Tops catch the light: keep them in the rock family (no bleached caps).
	c *= 1.0 - up * 0.25;
	// Fine cracks: thin dark noise contours.
	float kc = art_noise(v_lpos * 5.7 + vec3(9.1));
	float crack = 1.0 - smoothstep(0.0, 0.025 + fwidth(kc * 3.0), abs(fract(kc * 3.0) - 0.5));
	// Only some of the contours are cracks (mask), so they read as fractures, not a contour map.
	float cmask = smoothstep(0.55, 0.7, art_noise(v_lpos * 2.2 + vec3(4.4)));
	c *= 1.0 - crack * cmask * 0.5 * weather;
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	// Eye hollows (make_golem.gd SOCKET tone): near-black stone, a very faint pale glow deep inside.
	float socket = 1.0 - step(0.15, dot(COLOR.rgb, vec3(0.333)));
	ALBEDO *= 1.0 - socket * 0.88;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
	float k = art_noise(v_lpos * line_scale + vec3(3.1)) * 0.65 + art_noise(v_lpos * line_scale * 2.3) * 0.35;
	// fwidth keeps the contour lines anti-aliased at any zoom.
	float d = abs(fract(k * 4.0) - 0.5);
	float line = 1.0 - smoothstep(0.0, line_width + fwidth(k * 4.0), d);
	float pulse = 0.7 + 0.3 * sin(TIME * 2.2 + k * 6.0);
	// Hit flash: short warm-red pulse (readable, keeps the stone and energy lines visible; was a white blow-out).
	EMISSION = energy_color * line * pulse * energy_strength + vec3(0.9, 0.22, 0.12) * flash * 0.45;
	ALBEDO = mix(ALBEDO, vec3(0.8, 0.3, 0.25), flash * 0.2);
	EMISSION += rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_glow * (1.0 - socket);
	EMISSION += vec3(0.62, 0.7, 0.78) * socket * eye_glow;
}
