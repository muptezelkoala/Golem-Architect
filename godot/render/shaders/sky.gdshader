shader_type sky;
// Sky (Aşama 23.8, day-night): gradient (top / horizon / below), sun or moon disc around LIGHT0 (the one
// DirectionalLight), stars at night, a cheap cloud layer (value noise on the dome, offset moved by DayNight, no
// TIME: the sky only changes when DayNight updates its uniforms). Background only (ambient = colour, no radiance
// reflections); the isometric camera sees it at the map edge.

uniform vec3 top_color : source_color = vec3(0.03, 0.04, 0.08);
uniform vec3 horizon_color : source_color = vec3(0.1, 0.13, 0.2);
uniform vec3 cloud_color : source_color = vec3(0.2, 0.22, 0.27);
uniform float stars = 1.0;
uniform float clouds = 0.4;
uniform vec2 cloud_offset = vec2(0.0);
uniform float moon = 1.0;
uniform vec3 disc_color : source_color = vec3(1.0);

float sky_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float sky_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sky_hash(i), sky_hash(i + vec2(1.0, 0.0)), f.x), mix(sky_hash(i + vec2(0.0, 1.0)), sky_hash(i + vec2(1.0)), f.x), f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	vec3 c = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.45));
	if (up < 0.0) {
		c = mix(horizon_color, horizon_color * 0.45, clamp(-up * 4.0, 0.0, 1.0));
	}
	if (up > 0.0 && stars > 0.0) {
		vec2 sp = floor(d.xz / (up + 0.3) * 220.0);
		float s = step(0.9965, sky_hash(sp)) * (0.5 + 0.5 * sky_hash(sp + 7.0));
		c += vec3(0.85, 0.9, 1.0) * s * stars * smoothstep(0.0, 0.25, up);
	}
	// Sun / moon disc + halo (LIGHT0 = the active DirectionalLight).
	if (LIGHT0_ENABLED) {
		float a = distance(d, LIGHT0_DIRECTION);
		float size = mix(0.035, 0.028, moon);
		float disc = 1.0 - smoothstep(size * 0.8, size, a);
		vec3 dc = disc_color * mix(6.0, 2.2, moon);
		if (moon > 0.5) {
			// Moon craters: darker blotches inside the disc.
			disc *= 0.75 + 0.25 * sky_noise(d.xz * 160.0);
		}
		c = mix(c, dc, disc);
		c += disc_color * exp(-a * mix(9.0, 16.0, moon)) * mix(0.35, 0.12, moon);
	}
	if (up > 0.0 && clouds > 0.0) {
		vec2 cp = d.xz / (up + 0.12) * 1.6 + cloud_offset;
		float n = sky_noise(cp) * 0.6 + sky_noise(cp * 2.3 + 3.1) * 0.3 + sky_noise(cp * 5.1) * 0.1;
		float cov = smoothstep(1.0 - clouds, 1.0 - clouds + 0.25, n) * smoothstep(0.0, 0.2, up);
		c = mix(c, cloud_color, cov * 0.85);
	}
	COLOR = c;
}
