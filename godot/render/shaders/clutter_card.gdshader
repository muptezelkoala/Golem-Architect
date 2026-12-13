shader_type spatial;
render_mode cull_disabled;
// Ground clutter cards (Aşama 29, render/ground_clutter.gd): dry grass tufts / weeds (crossed vertical cards, up
// normal so they shade like the ground under them) and rotten-leaf clumps / twigs (flat cards), alpha-tested atlas
// (tools/art/blender/ground.py ground_clutter.png), COLOR = tint x baked base AO. Thinned with the distance to the
// golem (focus_pos, per-piece XZ anchor in UV2).

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float brightness = 1.0;
uniform float fade_near = 16.0;
uniform float fade_far = 26.0;

global uniform vec3 focus_pos;
varying float v_var;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float keep = 1.0 - smoothstep(fade_near, fade_far, length(UV2 - focus_pos.xz));
	float hsh = fract(sin(dot(UV2, vec2(12.9898, 78.233))) * 43758.5453);
	v_var = fract(hsh * 7.13);
	POSITION = hsh < keep ? PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	// Aşama 31.1: per tuft value / saturation spread (no uniform yellow dots; ref1: dark, varied ground cover)
	vec3 c = t.rgb * COLOR.rgb * brightness * mix(0.62, 1.0, v_var);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(l), c, mix(0.55, 0.9, fract(v_var * 3.7)));
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	// both faces shade with the ground normal (the vertex normal is up / the ground normal; back faces would flip it)
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
