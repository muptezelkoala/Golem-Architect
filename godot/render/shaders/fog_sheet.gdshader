shader_type spatial;
// Aşama 31.1 ground mist: a transparent sheet hugging the terrain 0.4-0.9 m up (world_view chunk, coarse 2 m grid),
// vertex alpha = how foggy the place is (hollows, wet ground, water, damp meadows). It never cuts the ground (it
// follows it), so no hard edge; trunks, legs and props sink into it. Colour follows the hour (daynight.json mist),
// warm scattering near the active fire lights (fire_pos, scene_lights). Unshaded, one material for all chunks.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 mist_color : source_color = vec3(0.45, 0.47, 0.5);
uniform float density = 0.5;
uniform float time_s = 0.0;
uniform vec3 fire_color : source_color = vec3(1.0, 0.55, 0.28);
uniform vec4 fire_pos[8];      // xyz, w = strength (0 = off)
uniform float near_fade = 6.0; // metres around the camera focus kept clearer (the golem stays readable)
global uniform vec3 focus_pos;
varying vec3 v_wp;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 drift = vec2(time_s * 0.012, time_s * 0.007);
	float n1 = texture(noise_tex, v_wp.xz * 0.021 + drift).b;
	float n2 = texture(noise_tex, v_wp.xz * 0.063 - drift * 1.7).a;
	// Aşama 32 (31.1 leftover): wisps, not flat bands: domain-warped, higher contrast, real gaps between patches
	float n3 = texture(noise_tex, v_wp.xz * 0.11 + vec2(n1, n2) * 0.6 + drift * 2.3).b;
	float n = smoothstep(0.38, 0.8, n1 * 0.5 + n2 * 0.3 + n3 * 0.2);
	float a = COLOR.a * density * (0.1 + 1.15 * n);
	float fd = length(v_wp.xz - focus_pos.xz);
	// Aşama 32.1: the clearer zone around the golem fades over 2-14 m with a ragged radius (a 2.4-6 m fade read as
	// a hard circle around the camp / golem)
	a *= mix(0.6, 1.0, smoothstep(near_fade * 0.3, near_fade * 2.3, fd + (n2 - 0.5) * 5.0));
	vec3 warm = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec4 f = fire_pos[i];
		if (f.w <= 0.0) { continue; }
		vec3 d = v_wp - f.xyz;
		warm += vec3(f.w * exp(-dot(d, d) / 22.0));
	}
	// warm scattering: the mist takes the fire colour near flames (tint, not added light: no pink haze)
	float wk = clamp(warm.x * 0.6, 0.0, 0.7);
	ALBEDO = mix(mist_color, fire_color * max(0.35, dot(mist_color, vec3(0.33)) * 1.6), wk);
	ALPHA = clamp(a, 0.0, 0.85);
}
