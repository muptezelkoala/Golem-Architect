/*
 * Aşama 32 terrain generator: multi-scale relief + hydraulic (droplet) and thermal erosion on the 0.5 m bake grid.
 * Input: the constraint channels from tools/terrain/dump_base.gd (analytic pre-32 terrain: layout reference).
 * Output: godot/data/terrain/height.bin (sim + render height, float32) and the erosion fields for the splat bake.
 *   gcc -O3 -o erode erode.c -lm && ./erode base.bin height.bin fields.bin
 * Deterministic (fixed seed, xorshift32, no threads); the outputs are committed, so the game never runs this.
 * Görev 17 window mode (regional bake, tools/terrain/region_bake.gd): erode base.bin height.bin fields.bin --window SEED
 * FLOWMED FLOWMAX GOX GOZ (global grid index of the window's column / row 0): the input is one region window (cell + margin, global grid origin); droplets start from the global
 * grid lattice (3 per global cell, offsets hashed from the global indices and SEED, row-major) instead of one RNG
 * stream, and the flow is normalised with the world's fixed FLOWMED / FLOWMAX instead of this grid's percentiles:
 * a window's result never depends on any other window.
 *
 * height.bin: int32 n, float32 cell, float32 origin, then n*n float32 heights (row = z, column = x).
 * fields.bin: same header + int32 channels (6), then 6 x n*n float32:
 *   0 flow (0..1, log water passage), 1 sediment deposit (m), 2 erosion depth (m), 3 scree (thermal deposit, m),
 *   4 concavity (m, + = hollow, 3 m ring), 5 moisture (0..1).
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { C_HOLD, C_HFLAT, C_ROAD, C_ROADW, C_RIVER, C_CLIFF, C_SETTLE, C_BRIDGE, C_POND, C_PILOT, C_SOLID, C_N };

static int N;
static float CELL, ORG;
static float *ch[C_N];

static float clampf(float x, float a, float b) { return x < a ? a : (x > b ? b : x); }
static float smooth(float a, float b, float x) {
	float t = clampf((x - a) / (b - a), 0.f, 1.f);
	return t * t * (3.f - 2.f * t);
}
static float lerpf(float a, float b, float t) { return a + (b - a) * t; }

/* ---- deterministic noise ---- */
static uint32_t hash2(int32_t x, int32_t y, uint32_t s) {
	uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + s * 2246822519u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return h ^ (h >> 16);
}
static float vnoise(float x, float y, uint32_t s) { /* -1..1, quintic */
	int32_t xi = (int32_t)floorf(x), yi = (int32_t)floorf(y);
	float tx = x - xi, ty = y - yi;
	tx = tx * tx * tx * (tx * (tx * 6.f - 15.f) + 10.f);
	ty = ty * ty * ty * (ty * (ty * 6.f - 15.f) + 10.f);
	float a = hash2(xi, yi, s) / 4294967295.f, b = hash2(xi + 1, yi, s) / 4294967295.f;
	float c = hash2(xi, yi + 1, s) / 4294967295.f, d = hash2(xi + 1, yi + 1, s) / 4294967295.f;
	return (lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)) * 2.f - 1.f;
}
static void dbg(const char *tag, const float *h) {
	float mn = 1e30f, mx = -1e30f; for (long k = 0; k < (long)N * N; k++) { if (h[k] < mn) mn = h[k]; if (h[k] > mx) mx = h[k]; }
	if (getenv("ERODE_DEBUG")) fprintf(stderr, "%s: %.3f..%.3f\n", tag, mn, mx);
}
static uint32_t rng = 0x9E3779B9u;
static uint32_t xs(void) { rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5; return rng; }
static float frand(void) { return (xs() >> 8) / 16777216.f; }

#define AT(a, i, j) (a)[(j) * N + (i)]

