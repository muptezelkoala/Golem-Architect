// PBR family material (Aşama 28; tools/art/blender -> assets/gen/pbr): one material per family (stone_brick, wood,
// metal, rock, props_trim, golem...). Textures: albedo (sRGB), tangent normal (OpenGL, imported as normal map), ORM
// (R ambient occlusion, G roughness, B metallic). Real UVs (tileable families repeat; the golem has its own baked
// atlas). Vertex colour (linear): rgb = per-part tone * baked vertex AO, alpha = 1 - moss. art_grade keeps the
// models in the world's palette (dark fantasy: limited saturation, cold tint). Matte stone: no rim, no emission
// except the golem's short neutral hit flash.
#include "res://render/shaders/art_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform bool use_normal = true;
uniform float normal_strength = 1.0;
uniform float rough_mul = 1.0;
uniform float rough_add = 0.0;
uniform float metal_mul = 1.0;
uniform float ao_albedo = 0.6;
uniform float specular = 0.35;
uniform vec3 moss_color : source_color = vec3(0.16, 0.19, 0.12);
#ifdef ART_OCCLUDE
uniform float window_gain = 1.0;
#endif
uniform vec3 glow_color = vec3(0.0);
uniform bool sway = false;
uniform float flash = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnormal;

void vertex() {
	if (sway) {
		float w = clamp((VERTEX.x - 0.08) / 1.15, 0.0, 1.0) * (1.0 - smoothstep(3.2, 3.42, VERTEX.y));
		float ph = TIME * 2.1 + (MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.37 + VERTEX.y * 1.7;
		VERTEX.z += sin(ph) * 0.17 * w;
		VERTEX.x -= (1.0 - cos(ph)) * 0.04 * w;
	}
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
#ifdef ART_OCCLUDE
	if (art_occluded(v_wpos, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
#endif
	vec2 uv = UV * uv_scale;
	vec3 c = texture(albedo_tex, uv).rgb * COLOR.rgb;
	vec3 orm = texture(orm_tex, uv).rgb;
	// Moss (vertex alpha): soft patches broken by the texture's own luminance, rougher and flatter than the stone.
	float moss = clamp((1.0 - COLOR.a) * (0.6 + 0.8 * dot(c, vec3(0.6))) , 0.0, 1.0);
	c = mix(c, moss_color * (0.75 + 0.5 * orm.r), moss);
	c *= mix(1.0, orm.r, ao_albedo);
	ALBEDO = art_grade(c, v_wpos, v_wnormal);
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength * (1.0 - moss * 0.6);
	}
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(orm.g * rough_mul + rough_add + moss * 0.2, 0.0, 1.0);
	METALLIC = orm.b * metal_mul;
	SPECULAR = specular;
	EMISSION = glow_color * COLOR.rgb;
#ifdef ART_OCCLUDE
	EMISSION *= window_gain;
#endif
	if (flash > 0.0) {
		// Aşama 29 (VISUAL_STANDARD flash rule): neutral, light, edge-weighted; no colour shift of the albedo.
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		EMISSION = vec3(0.5, 0.52, 0.55) * flash * (0.1 + 0.9 * fr) * 0.2;
	}
}
