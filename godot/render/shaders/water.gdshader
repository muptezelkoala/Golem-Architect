shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
// Aşama 30 river / pond surface (world_view.gd _build_water). UV.x = across the river (-1 bank .. 0 middle .. 1
// bank; ponds: 0 centre .. 1 shore), UV.y = distance along the river (m), UV2.x = flow (1 river, 0 pond),
// UV2.y = half width (m). Colour darkens with depth (deep middle, shallow murky edges); two wave layers scroll
// downstream (one slower, crossed) and break the sun / moon highlight into soft scattered glints (rough, damped
// specular: no bank-to-bank white streak); a faint sky tint at grazing angles; the shore edge fades out (wet
// ground shows through, no hard dark line) with a little broken foam that flows; same palette as waterfall.gdshader.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.055, 0.075, 0.085);
uniform vec3 shallow : source_color = vec3(0.17, 0.17, 0.14);
uniform vec3 sky_tint : source_color = vec3(0.32, 0.36, 0.40);
uniform vec3 foam : source_color = vec3(0.5, 0.52, 0.5);
uniform float alpha = 0.9;
uniform float speed = 0.7;
uniform float wave = 0.55;      // normal strength
uniform float gloss = 0.42;     // roughness of the surface (higher = softer highlight)
uniform float spec = 0.22;      // specular amount (damped so no blowout, day or night)

varying vec2 v_flow;
varying float v_across;
varying float v_moving;

void vertex() {
	v_across = UV.x;
	v_moving = UV2.x;
	// flow coordinates in metres: x across, y along
	v_flow = vec2(UV.x * UV2.y, UV.y);
}

vec2 wave_n(vec2 p, float scale) {
	// gradient of the baked noise (finite differences) -> tangent-space slope
	// B channel: smooth value noise (8 + 28 cells per tile; R / G are Worley cells, not usable for water)
	float e = 0.006;
	float h = texture(noise_tex, p * scale).b;
	float hx = texture(noise_tex, p * scale + vec2(e, 0.0)).b;
	float hy = texture(noise_tex, p * scale + vec2(0.0, e)).b;
	return clamp(vec2(hx - h, hy - h) / e * 0.04, vec2(-1.0), vec2(1.0));
}

void fragment() {
	vec3 wpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * speed;
	vec2 p;
	vec2 p2;
	if (v_moving > 0.5) {
		p = v_flow * vec2(0.035, 0.022) - vec2(0.0, t * 0.035);
		p2 = v_flow.yx * vec2(0.03, 0.05) + vec2(t * 0.024, t * 0.006) + 0.37;
	} else {
		p = wpos.xz * 0.03 + vec2(t * 0.004, t * 0.003);
		p2 = wpos.zx * 0.045 - vec2(t * 0.003, -t * 0.005) + 0.37;
	}
	vec2 g = wave_n(p, 1.0) * 0.6 + wave_n(p2, 1.0) * 0.4;
	vec3 n_world = normalize(vec3(-g.x * wave, 1.0, -g.y * wave));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	// depth: deep in the middle, shallow at the banks
	float edge = clamp(abs(v_across), 0.0, 1.0);
	float depth = 1.0 - smoothstep(0.25, 1.0, edge);
	vec3 col = mix(shallow, deep, pow(depth, 0.7));
	// sky tint at grazing angles (fresnel), dim; broken by the waves
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, sky_tint, fr * 0.35);
	// shore foam: thin, broken, flowing
	float nz = texture(noise_tex, p * 3.0).b;
	float f = smoothstep(0.78, 0.95, edge) * smoothstep(0.5, 0.75, nz) * (0.4 + 0.6 * v_moving);
	col = mix(col, foam, f * 0.5);
	ALBEDO = col;
	ROUGHNESS = gloss + f * 0.4;
	SPECULAR = spec * (1.0 - f);
	METALLIC = 0.0;
	// soft shore: the last part fades out over the wet ground
	ALPHA = alpha * (1.0 - smoothstep(0.82, 1.0, edge)) * mix(0.75, 1.0, depth) + f * 0.25;
}
