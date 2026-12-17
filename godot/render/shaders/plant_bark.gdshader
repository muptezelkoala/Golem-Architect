shader_type spatial;
#include "res://render/shaders/plant_weather.gdshaderinc"
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 moss_color : source_color = vec3(0.15, 0.18, 0.10);
uniform float normal_strength = 1.15;
uniform bool use_normal = true;
uniform bool seam_blend = true;
uniform float gain = 3.0;
uniform bool bare = false;
varying vec3 v_wpos;
varying vec3 v_wnormal;
varying float v_height;

varying flat vec2 weather;

void vertex() {
	weather = plant_weather(MODEL_MATRIX[3].xz);
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_height = VERTEX.y;
}

vec4 wrap(sampler2D t, vec2 uv, vec2 seam) {
	vec4 a = texture(t, uv);
	if (seam_blend && seam.y > 0.0 && seam.x > 0.8) {
		a = mix(a, texture(t, uv - vec2(seam.y, 0.0)), smoothstep(0.8, 1.0, seam.x));
	}
	return a;
}

void fragment() {
	if (art_occluded(v_wpos, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
	vec3 c;
	vec3 orm;
	if (bare) {
		// Legacy bare trunks have no bark UVs or tangent basis. Project along both vertical planes.
		vec3 p = v_wpos * vec3(1.65, 0.85, 1.65);
		float side = smoothstep(0.2, 0.85, abs(v_wnormal.x));
		c = mix(texture(albedo_tex, p.xy).rgb, texture(albedo_tex, p.zy).rgb, side);
		c *= gain * vec3(0.88, 0.82, 0.76) * mix(0.55, 1.1, smoothstep(0.0, 0.6, v_height));
		orm = vec3(1.0, 0.92, 0.0);
	} else {
		c = wrap(albedo_tex, UV, UV2).rgb * COLOR.rgb * gain;
		orm = wrap(orm_tex, UV, UV2).rgb;
	}
	float moss = clamp((1.0 - COLOR.a) * (0.55 + 0.9 * dot(c, vec3(0.6))), 0.0, 1.0);
	float damp = 1.0 - smoothstep(0.0, 0.25, v_height);
	c = mix(c, moss_color * (0.7 + 0.5 * orm.r), moss);
	c *= mix(1.0, orm.r, 0.35);
	c = mix(c, vec3(dot(c, vec3(0.32, 0.48, 0.20))) * 0.31, weather.x);
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	if (use_normal && !bare) {
		NORMAL_MAP = wrap(normal_tex, UV, UV2).rgb;
		NORMAL_MAP_DEPTH = normal_strength * (1.0 - 0.5 * moss);
	}
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(orm.g - 0.08 * damp + 0.12 * moss, 0.5, 1.0);
	SPECULAR = 0.3;
}