/* Separable box blur (radius r cells), repeated `passes` times (~gaussian). */
static void blur(const float *src, float *dst, int r, int passes) {
	float *tmp = malloc(sizeof(float) * N * N), *cur = malloc(sizeof(float) * N * N);
	memcpy(cur, src, sizeof(float) * N * N);
	for (int p = 0; p < passes; p++) {
		for (int j = 0; j < N; j++) {
			double s = 0; int c = 0;
			for (int i = -r; i <= r; i++) { int ii = i < 0 ? 0 : i; s += AT(cur, ii, j); c++; }
			for (int i = 0; i < N; i++) {
				AT(tmp, i, j) = (float)(s / c);
				int a = i - r < 0 ? 0 : i - r, b = i + r + 1 >= N ? N - 1 : i + r + 1;
				s += AT(cur, b, j) - AT(cur, a, j);
			}
		}
		for (int i = 0; i < N; i++) {
			double s = 0; int c = 0;
			for (int j = -r; j <= r; j++) { int jj = j < 0 ? 0 : j; s += AT(tmp, i, jj); c++; }
			for (int j = 0; j < N; j++) {
				AT(cur, i, j) = (float)(s / c);
				int a = j - r < 0 ? 0 : j - r, b = j + r + 1 >= N ? N - 1 : j + r + 1;
				s += AT(tmp, i, b) - AT(tmp, i, a);
			}
		}
	}
	memcpy(dst, cur, sizeof(float) * N * N);
	free(tmp); free(cur);
}

/* bilinear height + gradient in cell units */
static void hgrad(const float *h, float x, float y, float *oh, float *gx, float *gy) {
	int i = (int)x, j = (int)y;
	float u = x - i, v = y - j;
	float a = AT(h, i, j), b = AT(h, i + 1, j), c = AT(h, i, j + 1), d = AT(h, i + 1, j + 1);
	*gx = (b - a) * (1 - v) + (d - c) * v;
	*gy = (c - a) * (1 - u) + (d - b) * u;
	*oh = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + d * u * v;
}

