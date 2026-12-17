shader_type spatial;
#include "res://render/shaders/art_common.gdshaderinc"
// UV in two-metre repeats. UV2 on deck faces measures metres from the
// longitudinal beam and the fractional width across this individual board.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal = true;
uniform float rough_add = 0.0;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = normalize((MODEL_MATRIX * vec4(NORMAL,0.)).xyz);
}

void fragment() {
	vec3 base = texture(albedo_tex,UV).rgb * COLOR.rgb;
	vec3 orm = texture(orm_tex,UV).rgb;
	float occ = orm.r;
	float damp = 0.;
	float wear = 0.;
	if (UV2.y > -1.) {
		float beam = abs(UV2.x);
		float board = UV2.y>2. ? fract(UV2.y)-.5 : UV2.y;
		float edge = abs(board);
		if (UV2.y>2.) {
			base *= 1.-.71*smoothstep(.427,.49,edge);
		}
		// Moisture near the ends. The dark dowel head lies over the stringer.
		damp = smoothstep(-.48,.20,beam-1.0) * .68;
		float rim = smoothstep(.35,.5,edge);
		float d = length(vec2((beam-1.0)*1.7,board*.28));
		float dowel = 1.-smoothstep(.013,.026,d);
		float seat = 1.-smoothstep(.015,.062,d);
		occ *= 1.-.33*rim-.25*seat;
		base *= 1.-.82*dowel-.27*damp;
		wear = (1.-smoothstep(.0,.86,beam))*smoothstep(.32,.49,edge);
		base += vec3(.014,.011,.008)*wear;
	}
	ALBEDO = art_grade(base*mix(1.,occ,.77),world,face);
	if (use_normal) { NORMAL_MAP = texture(normal_tex,UV).rgb; }
	NORMAL_MAP_DEPTH = 1.18;
	AO = occ;
	AO_LIGHT_AFFECT = .25;
	ROUGHNESS = clamp(orm.g+rough_add-.19*damp-.05*wear,.34,.96);
	SPECULAR = .29;
}
