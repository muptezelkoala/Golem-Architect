shader_type spatial;
// Aşama 32.3a photogrammetry ground stones (render/cover_scatter.gd): photo albedo from the stone atlas
// (tools/terrain/cover_cards.py --list), baked AO towards the buried base (COLOR.rgb), the same distance dither and
// colour grade as the cover cards, no shadows (mesh). Debug trial only until 32.3b.

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float fade_near = 16.0;
uniform float fade_far = 26.0;
uniform float grade_sat = 0.55;
uniform vec3 grade_tint : source_color = vec3(0.74, 0.73, 0.66);
uniform float brightness = 1.0;

global uniform vec3 focus_pos;
varying float v_keep;

float bayer4(vec2 p) {
	ivec2 q = ivec2(p) & ivec2(3);
	int i = q.x + q.y * 4;
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void vertex() {
	v_keep = 1.0 - smoothstep(fade_near, fade_far, length(UV2 - focus_pos.xz));
}

void fragment() {
	vec3 c = texture(atlas, UV).rgb * COLOR.rgb * brightness;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, grade_sat) * grade_tint;
	ALPHA = bayer4(FRAGCOORD.xy) > v_keep ? 0.0 : 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