int main(int argc, char **argv) {
	if (argc < 4) { fprintf(stderr, "usage: erode base.bin height.bin fields.bin [--window SEED FLOWMED FLOWMAX]\n"); return 2; }
	int window = argc >= 10 && strcmp(argv[4], "--window") == 0;
	uint32_t wseed = window ? (uint32_t)strtoul(argv[5], NULL, 10) : 0u;
	float wmed = window ? strtof(argv[6], NULL) : 0.f, wmax = window ? strtof(argv[7], NULL) : 1.f;
	int wgox = window ? atoi(argv[8]) : 0, wgoz = window ? atoi(argv[9]) : 0;
	FILE *f = fopen(argv[1], "rb");
	if (!f) { perror(argv[1]); return 1; }
	int32_t n, nc; float cell, org;
	if (fread(&n, 4, 1, f) != 1 || fread(&cell, 4, 1, f) != 1 || fread(&org, 4, 1, f) != 1 || fread(&nc, 4, 1, f) != 1) return 1;
	N = n; CELL = cell; ORG = org;
	if (nc < C_N) { fprintf(stderr, "base has %d channels, need %d\n", nc, C_N); return 1; }
	for (int c = 0; c < C_N; c++) {
		ch[c] = malloc(sizeof(float) * N * N);
		if (fread(ch[c], sizeof(float), N * N, f) != (size_t)(N * N)) { fprintf(stderr, "short read\n"); return 1; }
	}
	fclose(f);
	size_t NN = (size_t)N * N;
	float *H = malloc(4 * NN), *keep = malloc(4 * NN), *emask = malloc(4 * NN);
	float *flow = calloc(NN, 4), *sed = calloc(NN, 4), *ero = calloc(NN, 4), *scree = calloc(NN, 4);

	/* ---- 1. protection masks ---- */
	for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) {
		size_t k = (size_t)j * N + i;
		float rd = ch[C_ROAD][k], hw = ch[C_ROADW][k] > 0.1f ? ch[C_ROADW][k] : 2.f;
		float road = 1.f - smooth(hw + 1.f, hw + 9.f, rd);
		float river = 1.f - smooth(1.5f, 10.f, ch[C_RIVER][k]);
		float p = fmaxf(fmaxf(road * 0.75f, river), fmaxf(ch[C_SETTLE][k] * 0.85f, fmaxf(ch[C_BRIDGE][k], ch[C_POND][k])));
		keep[k] = p;
		/* erosion strength: pilot only, none in water / near the protected layout */
		float wet = ch[C_RIVER][k] < 0.f || ch[C_POND][k] > 0.6f ? 1.f : 0.f;
		emask[k] = ch[C_PILOT][k] * (1.f - wet) * (1.f - 0.8f * fmaxf(ch[C_BRIDGE][k], river));
	}

	/* ---- 2. multi-scale relief (metres), replaces the old 64 m / 26 m hills inside the pilot ---- */
	for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) {
		size_t k = (size_t)j * N + i;
		float x = window ? (wgox + i) * CELL : ORG + i * CELL, z = window ? (wgoz + j) * CELL : ORG + j * CELL;
		float wx = x + vnoise(x / 40.f, z / 40.f, 11) * 12.f, wz = z + vnoise(x / 40.f + 7.3f, z / 40.f - 2.1f, 12) * 12.f;
		float r = vnoise(wx / 72.f, wz / 72.f, 21) * 1.7f + vnoise(wx / 34.f, wz / 34.f, 22) * 0.95f
			+ vnoise(wx / 15.f, wz / 15.f, 23) * 0.42f + vnoise(wx / 7.f, wz / 7.f, 24) * 0.17f
			+ vnoise(x / 3.f, z / 3.f, 25) * 0.06f;
		float rg = 1.f - fabsf(vnoise(wx / 26.f, wz / 26.f, 26)); /* ridged: sharp crests */
		r += (rg * rg - 0.45f) * 0.7f;
		float free = 1.f - 0.85f * keep[k];
		float pw = ch[C_PILOT][k];
		H[k] = ch[C_HFLAT][k] + r * free * pw + (ch[C_HOLD][k] - ch[C_HFLAT][k]) * (1.f - pw);
	}

	dbg("relief", H);
	/* ---- 3. hydraulic erosion (droplets), heights in cell units ---- */
	for (size_t k = 0; k < NN; k++) H[k] /= CELL;
	/* erosion floor: at most 1.4 m below the pre-erosion surface (droplets that die in the river would otherwise dig
	   bottomless pits on the banks) */
	float *Hmin = malloc(4 * NN), *H0 = malloc(4 * NN);
	memcpy(H0, H, 4 * NN);
	for (size_t k = 0; k < NN; k++) Hmin[k] = H[k] - 1.4f / CELL;
	const int R = 3; /* erosion brush radius (cells) */
	float bw[7][7]; float bsum = 0;
	for (int a = -R; a <= R; a++) for (int b = -R; b <= R; b++) {
		float w = fmaxf(0.f, R - sqrtf((float)(a * a + b * b)));
		bw[a + R][b + R] = w; bsum += w;
	}
	for (int a = 0; a < 7; a++) for (int b = 0; b < 7; b++) bw[a][b] /= bsum;
	const float inertia = 0.06f, capf = 5.f, mincap = 0.01f, erode = 0.35f, deposit = 0.3f, evap = 0.012f, grav = 4.f;
	int i0 = N, i1 = 0, j0 = N, j1 = 0;
	for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) if (ch[C_PILOT][(size_t)j * N + i] > 0.f) {
		if (i < i0) i0 = i; if (i > i1) i1 = i; if (j < j0) j0 = j; if (j > j1) j1 = j;
	}
	long drops = (long)(i1 - i0 + 1) * (j1 - j0 + 1) * 3;
	const int gox = window ? wgox : (int)lroundf(ORG / CELL), goz = window ? wgoz : gox; /* global index of column / row 0 */
	for (long d = 0; d < drops; d++) {
		float px, py;
		if (window) {
			long cellk = d / 3; int q = (int)(d % 3);
			int ci0 = i0 + (int)(cellk % (i1 - i0 + 1)), cj0 = j0 + (int)(cellk / (i1 - i0 + 1));
			px = ci0 + hash2(ci0 + gox, cj0 + goz, wseed * 3u + (uint32_t)q) / 4294967296.f;
			py = cj0 + hash2(cj0 + goz, ci0 + gox, wseed * 7u + (uint32_t)q + 101u) / 4294967296.f;
		} else {
			px = i0 + frand() * (i1 - i0); py = j0 + frand() * (j1 - j0);
		}
		float dx = 0, dy = 0, speed = 1, water = 1, s = 0;
		for (int life = 0; life < 90; life++) {
			int ci = (int)px, cj = (int)py;
			if (ci < 1 || cj < 1 || ci >= N - 2 || cj >= N - 2) break;
			size_t ck = (size_t)cj * N + ci;
			float u = px - ci, v = py - cj;
			float h, gx, gy;
			hgrad(H, px, py, &h, &gx, &gy);
			dx = dx * inertia - gx * (1 - inertia);
			dy = dy * inertia - gy * (1 - inertia);
			float l = sqrtf(dx * dx + dy * dy);
			if (l < 1e-6f) break;
			dx /= l; dy /= l;
			flow[ck] += water;
			float nx = px + dx, ny = py + dy;
			if (nx < 1 || ny < 1 || nx >= N - 2 || ny >= N - 2) break;
			size_t nk = (size_t)(int)ny * N + (int)nx;
			if (ch[C_RIVER][nk] < 0.f || ch[C_POND][nk] > 0.6f) break; /* reached open water: carried away */
			float nh, ngx, ngy;
			hgrad(H, nx, ny, &nh, &ngx, &ngy);
			float dh = nh - h;
			float cap = fmaxf(-dh * speed * water * capf, mincap);
			if (s > cap || dh > 0) {
				float amt = dh > 0 ? fminf(dh, s) : (s - cap) * deposit;
				s -= amt;
				AT(H, ci, cj) += amt * (1 - u) * (1 - v); AT(H, ci + 1, cj) += amt * u * (1 - v);
				AT(H, ci, cj + 1) += amt * (1 - u) * v; AT(H, ci + 1, cj + 1) += amt * u * v;
			} else {
				float amt = fminf((cap - s) * erode, -dh * 0.5f) * emask[ck];
				for (int a = -R; a <= R; a++) for (int b = -R; b <= R; b++) {
					int ii = ci + a, jj = cj + b;
					if (ii < 0 || jj < 0 || ii >= N || jj >= N) continue;
					float w = bw[a + R][b + R] * amt;
					if (w <= 0) continue;
					size_t kk = (size_t)jj * N + ii;
					float take = fminf(fminf(w, w * emask[kk] + 1e-9f), fmaxf(0.f, AT(H, ii, jj) - Hmin[kk]));
					AT(H, ii, jj) -= take;
					s += take;
				}
			}
			speed = fminf(sqrtf(fmaxf(0.f, speed * speed + -dh * grav)), 2.5f); /* capped: no runaway gullies */
			water *= 1 - evap;
			px = nx; py = ny;
		}
	}

	dbg("hydraulic", H);
	/* net change (m): sediment = net deposit, erosion = net removal (the gross sums count every droplet pass) */
	for (size_t k = 0; k < NN; k++) { float d = (H[k] - H0[k]) * CELL; sed[k] = d > 0 ? d : 0; ero[k] = d < 0 ? -d : 0; }
	memcpy(H0, H, 4 * NN);
	/* ---- 4. thermal erosion (talus): soil slopes settle to <= ~31 deg; cliffs creep debris (scree) ---- */
	float *dlt = malloc(4 * NN);
	static const int OX[8] = {1, -1, 0, 0, 1, 1, -1, -1}, OY[8] = {0, 0, 1, -1, 1, -1, 1, -1};
	for (int it = 0; it < 60; it++) {
		memset(dlt, 0, 4 * NN);
		for (int j = 1; j < N - 1; j++) for (int i = 1; i < N - 1; i++) {
			size_t k = (size_t)j * N + i;
			float pw = ch[C_PILOT][k];
			if (pw <= 0.f) continue;
			float talus = ch[C_CLIFF][k] > 0.25f ? 1.5f : 0.6f; /* tan(angle) * cell / cell (heights in cells) */
			float h = H[k], dmax = 0, dsum = 0; float dd[8];
			for (int q = 0; q < 8; q++) {
				float dist = q < 4 ? 1.f : 1.41421f;
				float x = h - AT(H, i + OX[q], j + OY[q]) - talus * dist;
				dd[q] = x > 0 ? x : 0; dsum += dd[q]; if (dd[q] > dmax) dmax = dd[q];
			}
			if (dsum <= 0) continue;
			float move = 0.25f * dmax * pw;
			dlt[k] -= move;
			for (int q = 0; q < 8; q++) if (dd[q] > 0) {
				size_t kk = (size_t)(j + OY[q]) * N + i + OX[q];
				dlt[kk] += move * dd[q] / dsum;
			}
		}
		for (size_t k = 0; k < NN; k++) H[k] += dlt[k];
	}
	free(dlt);
	dbg("thermal", H);
	for (size_t k = 0; k < NN; k++) { float d = (H[k] - H0[k]) * CELL; scree[k] = d > 0 ? d : 0; }
	for (size_t k = 0; k < NN; k++) H[k] *= CELL;

	/* light smoothing of droplet noise (single-cell pits) */
	float *Hs = malloc(4 * NN);
	blur(H, Hs, 1, 1);
	for (size_t k = 0; k < NN; k++) H[k] = lerpf(H[k], Hs[k], 0.5f);

	/* ---- 5. layout: soft platforms (roads, settlements), sunk road with earth ridges, protected water / bridge ---- */
	float *P8 = malloc(4 * NN), *P20 = malloc(4 * NN);
	blur(H, P8, 6, 2);   /* ~6 m: road platform */
	blur(H, P20, 10, 2); /* ~10 m: settlement platform */
	for (size_t k = 0; k < NN; k++) {
		float pw = ch[C_PILOT][k];
		float h = H[k];
		float st = ch[C_SETTLE][k];
		h = lerpf(h, P20[k], st);
		float rd = ch[C_ROAD][k], hw = ch[C_ROADW][k] > 0.1f ? ch[C_ROADW][k] : 2.f;
		if (rd < hw + 5.f) {
			float plat = lerpf(P8[k], P20[k], st);
			float sink = -0.15f * (1.f - smooth(hw * 0.55f, hw * 0.95f, rd));
			float t = (rd - hw * 1.12f) / (hw * 0.22f);
			float ridge = 0.07f * expf(-t * t);
			float b = 1.f - smooth(hw + 0.6f, hw + 4.5f, rd);
			h = lerpf(h, plat + sink + ridge, b);
		}
		/* water, banks, ponds, bridge: the analytic layout height (keeps the sim's water mask exactly) */
		float river = 1.f - smooth(2.f, 7.f, ch[C_RIVER][k]);
		float lock = fmaxf(fmaxf(river, ch[C_POND][k]), ch[C_BRIDGE][k]);
		float hl = ch[C_HOLD][k];
		if (ch[C_RIVER][k] < 0.f && ch[C_BRIDGE][k] < 0.01f) hl -= 0.3f * smooth(0.f, -1.6f, ch[C_RIVER][k]); /* carved bed */
		h = lerpf(h, hl, lock);
		H[k] = lerpf(ch[C_HOLD][k], h, pw);
	}

	/* ---- 6. fields ---- */
	float *flb = malloc(4 * NN), *conc = malloc(4 * NN), *moist = malloc(4 * NN);
	blur(flow, flb, 1, 1);
	float fmed = 0, fmax = 1;
	if (window) { fmed = wmed; fmax = wmax; } else
	{ /* median and 99.5th percentile of the pilot log flow: channels = the top of the distribution */
		int hist[1000] = {0}; long cnt = 0;
		for (size_t k = 0; k < NN; k++) if (ch[C_PILOT][k] > 0.5f) { int b = (int)(logf(1 + flb[k]) * 50); hist[b < 999 ? b : 999]++; cnt++; }
		long acc = 0; int got = 0;
		for (int b = 0; b < 1000; b++) {
			acc += hist[b];
			if (!got && acc > cnt * 0.5) { fmed = b / 50.f; got = 1; }
			if (acc > cnt * 0.995) { fmax = b / 50.f; break; }
		}
	}
	blur(H, Hs, 6, 2);
	for (size_t k = 0; k < NN; k++) {
		flb[k] = clampf((logf(1 + flb[k]) - fmed) / fmaxf(fmax - fmed, 0.1f), 0.f, 1.f);
		conc[k] = Hs[k] - H[k];
	}
	for (size_t k = 0; k < NN; k++) {
		float wp = 1.f - smooth(0.f, 14.f, ch[C_RIVER][k]);
		wp = fmaxf(wp, ch[C_POND][k] * 0.9f);
		moist[k] = clampf(0.34f + flb[k] * 0.42f + clampf(conc[k], -0.5f, 0.5f) * 0.45f + wp * 0.5f + fminf(sed[k], 0.4f) * 0.45f - fminf(ero[k], 0.6f) * 0.4f, 0.f, 1.f);
	}
	blur(moist, Hs, 2, 1);
	memcpy(moist, Hs, 4 * NN);

	/* ---- 7. write ---- */
	FILE *o = fopen(argv[2], "wb");
	fwrite(&n, 4, 1, o); fwrite(&cell, 4, 1, o); fwrite(&org, 4, 1, o); fwrite(H, 4, NN, o); fclose(o);
	o = fopen(argv[3], "wb");
	int32_t six = 6;
	fwrite(&n, 4, 1, o); fwrite(&cell, 4, 1, o); fwrite(&org, 4, 1, o); fwrite(&six, 4, 1, o);
	fwrite(flb, 4, NN, o); fwrite(sed, 4, NN, o); fwrite(ero, 4, NN, o); fwrite(scree, 4, NN, o); fwrite(conc, 4, NN, o); fwrite(moist, 4, NN, o);
	fclose(o);

	/* ---- stats (pilot, walkable) ---- */
	float mn = 1e9, mx = -1e9, smax = 0; long sb[5] = {0}; double dsum = 0; long dc = 0;
	for (int j = 1; j < N - 1; j++) for (int i = 1; i < N - 1; i++) {
		size_t k = (size_t)j * N + i;
		if (ch[C_PILOT][k] < 0.99f || ch[C_SOLID][k] > 0.5f) continue;
		float h = H[k]; if (h < mn) mn = h; if (h > mx) mx = h;
		float gx = (AT(H, i + 1, j) - AT(H, i - 1, j)) / (2 * CELL), gy = (AT(H, i, j + 1) - AT(H, i, j - 1)) / (2 * CELL);
		float s = sqrtf(gx * gx + gy * gy); if (s > smax) smax = s;
		sb[s < 0.02f ? 0 : s < 0.05f ? 1 : s < 0.1f ? 2 : s < 0.3f ? 3 : 4]++;
		dsum += fabsf(H[k] - ch[C_HOLD][k]); dc++;
	}
	if (!window) printf("FLOWNORM med %.3f max %.3f\n", fmed, fmax);
	printf("ERODE n=%d drops=%ld pilot walkable h %.2f..%.2f slope max %.2f bins <.02 %ld <.05 %ld <.1 %ld <.3 %ld >=.3 %ld mean|dh| %.2f\n",
		N, drops, mn, mx, smax, sb[0], sb[1], sb[2], sb[3], sb[4], dsum / (dc ? dc : 1));
	return 0;
}
