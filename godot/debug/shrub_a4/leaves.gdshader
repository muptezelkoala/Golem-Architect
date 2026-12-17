shader_type spatial;
render_mode cull_disabled;
// A4 shrub leaf cards (isolated pilot; copy of debug/tree_a3/rev/needles.gdshader, A3R kept unchanged). Atlas drawn by
// tools/art/blender/shrub.py from generated twigs and leaves; cards cropped to each drawing (trapezoids). The mip
// coverage default was refitted for this atlas: mip_start 4, mip_alpha 0.25, cap 1.6 keeps the >0.5 coverage at
// 91-103 % of mip 0 down to mip 6 (A3R default 0.1 from mip 5: 65 % at mip 5, 42 % at mip 6; ~/golem-shrub-a4/atlas_mips.json).
// Rest as A3R: alpha scissor with a sharpened edge and the per-mip coverage boost
// alpha * min(1 + max(lod - mip_start, 0) * mip_alpha, mip_cap).
// Toggles for the cost study: use_normal, use_occlusion, use_wind, use_grade, and two tried optimisations:
// vertex_grime (on) evaluates the grade's two grime noises per vertex instead of per fragment (leaves_grade is
// art_grade with the noise passed in; keep the two in step): about -12 % needle GPU time on the PC study, repeated
// in three runs. early_discard (off) drops fragments under the scissor before the grade: no measurable gain.
// Bent vertex normals point away from the crown axis, so both faces share one smooth crown normal (no flat card
// shading). COLOR: rgb = crown interior shade * cluster tint, a = wind weight (0 at the trunk, low at the card
// base, 1 at outer tips): the root and the trunk never move. Foreground dither as model_occluder.
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float mip_alpha = 0.25;
uniform float mip_start = 4.0;
uniform float mip_cap = 1.6;
uniform bool use_normal = true;
uniform bool use_occlusion = true;
uniform bool use_wind = true;
uniform bool use_grade = true;
uniform bool early_discard = false;
uniform bool vertex_grime = true;
uniform float wind = 0.035;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float translucency = 0.35;
uniform float normal_depth = 0.55;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
varying vec3 v_wpos;
varying vec3 v_wnormal;
varying float v_grime;


vec3 leaves_grade(vec3 c, float n, vec3 wnormal) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float mx = max(c.r, max(c.g, c.b));
	float chroma = (mx - min(c.r, min(c.g, c.b))) / max(mx, 1e-4);
	float accent = smoothstep(0.55, 0.8, chroma) * (1.0 - smoothstep(0.2, 0.38, c.g / max(c.r, 1e-4))) * step(c.b, c.r);
	c = mix(vec3(l), c, mix(art_saturation, 0.9, accent)) * mix(art_tint, vec3(1.0), accent);
	c *= mix(1.0, 0.55 + 0.45 * n, art_grime);
	float up = smoothstep(0.35, 0.95, wnormal.y);
	c = mix(c, art_dust, clamp(up * art_dust_amount * (0.6 + 0.8 * n), 0.0, 1.0) * (1.0 - accent));
	c *= art_brightness;
	float lc = dot(c, vec3(0.2126, 0.7152, 0.0722));
	if (lc > 0.171) {
		float l2 = 0.171 + 0.064 * (1.0 - exp(-(lc - 0.171) / 0.064));
		c *= l2 / lc;
	}
	return c;
}

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	float ph = TIME * 1.4 + dot(org.xz, vec2(0.31, 0.17)) + dot(VERTEX, vec3(0.9, 0.4, 0.7));
	float gust = 0.6 + 0.4 * sin(TIME * 0.45 - dot(org.xz, normalize(wind_dir)) * 0.15);
	vec2 w = normalize(wind_dir);
	vec2 sway = w * (0.7 * gust + 0.3 * sin(ph)) + vec2(-w.y, w.x) * 0.35 * sin(ph * 1.7);
	vec3 off = vec3(sway.x, 0.25 * sin(ph * 1.3), sway.y) * wind * COLOR.a;
	if (use_wind) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	}
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_grime = vertex_grime ? art_noise(v_wpos * 1.7) * 0.6 + art_noise(v_wpos * 5.3) * 0.4 : 0.0;
}

void fragment() {
	if (use_occlusion && art_occluded(v_wpos, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
	vec4 t = texture(atlas, UV);
	float ta = t.a;
	if (mip_alpha > 0.0) {
		vec2 ts = vec2(textureSize(atlas, 0));
		vec2 dx = dFdx(UV * ts);
		vec2 dy = dFdy(UV * ts);
		float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
		ta = min(1.0, ta * min(1.0 + max(lod - mip_start, 0.0) * mip_alpha, mip_cap));
	}
	float a = clamp((ta - 0.5) / max(fwidth(ta), 0.0001) + 0.5, 0.0, 1.0);
	if (early_discard && a < 0.5) {
		discard;
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = t.rgb * COLOR.rgb * tint * brightness;
	ALBEDO = !use_grade ? c : (vertex_grime ? leaves_grade(c, v_grime, v_wnormal) : art_grade(c, v_wpos, v_wnormal));
	// One crown normal on both faces (Godot flips NORMAL on back faces of double-sided materials).
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	if (use_normal) {
		NORMAL_MAP = texture(atlas_normal, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = 0.66;
	SPECULAR = 0.22;
	BACKLIGHT = ALBEDO * translucency;
}
