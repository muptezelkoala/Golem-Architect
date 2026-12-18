shader_type spatial;
render_mode cull_disabled;
// Aşama 30.5+31 ground (docs/art/MATERIALS.md, data/biomes.json): up to 12 biome layers (CC0 photogrammetry library,
// two Texture2DArrays: albedo + roughness / normal xy + AO + height; tools/assets/process.py), per-vertex weights from
// render/ground_layers.gd (COLOR = slots 0-3, CUSTOM0 = 4-7, CUSTOM1 = 8-11). Per pixel: weights broken by noise at
// region edges, the two strongest layers, each sampled at its own metres-per-tile with two offset grids of randomly
// rotated / shifted tiles (stochastic tiling), height-based blend (grass rises out of soil cracks, soil shows between
// gravel stones) with weights relative to the third strongest (no seam where the 2nd / 3rd layers swap rank);
// large-scale wet-dark / dry-light colour field; steep faces (cliffs, ridges, banks) use world-aligned triplanar rock
// (library rock), strata follow world Y. detail: 0 = albedo only (Low / Medium), 1 = + normals / AO, 2 = same (High).
// Aşama 32 (use_splat): weights from the baked 0.5 m splat (tools/terrain: biome rules fed with erosion data), the
// three strongest layers height-blended, surface normal from the baked 0.5 m height (relief shading at any mesh LOD),
// colour only from the erosion fields (moisture, flow, deposit) + cloud shadow; the noise colour fields are gone.
// Aşama 32.1: at most 2 layers per pixel (the 3rd layer's single-grid read drew a square grid), the dominant layer's
// normal always from both stochastic grids (the old "lite normal" faded to flat at every tile edge = square grid),
// per-layer tone pull toward the biome mean (layer_gain: no speckled contrast between layers). low_path (Low quality):
// 2 texture reads, no normal map: the layer blend comes pre-baked as a colour map on the splat grid (low_color, rgb +
// a = stony share, tools/terrain/bake_splat.gd), one detail read (low_detail: R soft / G stony luminance ratio).
// Görev 06: Medium / High fade to a baked macro ground (macro_ground: low_color + detail + relief normal) by camera
// distance (macro_range); Medium reads the 2nd layer from grid A only (cheap_second).

uniform sampler2DArray layer_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray layer_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 4.0;      // fallback metres per layer tile
uniform float layer_tile[12];    // metres per tile of each biome slot (data/biomes.json "tile")
uniform vec4 wet_mask0 = vec4(0.0); // how "wet" each slot is (mud, bog: 1): darkening, low roughness, puddles
uniform vec4 wet_mask1 = vec4(0.0);
uniform vec4 wet_mask2 = vec4(0.0);
uniform float blend_depth = 0.34;   // height blend softness (wider = softer transitions)
uniform float height_mix = 0.6;     // how much the layer height maps decide the blend
uniform float contact_ao = 0.55;
uniform float reflections = 0.0;     // Aşama 30.5+31: 1 when the sky / probes give reflections (puddles may mirror)
uniform float damp_tone = 0.35;
uniform int road_layer = -1;      // Aşama 31.1 paving layer: per-stone tone + dirt variation (anti repetition)
uniform float road_var = 1.0;  // Aşama 31.1 detail 0 single normal fetch (quality liteNormals)
uniform float macro_patch = 0.36;    // Aşama 31.1 40-60 m dark / light patches
uniform float trodden = 0.6;         // trodden lanes strength
uniform float far_normal = 0.9;      // extra normal depth at game distance (mips flatten the detail)
uniform float ao_albedo = 0.4;       // AO darkens the albedo too (crevices read in direct light)      // large-scale moisture tone (damp: darker, cooler, greener; dry: lighter, warmer)    // Aşama 30.5+31: baked contact shadow at trunk / rock / wall feet (UV2.x)
uniform float rock_tile_m = 3.0; // metres per rock tile
uniform float saturation = 0.8;
uniform float brightness = 1.0;
uniform float rock_brightness = 0.55; // faces take the full sun, flat ground a grazing one
uniform float normal_depth = 1.0;
uniform int detail = 1;
uniform float macro = 0.3;
uniform vec3 moss_tint : source_color = vec3(0.24, 0.26, 0.18);

