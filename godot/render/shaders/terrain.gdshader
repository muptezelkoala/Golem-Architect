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
// Aşama 27 relief: rock on steep faces and on the cliff masses (UV.y = cliff factor), triplanar rock texture.
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_tint : source_color = vec3(0.42, 0.4, 0.37);
uniform vec3 moss_tint : source_color = vec3(0.24, 0.26, 0.18);
// Aşama 27 paths: broken flagstones in patches (irregular Worley cells, dark earth joints, some missing).
uniform vec3 stone_tint : source_color = vec3(0.5, 0.48, 0.44);
uniform float paving = 0.65;
uniform float stone_size = 0.9;
// Drifting cloud shadows (Aşama 23.8, DayNight): world-space value noise moved by cloud_offset.
global uniform vec2 cloud_offset;
global uniform float cloud_shadow;

varying vec3 v_wpos;
varying vec4 v_mask;
varying float v_road;
varying float v_cliff;
varying vec3 v_wn;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_mask = COLOR;
	v_road = UV.x;
	v_cliff = UV.y;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

float cl_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float cl_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cl_hash(i), cl_hash(i + vec2(1.0, 0.0)), f.x), mix(cl_hash(i + vec2(0.0, 1.0)), cl_hash(i + vec2(1.0)), f.x), f.y);
}

vec3 tex2(sampler2D t, vec2 a, vec2 b) {
	return mix(texture(t, a).rgb, texture(t, b).rgb, 0.35);
}

