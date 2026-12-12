shader_type spatial;
render_mode cull_disabled;
// Aşama 29 ground (docs/VISUAL_STANDARD.md): 8 structured layers in two Texture2DArrays (tools/art/blender/ground.py:
// 0 packed earth, 1 mud, 2 green grass, 3 rotten leaves, 4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass,
// 8 sparse grass (Aşama 30, CUSTOM1.r);
// albedo + roughness / normal xy + AO + height), per-vertex weights baked by world_view.gd (COLOR = layers 0-3,
// CUSTOM0 = 4-7: slope, wetness, road, village, camps, cliffs, noise patches). Per pixel: the two strongest layers
// (noise-broken edges), each sampled with two offset grids of randomly rotated / shifted tiles (stochastic tiling,
// no visible repeat), height-blended; large-scale wet-dark / dry-light colour field; steep faces (cliffs, ridges,
// banks) use world-aligned triplanar rock (no stretching), strata follow world Y. detail: 0 = albedo only (Low /
// Medium), 1 = + normals / AO, 2 = same (High; kept for the quality table).

uniform sampler2DArray layer_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray layer_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 4.0;      // metres per layer tile
uniform float rock_tile_m = 3.0; // metres per rock tile
uniform float saturation = 0.8;
uniform float brightness = 1.0;
uniform float rock_brightness = 0.55; // faces take the full sun, flat ground a grazing one
uniform float normal_depth = 1.0;
uniform int detail = 1;
uniform float macro = 0.3;
uniform vec3 moss_tint : source_color = vec3(0.24, 0.26, 0.18);

global uniform vec2 cloud_offset;
global uniform float cloud_shadow;

varying vec3 v_wpos;
varying vec4 v_w0;
varying vec4 v_w1;
varying float v_w2;
varying float v_road;
varying float v_cliff;
varying vec3 v_wn;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_w0 = COLOR;
	v_w1 = CUSTOM0;
	v_w2 = CUSTOM1.r;
	v_road = UV.x;
	v_cliff = UV.y;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

