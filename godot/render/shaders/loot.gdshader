shader_type spatial;
// Ground loot (Aşama 23.6): generated limb model (assets/gen/models/loot_limb_<variant>.scn). Instance color = material
// tint (multiplied into COLOR); vertex alpha 0 marks the glow parts (rune band / core / crystals, ground halo):
// emission in the rarity color (INSTANCE_CUSTOM.rgb, strength .a; data/art/view.json loot), slow pulse.
#include "res://render/shaders/art_common.gdshaderinc"

varying vec3 v_wpos;
varying vec3 v_wnormal;
varying vec4 v_glow;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_glow = INSTANCE_CUSTOM;
}

void fragment() {
	float g = 1.0 - COLOR.a;
	vec3 c = art_grade(art_srgb_to_linear(COLOR.rgb), v_wpos, v_wnormal);
	ALBEDO = mix(c, vec3(0.02), g);
	float pulse = 0.75 + 0.25 * sin(TIME * 3.0 + v_wpos.x + v_wpos.z);
	EMISSION = v_glow.rgb * v_glow.a * g * pulse;
	RIM = 0.3;
	RIM_TINT = 0.5;
	ROUGHNESS = 0.85;
}
