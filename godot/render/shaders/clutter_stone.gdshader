shader_type spatial;
render_mode cull_back;
// Ground clutter stones (Aşama 29, render/ground_clutter.gd): faceted low-poly pebbles / stones, world triplanar rock
// texture (top + dominant side), COLOR = tint x baked contact AO. Thinned with the distance to the golem
// (focus_pos, per-piece XZ anchor in UV2): pieces collapse to a point outside the view.

uniform sampler2D rock_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 0.8;
uniform float brightness = 0.5;
uniform float fade_near = 16.0;
uniform float fade_far = 26.0;

global uniform vec3 focus_pos;

varying vec3 v_wpos;
varying vec3 v_wn;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float keep = 1.0 - smoothstep(fade_near, fade_far, length(UV2 - focus_pos.xz));
	float hsh = fract(sin(dot(UV2, vec2(12.9898, 78.233))) * 43758.5453);
	POSITION = hsh < keep ? PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	vec3 n = abs(v_wn);
	vec3 top = texture(rock_alb, v_wpos.xz / tile_m).rgb;
	vec3 side = n.x > n.z ? texture(rock_alb, v_wpos.zy / tile_m).rgb : texture(rock_alb, v_wpos.xy / tile_m).rgb;
	vec3 r = mix(side, top, smoothstep(0.5, 0.8, n.y));
	ALBEDO = r * COLOR.rgb * brightness;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
