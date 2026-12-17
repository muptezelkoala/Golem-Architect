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
// Aşama 32.3a (render/cover_scatter.gd; defaults keep the production look until 32.3b):
uniform bool wind_v2 = false;          // COLOR.a = per-tuft bend weight (< 0.5 grass / plant, >= 0.5 fern: a - 0.5)
uniform vec2 wind_dir = vec2(0.8, 0.6); // gust fronts travel across the world along this direction
uniform float normal_bend = 0.0;       // 0 = ground normal (production); > 0 bends towards the card's facing
uniform float backlight = 0.0;         // thin-leaf translucency (Medium / High; 0 = off)
// Aşama 32.3b-1 (trial; 0 = production): alpha boost per mip level so thin blades keep their coverage at distance
// (box-filtered mips average a 2 px blade into a faint smear that the 0.4 test drops)
uniform float mip_alpha = 0.0;
// 32.3b-1 (trial; false = production per-pixel dither): each tuft fades as a whole at its own random distance inside
// [fade_near, fade_far]: its blades erode through the alpha test (no dotted dither band, no ring), then the tuft is
// culled in the vertex stage (no pixel cost)
uniform bool tuft_fade = false;

global uniform vec3 focus_pos;
#include "res://render/shaders/plant_weather.gdshaderinc"
varying flat vec2 weather;
varying float v_var;
varying float v_keep;
varying float v_tf;

void vertex() {
	weather = plant_weather(UV2);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_keep = 1.0 - smoothstep(fade_near, fade_far, length(UV2 - focus_pos.xz));
	float hsh = fract(sin(dot(UV2, vec2(12.9898, 78.233))) * 43758.5453);
	v_var = fract(hsh * 7.13);
	v_tf = 1.0;
	if (tuft_fade) {
		float thr = fract(hsh * 3.71) * 0.85;
		v_tf = smoothstep(thr, thr + 0.15, v_keep);
		v_keep = v_tf > 0.0 ? 1.0 : 0.0;
	}
	float ph = TIME * 1.7 + UV2.x * 0.37 + UV2.y * 0.23;
	vec2 sway = vec2(sin(ph), sin(ph * 0.73 + 1.3)) * wind * COLOR.a;
	if (wind_v2) {
		// world-coherent gusts (slow fronts along wind_dir) + a small per-tuft flutter; fern fronds sway slower
		bool fern = COLOR.a >= 0.5;
		float bw = fern ? COLOR.a - 0.5 : COLOR.a;
		float front = dot(UV2, normalize(wind_dir)) * 0.18;
		float gust = 0.55 + 0.45 * sin(TIME * 0.55 - front) * sin(TIME * 0.21 - front * 0.6 + 1.7);
		float fr = fern ? 0.9 : 2.3;
		float fl = sin(TIME * fr + hsh * 6.2832) * (fern ? 0.35 : 0.25);
		sway = (normalize(wind_dir) * (gust + fl) + vec2(-wind_dir.y, wind_dir.x) * fl * 0.5) * wind * 2.0 * bw;
	}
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
	float ta = t.a;
	if (mip_alpha > 0.0) {
		vec2 ts = vec2(textureSize(atlas, 0));
		vec2 dx = dFdx(UV * ts);
		vec2 dy = dFdy(UV * ts);
		ta = min(1.0, ta * (1.0 + max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy)))) * mip_alpha));
	}
	// sharpened alpha: the edge stays where alpha = 0.5 at every mip (thin blades do not dissolve with distance)
	float a = (ta - mix(0.97, 0.4, v_tf)) / max(fwidth(ta), 0.0001) + 0.5;
	vec3 c = t.rgb * COLOR.rgb * brightness * mix(0.7, 1.05, v_var);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = weathered_leaf(mix(vec3(l), c, grade_sat * mix(0.85, 1.1, fract(v_var * 3.7))), weather) * grade_tint;
	// distance dither through the alpha test (no early discard: derivatives stay defined)
	ALPHA = bayer4(FRAGCOORD.xy) > v_keep ? 0.0 : clamp(a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// both faces shade with the ground normal (cards read as part of the ground, no dark backs)
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	if (normal_bend > 0.0) {
		// soft card normal: mostly up, a little towards the viewer-facing side (cards keep some shape, no flat sheet)
		vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		fn = dot(fn, VIEW) < 0.0 ? -fn : fn;
		NORMAL = normalize(mix(NORMAL, fn, normal_bend));
	}
	if (backlight > 0.0) {
		BACKLIGHT = ALBEDO * backlight;
	}
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
