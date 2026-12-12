// Shared art helpers (Aşama 23.5): grading of model colors toward the theme (desaturate, tint, grime, dust).
uniform float art_saturation = 0.55;
uniform vec3 art_tint : source_color = vec3(1.0);
uniform float art_brightness = 1.0;
uniform float art_grime = 0.35;
uniform vec3 art_dust : source_color = vec3(0.75, 0.68, 0.55);
uniform float art_dust_amount = 0.25;

float art_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float art_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(art_hash(i), art_hash(i + vec3(1, 0, 0)), f.x), mix(art_hash(i + vec3(0, 1, 0)), art_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(art_hash(i + vec3(0, 0, 1)), art_hash(i + vec3(1, 0, 1)), f.x), mix(art_hash(i + vec3(0, 1, 1)), art_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 art_srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// c: linear albedo; wpos / wnormal: world space.
vec3 art_grade(vec3 c, vec3 wpos, vec3 wnormal) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	// Aşama 27 accent: true reds / rust oranges (banner red, autumn leaves; green well below red) keep most of their
	// saturation and skip the cold tint, every other colour is graded down (wood, stone, skin stay muted).
	float mx = max(c.r, max(c.g, c.b));
	float chroma = (mx - min(c.r, min(c.g, c.b))) / max(mx, 1e-4);
	float accent = smoothstep(0.55, 0.8, chroma) * (1.0 - smoothstep(0.2, 0.38, c.g / max(c.r, 1e-4))) * step(c.b, c.r);
	c = mix(vec3(l), c, mix(art_saturation, 0.9, accent)) * mix(art_tint, vec3(1.0), accent);
	float n = art_noise(wpos * 1.7) * 0.6 + art_noise(wpos * 5.3) * 0.4;
	c *= mix(1.0, 0.55 + 0.45 * n, art_grime);
	float up = smoothstep(0.35, 0.95, wnormal.y);
	c = mix(c, art_dust, clamp(up * art_dust_amount * (0.6 + 0.8 * n), 0.0, 1.0) * (1.0 - accent));
	c *= art_brightness;
	// Aşama 29 light-albedo cap (docs/VISUAL_STANDARD.md: 0.55 sRGB, soft knee up to 0.62): bone, plaster, cloth
	// and pale stone stop blowing out under fire / point lights. Aşama 30.5+31 (AgX + moonlight, C2): knee 0.45 sRGB,
	// ceiling 0.52 (library bone 0.42, plaster 0.38): linear knee 0.171, ceiling 0.235.
	float lc = dot(c, vec3(0.2126, 0.7152, 0.0722));
	if (lc > 0.171) {
		float l2 = 0.171 + 0.064 * (1.0 - exp(-(lc - 0.171) / 0.064));
		c *= l2 / lc;
	}
	return c;
}

// Aşama 29 foreground occlusion: fragments between the camera and the golem (focus_pos, set by world_view.gd), within
// a screen circle around it, are dithered away (4x4 ordered pattern, soft edge) so trees / walls in front never hide
// it. occluder = false on the golem's own material.
global uniform vec3 focus_pos;
uniform bool occluder = true;
uniform float occlude_radius = 0.12; // fraction of the viewport height
uniform float occlude_amount = 0.75; // share of pixels removed at the centre

bool art_occluded(vec3 wpos, mat4 view, mat4 proj, vec2 frag, vec2 vp) {
	if (!occluder) {
		return false;
	}
	vec4 gv = view * vec4(focus_pos + vec3(0.0, 1.2, 0.0), 1.0);
	vec4 fv = view * vec4(wpos, 1.0);
	if (fv.z - gv.z < 1.2) {
		return false; // not in front of the golem
	}
	vec4 gc = proj * gv;
	vec2 gs = (gc.xy / gc.w * 0.5 + 0.5) * vp;
	vec2 fs = frag;
	float d = length(fs - gs) / vp.y;
	float k = (1.0 - smoothstep(occlude_radius * 0.6, occlude_radius, d)) * occlude_amount;
	ivec2 q = ivec2(mod(frag, 4.0));
	int idx = q.x + q.y * 4;
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return k > (bayer[idx] + 0.5) / 16.0;
}
