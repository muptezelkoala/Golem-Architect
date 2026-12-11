shader_type spatial;
render_mode cull_disabled;
// Terrain (Aşama 23.5): 4 CC0 textures in world-space UVs. Vertex color = masks (r path, g wet, b and a large
// noise fields from the sim terrain sampler), the blend and tints come from the art theme.

uniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D earth_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D earth_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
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
	vec2 uv = v_wpos.xz * uv_scale;
	vec2 uv2 = v_wpos.xz * uv_scale * 0.31 + vec2(0.37, 0.71);
	vec3 sand = tex2(sand_tex, uv, uv2) * sand_tint;
	vec3 earth = tex2(earth_tex, uv * 0.8, uv2) * earth_tint;
	vec3 gravel = texture(gravel_tex, uv * 1.4).rgb * gravel_tint;
	vec3 grass = tex2(grass_tex, uv * 1.1, uv2) * grass_tint;
	float wg = w_sharp(smoothstep(grass_band.y, grass_band.z, v_mask.b) * grass_band.x, grass);
	float we = w_sharp(clamp(smoothstep(earth_band.y, earth_band.z, v_mask.a) * earth_band.x + v_mask.g, 0.0, 1.0), earth);
	float wp = w_sharp(v_mask.r, gravel);
	vec3 c = mix(mix(mix(sand, grass, wg), earth, we), gravel, wp);
	vec3 n = mix(mix(mix(texture(sand_nrm, uv).rgb, texture(grass_nrm, uv * 1.1).rgb, wg), texture(earth_nrm, uv * 0.8).rgb, we), texture(gravel_nrm, uv * 1.4).rgb, wp);
	float m = texture(earth_tex, v_wpos.xz * 0.011).r;
	c *= 1.0 + (m - 0.45) * macro;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, saturation) * brightness;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
