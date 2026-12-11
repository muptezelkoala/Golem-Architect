shader_type canvas_item;
render_mode blend_add, unshaded;
// Lens flare card (Aşama 23.8): low sun ahead of the camera (it is never on screen in the isometric view): a soft
// warm halo at the sun's screen point beyond the top edge and two faint ghosts toward the centre. Additive, one
// full-screen rect drawn only while strength > 0 (DayNight hides it otherwise).

uniform vec2 sun_uv = vec2(0.5, -0.1);
uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.75, 0.5);
uniform float aspect = 1.6;

float blob(vec2 uv, vec2 c, float r) {
	vec2 d = (uv - c) * vec2(aspect, 1.0);
	return exp(-dot(d, d) / (r * r));
}

void fragment() {
	vec2 uv = UV;
	float h = blob(uv, sun_uv, 0.45) * 0.35;
	vec2 axis = vec2(0.5) - sun_uv;
	float g1 = blob(uv, sun_uv + axis * 1.25, 0.06) * 0.08;
	float g2 = blob(uv, sun_uv + axis * 1.6, 0.11) * 0.05;
	float ring = smoothstep(0.02, 0.0, abs(length((uv - (sun_uv + axis * 1.4)) * vec2(aspect, 1.0)) - 0.16)) * 0.015;
	vec3 col = tint * h + vec3(0.6, 0.8, 1.0) * g1 + tint * (g2 + ring);
	COLOR = vec4(col * strength, 1.0);
}