// Aşama 32 baked splat (render/terrain_bake.gd): 3 x RGBA8 layer weights, fields (moisture, flow, deposit,
// erosion), surface (normal x / z, cavity, debris); splat_map = (offset x, offset z, 1 / size).
uniform bool use_splat = false;
uniform sampler2D splat0 : filter_linear_mipmap, repeat_disable;
uniform sampler2D splat1 : filter_linear_mipmap, repeat_disable;
uniform sampler2D splat2 : filter_linear_mipmap, repeat_disable;
uniform sampler2D tfield : filter_linear_mipmap, repeat_disable;
uniform sampler2D tsurf : filter_linear_mipmap, repeat_disable;
uniform vec3 splat_map = vec3(-152.25, -152.25, 0.0032841);
// Görev 14 big worlds: the splat planes + Low colour of the K x K region cells around the player in one array
// (render/splat_window.gd): layer = slot * 6 + plane (0-2 weights, 3 fields, 4 surface, 5 Low colour as sRGB bytes),
// slot = cell mod K. win_map = (world x/z of cell 0's first sample, 1 / region, tile samples S, K), win_c0 = window
// min cell. Bilinear inside a tile reads exactly the whole grid (shared edge row); gradients come from the continuous
// world position, so mip selection does not jump at cell borders.
uniform bool splat_win = false;
uniform sampler2DArray splat_win_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 win_map = vec4(0.0, 0.0078125, 256.0, 3.0);
uniform vec2 win_c0 = vec2(0.0);
uniform int dbg = 0; // perf A/B (walkthrough diag): 1 no field / surface fetch, 2 at most 2 layers, 4 no road-aligned UV, 8 no specular (diag nospec)
uniform bool full_dominant = false; // Aşama 32: full (two-grid) normal / AO / height for the dominant layer at detail 0
uniform float moist_tone = 0.5;     // damp ground darker and cooler, dry lighter and warmer
uniform float flow_wet = 0.5;       // water channels: darker, smoother
uniform float silt_tone = 0.25;     // deposit fans: finer, slightly lighter, less saturated
uniform vec3 layer_gain[12];         // Aşama 32.1 tone pull per layer (TerrainBake.gains)
uniform bool low_path = false;       // Aşama 32.1 Low quality: baked colour + one detail read
uniform sampler2D low_color : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D low_detail : filter_linear_mipmap, repeat_enable;
uniform float low_tile = 2.1;
uniform vec3 rock_mean : source_color = vec3(0.3, 0.29, 0.27);
// Görev 06 (Medium / High): camera distance below x (x macro_dist) = full layer blend, beyond y = baked macro ground (low_color +
// one detail read + baked relief normal: 3 reads instead of ~14), cross-fade between; (0, 0) = off.
uniform vec2 macro_range = vec2(0.0);  // multiples of macro_dist
uniform float macro_dist = 26.0;     // live camera-to-target distance (IsoCamera, aspect dependent: 22-26 m)
uniform bool cheap_second = false;   // Görev 06 Medium: 2nd layer reads grid A only (stochastic tiling on the dominant)
global uniform vec2 cloud_offset;
global uniform float cloud_shadow;

varying vec3 v_wpos;
varying vec4 v_w0;
varying vec4 v_w1;
varying vec4 v_w2;
varying float v_road;
varying float v_cliff;
varying vec3 v_wn;
varying float v_contact;
varying float v_damp;
varying vec2 v_ruv;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_w0 = COLOR;
	v_w1 = CUSTOM0;
	v_w2 = CUSTOM1;
	v_road = UV.x;
	v_cliff = UV.y;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_contact = UV2.x;
	v_damp = UV2.y;
	v_ruv = CUSTOM0.xy;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Aşama 31.1: 8 orientations (4 rotations x mirror); orthogonal, so transpose() still maps normals back.
mat2 rot4(float h) {
	float a = floor(h * 4.0) * 1.5707963;
	float c = cos(a);
	float s = sin(a);
	float m = fract(h * 37.1) < 0.5 ? -1.0 : 1.0;
	return mat2(vec2(c * m, s * m), vec2(-s, c));
}

