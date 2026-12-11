shader_type spatial;
render_mode cull_disabled;
// Terrain (Aşama 23.5): 4 CC0 textures in world-space UVs. Vertex color = masks (r path, g wet, b and a large
// noise fields from the sim terrain sampler), the blend and tints come from the art theme.

uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sand_tint : source_color = vec3(1.0);
uniform vec3 earth_tint : source_color = vec3(1.0);
uniform vec3 gravel_tint : source_color = vec3(1.0);
uniform vec3 grass_tint : source_color = vec3(1.0);
uniform float uv_scale = 0.16;
uniform vec3 grass_band = vec3(0.5, 0.45, 0.75); // amount, lo, hi (on mask b)
uniform vec3 earth_band = vec3(0.6, 0.4, 0.7);   // amount, lo, hi (on mask a)
uniform float saturation = 0.8;
uniform float brightness = 1.0;
uniform float normal_depth = 1.0;
uniform int detail = 2;
uniform float path_scale = 0.14; // 1 / tile size in m (texture stones ~0.9 m)
uniform vec2 path_edge = vec2(0.3, 0.7);
uniform float path_breakup = 0.6;
uniform vec3 ember_color : source_color = vec3(1.0, 0.42, 0.12);
uniform float ember_strength = 0.0; // S2 embers: veg layer alpha mask, slow flicker
uniform float macro = 0.25; // large-scale brightness variation (anti tiling)

varying vec3 v_wpos;
varying vec4 v_mask;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_mask = COLOR;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec3 tex2(sampler2D t, vec2 a, vec2 b) {
	return mix(texture(t, a).rgb, texture(t, b).rgb, 0.35);
}

float w_sharp(float w, vec3 col) {
	float h = dot(col, vec3(0.333));
	return clamp((w - 0.5) * 2.2 + 0.5 + (h - 0.45) * 0.8 * (1.0 - abs(w - 0.5) * 2.0), 0.0, 1.0);
}

void fragment() {
	// Layers with ~zero weight are skipped (regions are large, so the branches are coherent). detail: 2 = second
	// anti-tiling sample + normal maps, 1 = normal maps, 0 = albedo only (Low quality).
	vec2 uv = v_wpos.xz * uv_scale;
	vec2 uv2 = v_wpos.xz * uv_scale * 0.31 + vec2(0.37, 0.71);
	float wg0 = smoothstep(grass_band.y, grass_band.z, v_mask.b) * grass_band.x;
	float we0 = clamp(smoothstep(earth_band.y, earth_band.z, v_mask.a) * earth_band.x + v_mask.g, 0.0, 1.0);
	bool two = detail >= 2;
	vec3 sand = (two ? tex2(sand_tex, uv, uv2) : texture(sand_tex, uv).rgb) * sand_tint;
	vec3 c = sand;
	vec3 n = vec3(0.5, 0.5, 1.0);
	bool nm = detail >= 1;
	if (nm) { n = texture(sand_nrm, uv).rgb; }
	if (wg0 > 0.002) {
		vec3 grass = (two ? tex2(grass_tex, uv * 1.1, uv2) : texture(grass_tex, uv * 1.1).rgb) * grass_tint;
		float wg = w_sharp(wg0, grass);
		c = mix(c, grass, wg);
		if (ember_strength > 0.0) {
			float e = texture(grass_tex, uv * 1.1).a * wg;
			float fl = 0.65 + 0.35 * sin(TIME * 1.7 + dot(v_wpos.xz, vec2(0.9, 1.3)));
			EMISSION = ember_color * e * ember_strength * fl;
		}
		if (nm) { n = mix(n, texture(grass_nrm, uv * 1.1).rgb, wg); }
	}
	if (we0 > 0.002) {
		vec3 earth = (two ? tex2(earth_tex, uv * 0.8, uv2) : texture(earth_tex, uv * 0.8).rgb) * earth_tint;
		float we = w_sharp(we0, earth);
		c = mix(c, earth, we);
		if (nm) { n = mix(n, texture(earth_nrm, uv * 0.8).rgb, we); }
	}
	// Path (road fix, Aşama 23.6): larger tile (path_scale), soft edge broken by a low-frequency macro value instead
	// of the hard w_sharp step (which made a 1-pixel-wide speckled border), macro brightness variation on the road.
	float m = texture(earth_tex, v_wpos.xz * 0.011).r;
	float pm = clamp(v_mask.r + (m - 0.45) * path_breakup, 0.0, 1.0);
	if (pm > 0.05) {
		vec2 puv = v_wpos.xz * path_scale;
		vec3 gravel = texture(gravel_tex, puv).rgb * gravel_tint;
		float wp = smoothstep(path_edge.x, path_edge.y, pm);
		c = mix(c, gravel, wp);
		if (nm) { n = mix(n, texture(gravel_nrm, puv).rgb, wp); }
	}
	c *= 1.0 + (m - 0.45) * macro;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, saturation) * brightness;
	if (nm) {
		NORMAL_MAP = n;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
