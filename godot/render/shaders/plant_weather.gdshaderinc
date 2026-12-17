// One stable burn pattern for each rooted plant, including ground tufts.
vec2 plant_weather(vec2 root) {
	float patch = sin(dot(root, vec2(0.32, 0.17))) * cos(dot(root, vec2(-0.11, 0.39)));
	vec3 p = fract(root.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	float wear = 0.5 + 0.38 * patch + 0.48 * (fract((p.x + p.y) * p.z) - 0.5);
	return vec2(smoothstep(0.53, 0.83, wear), 1.0 - smoothstep(0.12, 0.27, wear));
}

vec3 weathered_leaf(vec3 c, vec2 weather) {
	float l = dot(c, vec3(0.27, 0.62, 0.11));
	vec3 dry = l * mix(vec3(1.38, 0.88, 0.47), vec3(0.34, 0.30, 0.27), weather.x);
	return mix(dry, mix(c, l * vec3(0.84, 1.12, 0.53), 0.55), weather.y);
}
