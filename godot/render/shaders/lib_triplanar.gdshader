shader_type spatial;
// Aşama 30.5+31: quick material fix for the old untextured vertex-colour blocks (ruin_block, rock_shard, ruin_column):
// CC0 library stone (assets/materials/<lib>/) in world-aligned triplanar at its physical size; the vertex colour only
// keeps its baked shading (luma ratio), not its flat white. Geometry is replaced in Aşama 33 (ASSET_AUDIT).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable;
uniform float tile_m = 1.7;
uniform float tint = 0.85;
varying vec3 v_wp;
varying vec3 v_wn;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 bw = pow(abs(v_wn), vec3(4.0));
	bw /= bw.x + bw.y + bw.z;
	vec2 px = v_wp.zy / tile_m;
	vec2 py = v_wp.xz / tile_m;
	vec2 pz = v_wp.xy / tile_m;
	vec3 a = texture(albedo_tex, px).rgb * bw.x + texture(albedo_tex, py).rgb * bw.y + texture(albedo_tex, pz).rgb * bw.z;
	vec3 o = texture(orm_tex, px).rgb * bw.x + texture(orm_tex, py).rgb * bw.y + texture(orm_tex, pz).rgb * bw.z;
	float vl = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = a * tint * clamp(vl / 0.75, 0.6, 1.1);
	ROUGHNESS = o.g;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
	vec3 tx = vec3(texture(normal_tex, px).xy * 2.0 - 1.0, 0.0);
	vec3 ty = vec3(texture(normal_tex, py).xy * 2.0 - 1.0, 0.0);
	vec3 tz = vec3(texture(normal_tex, pz).xy * 2.0 - 1.0, 0.0);
	vec3 N = v_wn;
	vec3 wx = vec3(tx.xy + N.zy, N.x).zyx;
	vec3 wy = vec3(ty.xy + N.xz, N.y).xzy;
	vec3 wz = vec3(tz.xy + N.xy, N.z);
	vec3 nw = normalize(wx * bw.x + wy * bw.y + wz * bw.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
