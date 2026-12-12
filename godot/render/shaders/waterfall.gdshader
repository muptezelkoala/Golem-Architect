shader_type spatial;
// Aşama 27 waterfall sheet: UV.x across, UV.y 0 at the lip .. 1 at the foot. Streaks scroll down and stretch with the
// fall, thicker white water at the lip and foam at the foot; edges fade (soft sides), unshaded-ish (moon / fire tint
// comes from the light), alpha blended, no depth write.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform vec3 deep : source_color = vec3(0.10, 0.13, 0.16);
uniform vec3 white : source_color = vec3(0.62, 0.66, 0.68);
uniform float speed = 1.4;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float y = UV.y;
	float t = TIME * speed;
	float s1 = n1(vec2(UV.x * 18.0, y * 2.2 - t * 2.0));
	float s2 = n1(vec2(UV.x * 41.0 + 3.0, y * 4.0 - t * 3.1));
	float streak = smoothstep(0.45, 0.85, s1 * 0.6 + s2 * 0.5);
	float lip = 1.0 - smoothstep(0.0, 0.18, y);
	float foot = smoothstep(0.72, 1.0, y);
	float w = clamp(streak * 0.8 + lip * 0.5 + foot * 0.7 * n1(vec2(UV.x * 12.0, t * 1.7)), 0.0, 1.0);
	ALBEDO = mix(deep, white, w);
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	float side = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	ALPHA = side * (0.62 + 0.38 * w);
}
