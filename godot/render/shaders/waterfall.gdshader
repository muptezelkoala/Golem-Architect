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
	// Aşama 29: a flowing curtain, not a grey smear. Flow accelerates down the fall (gravity: v = sqrt(y)), fine
	// vertical streaks (crests white, troughs thin and see-through), glassy dark band at the lip with a highlight,
	// churning foam at the foot and mist rising off it.
	float y = UV.y;
	float t = TIME * speed;
	float fy = sqrt(max(y, 0.0)) * 3.0 - t * 1.6;
	float x = UV.x + (n1(vec2(UV.x * 6.0, y * 1.5)) - 0.5) * 0.03;
	float s1 = n1(vec2(x * 70.0, fy * 1.2));
	float s2 = n1(vec2(x * 150.0 + 7.0, fy * 2.6 - t * 0.7));
	float s3 = n1(vec2(x * 28.0 + 3.0, fy * 0.6));
	float streak = smoothstep(0.42, 0.9, s1 * 0.5 + s2 * 0.3 + s3 * 0.35);
	float lip = 1.0 - smoothstep(0.0, 0.1, y);
	float glint = lip * smoothstep(0.75, 0.95, n1(vec2(x * 40.0 - t * 0.5, 2.0))) * 0.8;
	float foot = smoothstep(0.7, 0.98, y);
	// foam: bubbly cells boiling at the foot
	float fb = n1(vec2(x * 22.0 + t * 0.4, y * 16.0 - t * 2.4)) * 0.6 + n1(vec2(x * 55.0 - t * 0.3, y * 40.0 - t * 3.3)) * 0.4;
	float foam = foot * smoothstep(0.35, 0.75, fb + foot * 0.35);
	// mist: soft billows at the very bottom, rising
	float mist = smoothstep(0.82, 1.0, y) * (0.5 + 0.5 * n1(vec2(x * 5.0 + t * 0.15, y * 3.0 + t * 0.6)));
	float w = clamp(streak * (0.35 + 0.65 * smoothstep(0.05, 0.4, y)) + glint + foam * 0.9 + mist * 0.5, 0.0, 1.0);
	ALBEDO = mix(deep * (1.0 - lip * 0.3), white, w);
	ROUGHNESS = mix(0.08, 0.5, foam + mist);
	SPECULAR = 0.6;
	float side = smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALPHA = side * clamp(0.32 + 0.55 * streak + lip * 0.45 + foam * 0.6 + mist * 0.35, 0.0, 0.95);
}