// Worley F1 / F2 + cell id (flagstones).
vec3 worley(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(cl_hash(i + g), cl_hash(i + g + 17.3)) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < f1) { f2 = f1; f1 = d; id = cl_hash(i + g + 3.7); }
			else if (d < f2) { f2 = d; }
		}
	}
	return vec3(f1, f2, id);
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
	// Road (Aşama 23.8): natural worn track. Two samples of the packed-earth layer (second one rotated 37° and
	// rescaled) blended by a macro field (no visible tiling); wheel ruts and a grassy middle strip follow the road
	// from v_road (distance to the centreline in half-widths); the edge is broken by the veg texture (moss / grass
	// creeping in), never a hard line. Same brightness family as the ground.
	float m = texture(earth_tex, v_wpos.xz * 0.011).r;
	float dry = 1.0;
	float pm = clamp(v_mask.r + (m - 0.45) * path_breakup, 0.0, 1.0);
	if (pm > 0.05) {
		vec2 puv = v_wpos.xz * path_scale;
		vec2 puv2 = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799)) * puv * 0.73 + vec2(0.31, 0.57);
		float mk = smoothstep(0.35, 0.65, texture(grass_tex, v_wpos.xz * 0.019).g * 1.6);
		vec4 g1 = texture(gravel_tex, puv);
		vec4 g2 = texture(gravel_tex, puv2);
		vec4 gv = mix(g1, g2, mk);
		float brk = texture(earth_tex, v_wpos.xz * 0.09).r - 0.45;
		float rd = v_road + brk * 0.12;
		float rut = smoothstep(0.26, 0.38, rd) * (1.0 - smoothstep(0.5, 0.64, rd));
		float mid = (1.0 - smoothstep(0.08, 0.2, rd)) * smoothstep(0.42, 0.6, m + brk * 0.8);
		vec3 gravel = gv.rgb * gravel_tint * (1.0 - rut * 0.16);
		vec3 tuft = texture(grass_tex, uv * 1.1).rgb * grass_tint;
		gravel = mix(gravel, mix(c, tuft, 0.6), mid * 0.75);
		// Soft edge: grass / moss tufts decide the border pixel by pixel (height-blend), not a line.
		float edge_n = dot(tuft, vec3(0.333)) * 2.2 - 0.35;
		float wp = smoothstep(path_edge.x, path_edge.y, pm + (edge_n - 0.5) * 0.35 * (1.0 - pm));
		// Flagstones (Aşama 27): irregular stones set into the packed earth in patches; joints are dark earth, a few
		// stones missing (cell id), worn toward the edges of the patch; no regular pattern (Worley, two macro fields).
		if (paving > 0.0 && detail >= 1) {
			vec3 wc = worley(v_wpos.xz / stone_size + vec2(brk * 0.6));
			float patch = smoothstep(0.42, 0.62, m + texture(grass_tex, v_wpos.xz * 0.031).b * 0.35 - 0.1) * paving;
			float present = step(0.18, wc.z) * patch * (1.0 - smoothstep(0.55, 0.9, rd));
			float stone = smoothstep(0.04, 0.12, wc.y - wc.x) * present;
			vec3 st = stone_tint * (0.78 + 0.4 * wc.z) * (0.85 + 0.3 * gv.r);
			gravel = mix(gravel * mix(1.0, 0.7, present), st, stone);
			dry = mix(dry, 0.75, stone);
		}
		c = mix(c, gravel, wp);
		dry = mix(dry, gv.a * (1.0 - rut * 0.45), wp);
		if (nm) { n = mix(n, mix(texture(gravel_nrm, puv).rgb, texture(gravel_nrm, puv2).rgb, mk), wp * (1.0 - mid * 0.6)); }
	}
	c *= 1.0 + (m - 0.45) * macro;
	// Rock: steep faces (slope) and the cliff mass (top stays rock with moss / dry grass patches), triplanar so the
	// faces are not stretched.
	float slope = 1.0 - clamp(v_wn.y, 0.0, 1.0);
	// Rock only where the ground is steep (faces); the flat tops stay earth with moss / rock patches.
	float rk = smoothstep(0.2, 0.42, slope) + smoothstep(0.55, 0.95, v_cliff) * smoothstep(0.55, 0.75, cl_noise(v_wpos.xz * 0.21)) * 0.6;
	rk = clamp(rk, 0.0, 1.0);
	c = mix(c, c * moss_tint * 2.2, smoothstep(0.4, 0.9, v_cliff) * (1.0 - rk) * 0.55);
	if (rk > 0.01) {
		vec3 bw = pow(abs(v_wn), vec3(4.0));
		bw /= (bw.x + bw.y + bw.z);
		// Procedural rock (no cell pattern): triplanar value noise in two octaves, sharpened into ledges.
		float rn = (cl_noise(v_wpos.zy * 0.9) * bw.x + cl_noise(v_wpos.xz * 0.9) * bw.y + cl_noise(v_wpos.xy * 0.9) * bw.z) * 0.6
			+ (cl_noise(v_wpos.zy * 3.1) * bw.x + cl_noise(v_wpos.xz * 3.1) * bw.y + cl_noise(v_wpos.xy * 3.1) * bw.z) * 0.4;
		// Faces take the full sun while the flat ground (brightness ~2) gets it at a grazing angle: much darker albedo.
		vec3 r = rock_tint * (0.11 + 0.17 * smoothstep(0.25, 0.8, rn));
		// Strata: faint horizontal bands on the faces.
		r *= 0.86 + 0.14 * sin(v_wpos.y * 5.3 + cl_noise(v_wpos.xz * 0.4) * 3.0);
		float top = (1.0 - slope) * smoothstep(0.45, 0.9, v_cliff) * smoothstep(0.4, 0.7, cl_noise(v_wpos.xz * 0.35));
		r = mix(r, moss_tint * (0.8 + 0.4 * m), top * 0.75);
		c = mix(c, r, rk);
		if (nm) { n = mix(n, vec3(0.5, 0.5, 1.0), rk * 0.6); }
	}
	if (cloud_shadow > 0.0) {
		vec2 cp = v_wpos.xz * 0.025 + cloud_offset * 40.0;
		float cn = cl_noise(cp) * 0.65 + cl_noise(cp * 2.1 + 5.3) * 0.35;
		c *= 1.0 - cloud_shadow * smoothstep(0.45, 0.72, cn);
	}
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, saturation) * brightness;
	if (nm) {
		NORMAL_MAP = n;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	// Damp ground (river banks, puddles, ruts) is smoother: moon / low-sun glints on wet earth and stone.
	float wet = clamp(v_mask.g * 0.8 + (1.0 - dry), 0.0, 1.0);
	if (we0 > 0.002) { wet = max(wet, (1.0 - texture(earth_tex, uv * 0.8).a) * smoothstep(0.3, 0.8, we0)); }
	ROUGHNESS = mix(0.95, 0.42, wet);
	SPECULAR = mix(0.15, 0.5, wet);
}
