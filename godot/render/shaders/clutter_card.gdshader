shader_type spatial;
render_mode cull_disabled;
// Ground cover cards (Aşama 32, render/ground_clutter.gd): CC0 photo grass / wild plants as crossed cards at fixed
// angles (no camera-facing billboards) and photo twigs as flat cards; atlas tools/terrain/cover_cards.py.
// Alpha scissor with sharpened alpha (coverage kept in the mips), dither fade with the distance to the golem
// (focus_pos; per-piece anchor in UV2), no shadows (mesh), baked AO at the base (COLOR.rgb), cheap wind on the
// tops only (COLOR.a = bend weight, root fixed), one colour grade for every card.

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float brightness = 1.0;
uniform float fade_near = 16.0;
uniform float fade_far = 26.0;
uniform float grade_sat = 0.55;                       // common colour grade: saturation
uniform vec3 grade_tint : source_color = vec3(0.74, 0.73, 0.66); // and a dry, muted, darker tint (dark fantasy ground)
uniform float wind = 0.05;                            // bend at the top (m)

global uniform vec3 focus_pos;
varying float v_var;
varying float v_keep;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_keep = 1.0 - smoothstep(fade_near, fade_far, length(UV2 - focus_pos.xz));
	float hsh = fract(sin(dot(UV2, vec2(12.9898, 78.233))) * 43758.5453);
	v_var = fract(hsh * 7.13);
	float ph = TIME * 1.7 + UV2.x * 0.37 + UV2.y * 0.23;
	vec2 sway = vec2(sin(ph), sin(ph * 0.73 + 1.3)) * wind * COLOR.a;
	VERTEX.xz += (inverse(mat3(MODEL_MATRIX)) * vec3(sway.x, 0.0, sway.y)).xz;
	// POSITION is written for every vertex (Godot uses it as soon as the shader writes it)
	POSITION = v_keep > 0.0 ? PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)) : vec4(2.0, 2.0, 2.0, 1.0);
}

float bayer4(vec2 p) {
	ivec2 q = ivec2(p) & ivec2(3);
	int i = q.x + q.y * 4;
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	vec4 t = texture(atlas, UV);
	// sharpened alpha: the edge stays where alpha = 0.5 at every mip (thin blades do not dissolve with distance)
	float a = (t.a - 0.4) / max(fwidth(t.a), 0.0001) + 0.5;
	vec3 c = t.rgb * COLOR.rgb * brightness * mix(0.7, 1.05, v_var);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, grade_sat * mix(0.85, 1.1, fract(v_var * 3.7))) * grade_tint;
	// distance dither through the alpha test (no early discard: derivatives stay defined)
	ALPHA = bayer4(FRAGCOORD.xy) > v_keep ? 0.0 : clamp(a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// both faces shade with the ground normal (cards read as part of the ground, no dark backs)
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
