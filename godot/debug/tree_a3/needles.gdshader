shader_type spatial;
render_mode cull_disabled;
// A3 needle cluster cards (isolated pilot). Atlas drawn by tools/art/blender/pine.py from generated twigs and needle
// pairs. Alpha scissor with a sharpened edge (the 0.5 contour stays put across mips) and a per-mip coverage boost.
// Bent vertex normals point away from the crown axis, so both faces share one smooth crown normal (no flat card
// shading). COLOR: rgb = crown interior shade * cluster tint, a = wind weight (0 at the trunk, low at the card
// base, 1 at outer tips): the root and the trunk never move. Foreground dither as model_occluder.
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float mip_alpha = 0.35;
uniform float wind = 0.03;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float translucency = 0.3;
uniform float normal_depth = 0.55;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
varying vec3 v_wpos;
varying vec3 v_wnormal;

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	float ph = TIME * 1.4 + dot(org.xz, vec2(0.31, 0.17)) + dot(VERTEX, vec3(0.9, 0.4, 0.7));
	float gust = 0.6 + 0.4 * sin(TIME * 0.45 - dot(org.xz, normalize(wind_dir)) * 0.15);
	vec2 w = normalize(wind_dir);
	vec2 sway = w * (0.7 * gust + 0.3 * sin(ph)) + vec2(-w.y, w.x) * 0.35 * sin(ph * 1.7);
	vec3 off = vec3(sway.x, 0.25 * sin(ph * 1.3), sway.y) * wind * COLOR.a;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (art_occluded(v_wpos, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
	vec4 t = texture(atlas, UV);
	float ta = t.a;
	if (mip_alpha > 0.0) {
		vec2 ts = vec2(textureSize(atlas, 0));
		vec2 dx = dFdx(UV * ts);
		vec2 dy = dFdy(UV * ts);
		float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
		ta = min(1.0, ta * (1.0 + lod * mip_alpha));
	}
	ALPHA = clamp((ta - 0.5) / max(fwidth(ta), 0.0001) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = t.rgb * COLOR.rgb * tint * brightness;
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	// One crown normal on both faces (Godot flips NORMAL on back faces of double-sided materials).
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL_MAP = texture(atlas_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = 0.66;
	SPECULAR = 0.22;
	BACKLIGHT = ALBEDO * translucency;
}