// Stochastic tile sample of one layer: grid A (cells of 1 tile) and grid B (offset by half a cell), each cell with
// a random 90° rotation and offset; the grids cross-fade by the distance to the cell edges, weighted by height so
// stones keep their outline. Returns albedo+rough in a, normal+ao+height in n.
void layer_sample(float idx, vec2 uv, vec2 dx, vec2 dy, bool nm, bool aligned, bool cheap, out vec4 a, out vec4 n) {
	vec2 ca = floor(uv);
	vec2 cb = floor(uv + 0.5);
	float ha = hash12(ca + idx * 7.31);
	float hb = hash12(cb + 19.7 + idx * 3.17);
	// Aşama 32 road surface: UV follows the road (no rotation), only the random tile offsets break the repeat
	mat2 ra = aligned ? mat2(1.0) : rot4(ha);
	mat2 rb = aligned ? mat2(1.0) : rot4(hb);
	vec2 ua = ra * uv + vec2(ha, fract(ha * 13.7));
	vec2 ub = rb * uv + vec2(hb, fract(hb * 11.3));
	vec2 fa = abs(fract(uv) - 0.5);
	float wa = 1.0 - smoothstep(0.32, 0.48, max(fa.x, fa.y)); // 1 inside an A cell, 0 at its edges (B centres)
	// Perf: inside an A cell (41 % of the area) only grid A is read; cheap = grid A only (grid A only, Aşama 32
	// third layer at detail 0: it only shows where its height wins, the stochastic seam is hidden by the blend)
	if (wa > 0.999 || cheap) {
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

// Görev 06 macro ground (far Medium / High): the Low path's baked colour and detail read, lit by the baked 0.5 m relief
// normal (tsurf) instead of the mesh normal. Brightness applied; cloud / contact / saturation follow in fragment().
vec4 win_read(float plane, vec2 wp, vec2 dx, vec2 dy) {
	vec2 f = (wp - win_map.x) * win_map.y;
	vec2 c = clamp(floor(f), win_c0, win_c0 + win_map.w - 1.0);
	vec2 l = clamp(f - c, 0.0, 1.0);
	float s = win_map.z;
	vec2 uv = (l * s + 0.5) / (s + 1.0);
	vec2 sl = c - win_map.w * floor(c / win_map.w);
	float g = win_map.y * s / (s + 1.0);
	return textureGrad(splat_win_tex, vec3(uv, (sl.x + sl.y * win_map.w) * 6.0 + plane), dx * g, dy * g);
}

// Low colour from the window: stored as the sRGB bytes of low.bin (low_color decodes them as source_color)
vec4 win_low(vec2 wp, vec2 dx, vec2 dy) {
	vec4 c = win_read(5.0, wp, dx, dy);
	vec3 lo = c.rgb / 12.92;
	vec3 hi = pow((c.rgb + 0.055) / 1.055, vec3(2.4));
	return vec4(mix(hi, lo, step(c.rgb, vec3(0.04045))), c.a);
}

void macro_ground(vec2 wp, vec3 wpos, vec3 wn, float road, vec2 dwx, vec2 dwy, out vec3 col, out vec3 nw, out float rough, out float spec, out float ao) {
	vec2 su = (wp - splat_map.xy) * splat_map.z;
	vec4 lc = splat_win ? win_low(wp, dwx, dwy) : texture(low_color, su);
	vec4 sf = splat_win ? win_read(4.0, wp, dwx, dwy) : texture(tsurf, su);
	vec2 nxz = sf.xy * 2.0 - 1.0;
	nw = normalize(vec3(nxz.x, sqrt(max(0.0, 1.0 - dot(nxz, nxz))), nxz.y));
	nw = normalize(mix(nw, wn, smoothstep(0.15, 0.4, nw.y - wn.y)));
	// rock share from the relief normal like the full blend (the coarse mesh normal paints road edge ridges as rock)
	float rk = smoothstep(0.28, 0.5, 1.0 - clamp(nw.y, 0.0, 1.0) + sf.a * 0.065);
	vec2 duv = rk > 0.5 ? (abs(nw.x) > abs(nw.z) ? wpos.zy : wpos.xy) : wp;
	vec4 dt = texture(low_detail, duv / low_tile);
	col = mix(lc.rgb, rock_mean * rock_brightness, rk) * (mix(dt.r, dt.g, max(lc.a, rk)) * 2.0);
	float rut = smoothstep(0.26, 0.38, road) * (1.0 - smoothstep(0.5, 0.64, road)) * (1.0 - smoothstep(0.9, 1.2, road));
	col *= (1.0 - rut * 0.22) * brightness;
	rough = mix(0.9, 0.6, rut);
	spec = 0.15 + rut * 0.15;
	ao = 1.0 - clamp((sf.b - 0.5) * 4.0, 0.0, 1.0) * 0.25;
}

void fragment() {
	vec2 wp = v_wpos.xz;
	if (detail < 0) { // perf diagnosis (--art-diag terrainflat): one fetch
		ALBEDO = texture(layer_alb, vec3(wp / tile_m, 0.0)).rgb;
		ROUGHNESS = 0.9;
	} else if (low_path) {
		// Aşama 32.1 Low: 1) baked colour (layers, tone pull, moisture / deposit / channel tones, cavity, puddle
		// darkening), 2) one detail luminance read (soft ground or stones by the baked stony share; steep faces
		// projected on the vertical plane). Mesh normal (1 m), no normal map, no noise / cloud reads.
		vec2 su = (wp - splat_map.xy) * splat_map.z;
		vec4 lc = splat_win ? win_low(wp, dFdx(wp), dFdy(wp)) : texture(low_color, su);
		vec3 N = v_wn;
		float rk = smoothstep(0.28, 0.5, 1.0 - clamp(N.y, 0.0, 1.0));
		vec2 duv = rk > 0.5 ? (abs(N.x) > abs(N.z) ? v_wpos.zy : v_wpos.xy) : wp;
		vec4 dt = texture(low_detail, duv / low_tile);
		float st = max(lc.a, rk);
		vec3 col = mix(lc.rgb, rock_mean * rock_brightness, rk) * (mix(dt.r, dt.g, st) * 2.0);
		float rut = smoothstep(0.26, 0.38, v_road) * (1.0 - smoothstep(0.5, 0.64, v_road)) * (1.0 - smoothstep(0.9, 1.2, v_road));
		col *= (1.0 - rut * 0.22) * brightness;
		float cao = 1.0 - v_contact * contact_ao;
		col *= mix(1.0, cao, 0.55);
		float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
		ALBEDO = mix(vec3(l), col, saturation);
		NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
		ROUGHNESS = mix(0.9, 0.6, rut);
		SPECULAR = 0.15 + rut * 0.15;
	} else {
	vec2 dwx = dFdx(wp);
	vec2 dwy = dFdy(wp);
	// derivatives outside the distance branch (undefined in divergent control flow)
	vec2 rlp = vec2(v_ruv.y, v_ruv.x);
	vec2 rdx = dFdx(rlp);
	vec2 rdy = dFdy(rlp);
	// Görev 08 (H2): the road-aligned UV is per vertex of the nearest road; at junctions, plazas (village well) and road
	// ends neighbouring vertices belong to different roads and the interpolated UV stretches / swirls. It is a metre
	// grid like the world UV, so its screen-space area and length scale must match the world one; where they do not, the
	// pixel falls back to world UV.
	float wdet = abs(dwx.x * dwy.y - dwx.y * dwy.x);
	float rjac = abs(rdx.x * rdy.y - rdx.y * rdy.x) / max(wdet, 1e-10);
	float rlen = (length(rdx) + length(rdy)) / max(length(dwx) + length(dwy), 1e-6);
	bool ruv_ok = rjac > 0.6 && rjac < 1.6 && rlen > 0.75 && rlen < 1.35;
	float vd = length(v_wpos - CAMERA_POSITION_WORLD);
	float ff = macro_range.y > 0.0 && use_splat ? smoothstep(macro_range.x * macro_dist, macro_range.y * macro_dist, vd) : 0.0;
	// roads keep the full blend: low.bin bakes a Low-only worn road boost (x 1.38 out to road distance ~1.45 with a
	// noisy rim) that read as pale double lines at the far end of the view
	ff *= smoothstep(1.45, 1.75, v_road);
	vec3 col = vec3(0.0);
	vec3 nw = v_wn;
	float rough = 0.9;
	float spec = 0.15;
	float ao = 1.0;
	bool set_ao = use_splat;
	if (ff < 0.999) {
	bool nm = detail >= 1;
	vec4 nz1 = texture(noise_tex, v_wpos.xz * 0.06);
	float e1 = nz1.b;
	float e2 = nz1.a;
	float wt[12];
	float wetl;
	vec4 fld = vec4(0.4, 0.0, 0.0, 0.0);
	vec4 srf = vec4(0.5, 0.5, 0.5, 0.0);
	vec3 N = v_wn;
	vec2 fn = texture(noise_tex, wp * 0.31 + 0.17).ba;
	vec4 en;
	if (use_splat) {
		// Aşama 32: baked 0.5 m splat + erosion fields + relief normal
		vec2 su = (wp - splat_map.xy) * splat_map.z;
		vec4 s0 = splat_win ? win_read(0.0, wp, dwx, dwy) : texture(splat0, su);
		vec4 s1 = splat_win ? win_read(1.0, wp, dwx, dwy) : texture(splat1, su);
		vec4 s2 = splat_win ? win_read(2.0, wp, dwx, dwy) : texture(splat2, su);
		wetl = dot(s0, wet_mask0) + dot(s1, wet_mask1) + dot(s2, wet_mask2);
		wt[0] = s0.x; wt[1] = s0.y; wt[2] = s0.z; wt[3] = s0.w;
		wt[4] = s1.x; wt[5] = s1.y; wt[6] = s1.z; wt[7] = s1.w;
		wt[8] = s2.x; wt[9] = s2.y; wt[10] = s2.z; wt[11] = s2.w;
		if ((dbg & 1) == 0) {
			fld = splat_win ? win_read(3.0, wp, dwx, dwy) : texture(tfield, su);
			srf = splat_win ? win_read(4.0, wp, dwx, dwy) : texture(tsurf, su);
		}
		vec2 nxz = (dbg & 1) == 0 ? srf.xy * 2.0 - 1.0 : v_wn.xz;
		N = normalize(vec3(nxz.x, sqrt(max(0.0, 1.0 - dot(nxz, nxz))), nxz.y));
		// cliff faces / bridge dips: the mesh normal where it is much steeper than the baked one
		N = normalize(mix(N, v_wn, smoothstep(0.15, 0.4, N.y - v_wn.y)));
		// only a faint breakup at the 0.5 m texel scale (no region noise: the splat carries the ecology)
		en = vec4(fn.x, fn.y, 1.0 - fn.y, 1.0 - fn.x) * 0.3 + 0.85;
	} else {
		wetl = dot(v_w0, wet_mask0) + dot(v_w1, wet_mask1) + dot(v_w2, wet_mask2);
		wt[0] = v_w0.x; wt[1] = v_w0.y; wt[2] = v_w0.z; wt[3] = v_w0.w;
		wt[4] = v_w1.x; wt[5] = v_w1.y; wt[6] = v_w1.z; wt[7] = v_w1.w;
		wt[8] = v_w2.x; wt[9] = v_w2.y; wt[10] = v_w2.z; wt[11] = v_w2.w;
		// vertex weights (biome test area): region edges broken by noise so they never follow the 1 m grid
		en = (vec4(e1, e2, 1.0 - e1, 1.0 - e2) * 0.65 + vec4(fn.x, fn.y, 1.0 - fn.y, 1.0 - fn.x) * 0.35) * 0.9 + 0.55;
	}
	float b1 = -1.0; float b2 = -1.0; float b3 = 0.0;
	int i1 = 0; int i2 = 0;
	for (int i = 0; i < 12; i++) {
		float x = wt[i] * en[i & 3];
		if (x > b1) { b3 = max(b2, 0.0); b2 = b1; i2 = i1; b1 = x; i1 = i; }
		else if (x > b2) { b3 = max(b2, 0.0); b2 = x; i2 = i; }
		else if (x > b3) { b3 = x; }
	}
	// Aşama 32.1: two layers per pixel, weights relative to the third (no seam where ranks swap)
	float wa = b1 - max(b3, 0.0);
	float wb = max(b2 - max(b3, 0.0), 0.0);
	float wc = 0.0;
	float wsum = max(wa + wb, 0.0001);
	float t1 = layer_tile[i1] > 0.01 ? layer_tile[i1] : tile_m;
	bool nm1 = nm || (full_dominant && detail == 0);
	// Aşama 32: on the road (and its edge ridge) every layer is sampled in road-aligned metres (across, along);
	// the switch sits in the outer edge band, broken by the fine field
	bool ral = use_splat && ruv_ok && v_road + (fn.x - 0.5) * 0.3 < 1.3 && (dbg & 4) == 0;
	vec2 lp = ral ? rlp : wp;
	vec2 ldx = ral ? rdx : dwx;
	vec2 ldy = ral ? rdy : dwy;
	vec4 a1; vec4 n1; vec4 a2; vec4 n2;
	layer_sample(float(i1), lp / t1, ldx / t1, ldy / t1, nm1, ral, false, a1, n1);
	a1.rgb *= layer_gain[i1];
	vec4 c = a1;
	vec4 nn = n1;
	float s1 = 1.0;
	// Perf (Aşama 32): the 2nd layer is only read where it can show through the height blend
	if (wb > wsum * 0.08) {
		float t2 = layer_tile[i2] > 0.01 ? layer_tile[i2] : tile_m;
		layer_sample(float(i2), lp / t2 + 0.21, ldx / t2, ldy / t2, nm, ral, cheap_second && !nm, a2, n2);
		a2.rgb *= layer_gain[i2];
		float h1 = nm ? n1.a : dot(a1.rgb, vec3(1.2));
		float h2 = nm ? n2.a : dot(a2.rgb, vec3(1.2));
		// height blend: the layer whose (height + weight) stands higher shows; ties fade over blend_depth
		float ha = h1 * height_mix + wa / wsum;
		float hb = h2 * height_mix + wb / wsum;
		float ma = max(ha, hb) - blend_depth;
		float ba = max(ha - ma, 0.0);
		float bb = max(hb - ma, 0.0);
		float bs = max(ba + bb, 0.0001);
		ba /= bs; bb /= bs;
		c = a1 * ba + a2 * bb;
		s1 = ba;
		if (nm) {
			nn = n1 * ba + n2 * bb;
		}
	}
	bool nl = nm;
	if (nm1 && !nm) {
		// Aşama 32 full dominant normal: two-grid normal / AO of the dominant layer, faded by its blend share
		nn = vec4(mix(vec2(0.5), n1.xy, s1), mix(1.0, n1.z, s1), n1.a);
		nl = true;
	}
	col = c.rgb;
	rough = c.a;
	// Reuse the two edge samples for close grain, ash and dirt between stones.
	// The broad moisture field already contains the 26–60 m regional variation.
	col *= 1.0 + (fn.x - 0.5) * 0.18;
	if (use_splat) {
		float ash = wt[5] * smoothstep(0.24, 0.73, e2 + (fn.y - 0.5) * 0.38);
		col = mix(col, vec3(dot(col, vec3(0.29, 0.59, 0.12))) * vec3(1.15, 1.12, 1.08), ash);
	}
	float rwt = (i1 == road_layer ? wa : 0.0) + (i2 == road_layer ? wb : 0.0) + 0.0;
	rwt = clamp(rwt / max(wsum, 0.0001), 0.0, 1.0) * road_var;
	if (rwt > 0.01) {
		vec3 tone = vec3(0.80 + 0.34 * e1) * mix(vec3(1.04, 1.0, 0.95), vec3(0.95, 0.99, 1.04), e2);
		col *= mix(vec3(1.0), tone, rwt);
		float hgt = nl ? nn.a : 0.5;
		float dirt = smoothstep(0.5, 0.78, fn.x) * (1.0 - smoothstep(0.35, 0.65, hgt)) * rwt;
		col = mix(col, col * vec3(0.72, 0.68, 0.6), dirt * 0.75);
		rough = mix(rough, 0.95, dirt * 0.5);
	}
	// Road ruts: darker, smoother when damp.
	float rut = smoothstep(0.26, 0.38, v_road) * (1.0 - smoothstep(0.5, 0.64, v_road)) * (1.0 - smoothstep(0.9, 1.2, v_road));
	col *= 1.0 - rut * 0.18;
	// Colour from the ground's own data only: soil moisture (erosion bake, or the vertex damp field), water channels,
	// deposit fans; no noise colour fields (Aşama 32).
	float moist = use_splat ? fld.r : v_damp;
	float dt = clamp((moist - 0.45) * 2.0, -1.0, 1.0);
	col *= 1.0 - dt * moist_tone * 0.35;
	col *= mix(vec3(1.0), dt > 0.0 ? vec3(0.93, 1.0, 0.97) : vec3(1.06, 1.0, 0.9), abs(dt) * moist_tone * 0.7);
	float chn = use_splat ? smoothstep(0.3, 0.85, fld.g) : 0.0;
	float cav = use_splat ? clamp((srf.b - 0.5) * 4.0, 0.0, 1.0) : 0.0;
	float wetf = clamp(wetl * 0.9 + chn * flow_wet + rut * (0.16 + moist * 0.48), 0.0, 1.0);
	if (use_splat) {
		float silt = fld.b * silt_tone;
		float sl = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(col, vec3(sl) * vec3(1.08, 1.04, 0.98), silt);
		rough = mix(rough, 0.95, silt * 0.6);
	}
	col *= 1.0 - wetf * 0.18;
	// Reuse baked hollows and packed material occlusion to hold moisture in fissures.
	if (nm) {
		float pocket = max(cav, 1.0 - ao);
		wetf += (1.0 - wetf) * wetf * pocket;
	}
	rough *= 1.0 - wetf * 0.44;
	// Puddles: standing water where the water gathers (wet layers, ruts, channels in hollows).
	float pud = smoothstep(0.5, 0.66, wetl * 0.55 + rut * 0.35 + chn * cav * 0.8);
	// Without reflections a mirror-smooth surface renders near black ("oil stains"): puddles are then only darker,
	// damp ground; with reflections they become smooth water.
	pud *= mix(0.55, 1.0, reflections);
	col *= 1.0 - pud * mix(0.22, 0.4, reflections);
	rough = mix(rough, mix(0.35, 0.21, reflections), pud);
	col *= brightness;
	// World-space normal (ground tangent frame: T = +X, B = +Z, OpenGL +v = +Z).
	nw = N;
	ao = 1.0;
	if (nl) {
		vec2 t2 = (nn.xy * 2.0 - 1.0) * normal_depth * (1.0 + far_normal * smoothstep(12.0, 40.0, vd));
		t2 = clamp(t2, vec2(-0.85), vec2(0.85));
		nw = normalize(vec3(t2.x, 0.0, t2.y) + N * sqrt(max(0.0, 1.0 - dot(t2, t2))));
		ao = nn.z;
		nw = normalize(mix(nw, N, pud));
	}
	// relief cavity: hollows a little darker in the ambient
	ao *= 1.0 - cav * 0.25;
	// Steep faces: world-aligned triplanar rock (cliffs, ridges, steep banks). Strata are horizontal in the rock
	// texture rows, sampled with v = world Y on the vertical planes.
	float slope = 1.0 - clamp(N.y, 0.0, 1.0);
	float rk = smoothstep(0.28, 0.5, slope + (e1 - 0.5) * 0.12 + srf.a * 0.065);
	// Aşama 30: river / pond banks stay wet soil (no dark rock band at the waterline).
	rk *= 1.0 - smoothstep(0.25, 0.6, wetl) * 0.85;
	if (rk > 0.01) {
		vec3 bw = N * N;
		bw *= bw;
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
	// Aşama 32.1: with the dominant normal on every tile, low sun on the paving read as a white sheet: wet
	// ground keeps a thin sheen, not a mirror
	// Görev 08 (H3): damp ruts near water read as a white sheet in the sun (spec 0.4, roughness 0.55): a thin sheen on
	// wet ground, a little more on puddles; the roughness floor below follows (0.68 dry / damp, 0.5 on a puddle)
	spec = mix(mix(0.05, 0.12, wetf), 0.2, pud);
	rough = max(rough, mix(0.68, 0.5, pud));
	set_ao = nl || use_splat;
	}
	if (ff > 0.001) {
		vec3 mc; vec3 mn; float mr; float ms; float ma;
		macro_ground(wp, v_wpos, v_wn, v_road, dwx, dwy, mc, mn, mr, ms, ma);
		col = mix(col, mc, ff);
		nw = normalize(mix(nw, mn, ff));
		rough = mix(rough, mr, ff);
		spec = mix(spec, ms, ff);
		ao = mix(ao, ma, ff);
	}
	if (cloud_shadow > 0.0) {
		vec2 cp = v_wpos.xz * 0.025 + cloud_offset * 40.0;
		float cn = texture(noise_tex, cp * 0.125).a;
		col *= 1.0 - cloud_shadow * smoothstep(0.45, 0.72, cn);
	}
	// contact shadow (all qualities; with AO on High it also dims the ambient)
	float cao = 1.0 - v_contact * contact_ao;
	col *= mix(1.0, cao, 0.55);
	col *= mix(1.0, ao, ao_albedo);
	ao *= cao;
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), col, saturation);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	if (set_ao) {
		AO = ao;
		AO_LIGHT_AFFECT = 0.3;
	}
	ROUGHNESS = (dbg & 8) != 0 ? 1.0 : clamp(rough, 0.55, 1.0);
	SPECULAR = (dbg & 8) != 0 ? 0.0 : spec;
	}
}