mat2 rot4(float h) {
	float a = floor(h * 4.0) * 1.5707963;
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

// Stochastic tile sample of one layer: grid A (cells of 1 tile) and grid B (offset by half a cell), each cell with
// a random 90° rotation and offset; the grids cross-fade by the distance to the cell edges, weighted by height so
// stones keep their outline. Returns albedo+rough in a, normal+ao+height in n.
void layer_sample(float idx, vec2 uv, vec2 dx, vec2 dy, bool nm, out vec4 a, out vec4 n) {
	vec2 ca = floor(uv);
	vec2 cb = floor(uv + 0.5);
	float ha = hash12(ca + idx * 7.31);
	float hb = hash12(cb + 19.7 + idx * 3.17);
	mat2 ra = rot4(ha);
	mat2 rb = rot4(hb);
	vec2 ua = ra * uv + vec2(ha, fract(ha * 13.7));
	vec2 ub = rb * uv + vec2(hb, fract(hb * 11.3));
	vec2 fa = abs(fract(uv) - 0.5);
	float wa = 1.0 - smoothstep(0.32, 0.48, max(fa.x, fa.y)); // 1 inside an A cell, 0 at its edges (B centres)
	// Perf: inside an A cell (41 % of the area) only grid A is read.
	if (wa > 0.999) {
		a = textureGrad(layer_alb, vec3(ua, idx), ra * dx, ra * dy);
		if (nm) {
			vec4 na1 = textureGrad(layer_nrm, vec3(ua, idx), ra * dx, ra * dy);
			n = vec4((transpose(ra) * (na1.xy * 2.0 - 1.0)) * 0.5 + 0.5, na1.z, na1.a);
		} else {
			n = vec4(0.5, 0.5, 1.0, 0.5);
		}
		return;
	}
	vec4 aa = textureGrad(layer_alb, vec3(ua, idx), ra * dx, ra * dy);
	vec4 ab = textureGrad(layer_alb, vec3(ub, idx), rb * dx, rb * dy);
	if (nm) {
		vec4 na = textureGrad(layer_nrm, vec3(ua, idx), ra * dx, ra * dy);
		vec4 nb = textureGrad(layer_nrm, vec3(ub, idx), rb * dx, rb * dy);
		float t = clamp((wa - 0.5) * 2.0 + (na.a - nb.a) * 1.5 + 0.5, 0.0, 1.0);
		// rotate the normals back into the world tangent frame
		vec2 nxa = transpose(ra) * (na.xy * 2.0 - 1.0);
		vec2 nxb = transpose(rb) * (nb.xy * 2.0 - 1.0);
		n = vec4(mix(nxb, nxa, t) * 0.5 + 0.5, mix(nb.z, na.z, t), mix(nb.a, na.a, t));
		a = mix(ab, aa, t);
	} else {
		a = mix(ab, aa, wa);
		n = vec4(0.5, 0.5, 1.0, 0.5);
	}
}

void fragment() {
	vec2 uv = v_wpos.xz / tile_m;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	bool nm = detail >= 1;
	if (detail < 0) { // perf diagnosis (--art-diag terrainflat): one fetch
		ALBEDO = texture(layer_alb, vec3(uv, 0.0)).rgb;
		ROUGHNESS = 0.9;
	} else {
	// Layer weights with noise-broken edges (one noise fetch -> 2 fields, shared by pairs of layers).
	vec4 nz1 = texture(noise_tex, v_wpos.xz * 0.06);
	float e1 = nz1.b;
	float e2 = nz1.a;
	// Weights as two vec4s (no array / dynamic indexing: register-friendly on mobile GPUs).
	vec4 A = v_w0 * vec4(0.55 + 0.9 * e1, 0.55 + 0.9 * e2, 0.45 + 1.1 * (1.0 - e1), 0.45 + 1.1 * e2);
	vec4 B = v_w1 * vec4(0.55 + 0.9 * (1.0 - e2), 0.8 + 0.4 * e1, 0.55 + 0.9 * e1, 0.45 + 1.1 * (1.0 - e2));
	// Road middle strip: dry grass creeps in between the ruts.
	B.w += (1.0 - smoothstep(0.08, 0.22, v_road)) * smoothstep(0.3, 0.6, v_w1.g + v_w1.r) * 0.6 * e1;
	// Aşama 30: layer 8 (sparse grass) as a third weight.
	float C = v_w2 * (0.55 + 0.9 * (1.0 - e1));
	const vec4 IDX = vec4(0.0, 1.0, 2.0, 3.0);
	float mA = max(max(A.x, A.y), max(A.z, A.w));
	float mB = max(max(B.x, B.y), max(B.z, B.w));
	float b1 = max(max(mA, mB), C);
	vec4 eA = step(b1, A);
	vec4 eB = step(b1, B) * (1.0 - step(0.5, dot(eA, vec4(1.0))));
	eA *= 1.0 - step(1.5, dot(eA, vec4(1.0))) * vec4(0.0, 1.0, 1.0, 1.0); // ties: keep the first
	float eC = step(b1, C) * (1.0 - step(0.5, dot(eA, vec4(1.0)) + dot(eB, vec4(1.0))));
	float i1 = dot(eA, IDX) + dot(eB, IDX + 4.0) + eC * 8.0;
	vec4 A2 = A * (1.0 - eA);
	vec4 B2 = B * (1.0 - eB);
	float C2 = C * (1.0 - eC);
	float b2 = max(max(max(max(A2.x, A2.y), max(A2.z, A2.w)), max(max(B2.x, B2.y), max(B2.z, B2.w))), C2);
	vec4 fA = step(b2, A2);
	vec4 fB = step(b2, B2) * (1.0 - step(0.5, dot(fA, vec4(1.0))));
	float fC = step(b2, C2) * (1.0 - step(0.5, dot(fA, vec4(1.0)) + dot(fB, vec4(1.0))));
	float i2 = min(dot(fA, IDX), 3.0) * step(0.5, dot(fA, vec4(1.0))) + min(dot(fB, IDX + 4.0), 7.0) + fC * 8.0;
	vec4 a1; vec4 n1; vec4 a2; vec4 n2;
	layer_sample(i1, uv, dx, dy, nm, a1, n1);
	vec4 c = a1;
	vec4 nn = n1;
	if (b2 > b1 * 0.2) {
		layer_sample(i2, uv + 0.21, dx, dy, nm, a2, n2);
		float hb = nm ? (n2.a - n1.a) : dot(a2.rgb - a1.rgb, vec3(0.6));
		// Aşama 30: softer weight term (wider transitions), height term keeps the structure (tufts over soil).
		float t = clamp((b2 - b1) / max(b1 + b2, 0.001) * 2.0 + hb * 2.5 + 0.5, 0.0, 1.0);
		c = mix(a1, a2, t);
		nn = mix(n1, n2, t);
	}
	vec3 col = c.rgb;
	float rough = c.a;
	// Road ruts: darker, smoother when damp.
	float rut = smoothstep(0.26, 0.38, v_road) * (1.0 - smoothstep(0.5, 0.64, v_road)) * smoothstep(0.2, 0.5, v_w0.r + v_w1.r + v_w1.g);
	col *= 1.0 - rut * 0.18;
	// Large-scale colour field: wet dark hollows and dry light patches (anti tiling at 30-80 m).
	float mcr = texture(noise_tex, v_wpos.xz * 0.008).a;
	float wetf = clamp(v_w0.g * 0.9 + smoothstep(0.55, 0.3, mcr) * 0.35 + rut * 0.4, 0.0, 1.0);
	col *= 1.0 + (mcr - 0.5) * macro * 2.0;
	col *= 1.0 - wetf * 0.18;
	rough = mix(rough, rough * 0.45, wetf * 0.8);
	// Puddles: standing water in wet hollows and damp ruts (flat, dark, mirror-smooth; the ground shows through edges).
	float pud = smoothstep(0.5, 0.62, (v_w0.g * 0.8 + rut * 0.35) * (0.55 + 0.9 * nz1.g) * (0.7 + 0.6 * (1.0 - mcr)));
	col *= 1.0 - pud * 0.5;
	rough = mix(rough, 0.05, pud);
	col *= brightness;
	// World-space normal (ground tangent frame: T = +X, B = +Z, OpenGL +v = +Z).
	vec3 N = v_wn;
	vec3 nw = N;
	float ao = 1.0;
	if (nm) {
		vec2 t2 = (nn.xy * 2.0 - 1.0) * normal_depth;
		nw = normalize(vec3(t2.x, 0.0, t2.y) + N * sqrt(max(0.0, 1.0 - dot(t2, t2))));
		ao = nn.z;
		nw = normalize(mix(nw, N, pud));
	}
	// Steep faces: world-aligned triplanar rock (cliffs, ridges, steep banks). Strata are horizontal in the rock
	// texture rows, sampled with v = world Y on the vertical planes.
	float slope = 1.0 - clamp(N.y, 0.0, 1.0);
	float rk = smoothstep(0.28, 0.5, slope + (e1 - 0.5) * 0.12);
	// Aşama 30: river / pond banks stay wet soil (no dark rock band at the waterline).
	rk *= 1.0 - smoothstep(0.25, 0.6, v_w0.g + v_w1.r * 0.5) * 0.85;
	if (rk > 0.01) {
		vec3 bw = pow(abs(N), vec3(4.0));
		bw /= (bw.x + bw.y + bw.z);
		vec2 px = v_wpos.zy / rock_tile_m;
		vec2 py = v_wpos.xz / rock_tile_m;
		vec2 pz = v_wpos.xy / rock_tile_m;
		vec3 ra = texture(rock_alb, px).rgb * bw.x + texture(rock_alb, py).rgb * bw.y + texture(rock_alb, pz).rgb * bw.z;
		vec3 r = ra * rock_brightness;
		// Moss only on ledges facing up.
		r = mix(r, moss_tint * (0.7 + 0.6 * e2), smoothstep(0.55, 0.85, N.y) * smoothstep(0.45, 0.65, e2) * 0.6);
		col = mix(col, r, rk);
		rough = mix(rough, 0.85, rk);
		if (nm) {
			vec3 tx = vec3(texture(rock_nrm, px).xy * 2.0 - 1.0, 0.0);
			vec3 ty = vec3(texture(rock_nrm, py).xy * 2.0 - 1.0, 0.0);
			vec3 tz = vec3(texture(rock_nrm, pz).xy * 2.0 - 1.0, 0.0);
			tx.z = sqrt(max(0.0, 1.0 - dot(tx.xy, tx.xy)));
			ty.z = sqrt(max(0.0, 1.0 - dot(ty.xy, ty.xy)));
			tz.z = sqrt(max(0.0, 1.0 - dot(tz.xy, tz.xy)));
			// whiteout blend
			vec3 wx = vec3(tx.xy + N.zy, abs(tx.z) * N.x).zyx;
			vec3 wy = vec3(ty.xy + N.xz, abs(ty.z) * N.y).xzy;
			vec3 wz = vec3(tz.xy + N.xy, abs(tz.z) * N.z);
			vec3 rn = normalize(wx * bw.x + wy * bw.y + wz * bw.z);
			nw = normalize(mix(nw, rn, rk));
			ao = mix(ao, 1.0, rk);
		}
	}
	if (cloud_shadow > 0.0) {
		vec2 cp = v_wpos.xz * 0.025 + cloud_offset * 40.0;
		float cn = texture(noise_tex, cp * 0.125).a;
		col *= 1.0 - cloud_shadow * smoothstep(0.45, 0.72, cn);
	}
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), col, saturation);
	if (nm) {
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		AO = ao;
		AO_LIGHT_AFFECT = 0.3;
	}
	ROUGHNESS = clamp(rough, 0.2, 1.0);
	SPECULAR = mix(mix(0.12, 0.45, wetf), 0.5, pud);
	}
}
