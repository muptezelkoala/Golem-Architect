// Pooled effect particles (Aşama 23.7, render/vfx.gd): GPU-animated, the CPU writes a MultiMesh slot only when a
// particle is born. Instance data (node transform = identity, so MODEL_MATRIX = instance transform):
//   MODEL_MATRIX[3].xyz start position · [0].xyz velocity · [1].xyz (gravity | decal flicker, drag, aspect)
//   [2].xyz (size at birth, size at death, mode) · COLOR tint (rgb, a = opacity) · INSTANCE_CUSTOM (birth, life,
//   atlas cell, rotation). Mode 0 billboard, 1 ground decal (flat), 2 velocity streak (sparks), 3 upright card.
// Dead / unborn slots collapse outside the clip volume (no fragments).
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float fx_time = 0.0;
// Scene light on the alpha (lit-looking) particles: smoke and dust in a dark scene stay dark.
uniform vec3 light_tint : source_color = vec3(1.0);

varying float v_fade;
// Soft particle edges (Aşama 23.9): fade where the card meets opaque geometry (depth texture; not for ground decals).
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float soft_dist = 0.45;
varying float v_soft;

float vfx_hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec3 vtx = VERTEX;
	mat4 model = MODEL_MATRIX;
	mat4 view = VIEW_MATRIX;
	mat4 proj = PROJECTION_MATRIX;
	mat4 inv_view = INV_VIEW_MATRIX;
	vec4 custom = INSTANCE_CUSTOM;
	vec3 p0 = model[3].xyz;
	vec3 vel = model[0].xyz;
	vec3 g = model[1].xyz;
	vec3 sz = model[2].xyz;
	float age = fx_time - custom.x;
	float life = max(custom.y, 0.001);
	float k = age / life;
	// A ring can contain expired holes. Skip their motion, trigonometry and projection.
	if (age < 0.0 || k >= 1.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
		v_fade = 0.0;
		v_soft = 0.0;
	} else {
		int mode = int(sz.z + 0.5);
		float drag = g.y;
		float d = drag > 0.001 ? (1.0 - exp(-drag * age)) / drag : age;
		vec3 wp = p0 + vel * d;
		if (mode != 1) {
			wp.y -= 0.5 * g.x * age * age;
		}
		float size = mix(sz.x, sz.y, k);
		float c = cos(custom.w);
		float s = sin(custom.w);
		vec2 q = vec2(vtx.x, vtx.y * max(g.z, 0.05)) * size;
		q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
		if (mode == 1) {
			// Lifted a little: the terrain under a wide decal is not flat (no depth bias on Mobile).
			wp += vec3(q.x, 0.18, q.y);
			POSITION = proj * view * vec4(wp, 1.0);
		} else if (mode == 3) {
			// Upright cards (flames): a little sideways sway growing with height = cheap heat shimmer (Aşama 23.9).
			float sway = sin(fx_time * 9.0 + p0.x * 5.0 + vtx.y * 3.0) * 0.06 * max(vtx.y + 0.5, 0.0) * size;
			wp += inv_view[0].xyz * (q.x + sway) + vec3(0.0, 1.0, 0.0) * q.y;
			POSITION = proj * view * vec4(wp, 1.0);
		} else if (mode == 2) {
			// Streak along the screen-space velocity (sparks), length grows with speed.
			vec3 vnow = vel * exp(-drag * age) - vec3(0.0, g.x * age, 0.0);
			vec4 a = view * vec4(wp, 1.0);
			vec2 dir = (view * vec4(vnow, 0.0)).xy;
			float sp = length(dir);
			dir = sp > 0.0001 ? dir / sp : vec2(0.0, 1.0);
			vec2 side = vec2(-dir.y, dir.x);
			a.xy += side * vtx.x * size * 0.35 + dir * vtx.y * size * (1.0 + sp * 0.08) * max(g.z, 0.05);
			POSITION = proj * a;
		} else {
			vec4 a = view * vec4(wp, 1.0);
			a.xy += q;
			POSITION = proj * a;
		}
		v_soft = mode == 1 ? 0.0 : 1.0;
		float cell = custom.z;
		UV = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + UV) * 0.25;
		float fade_in = min(life * 0.15, 0.25);
		v_fade = clamp(age / max(fade_in, 0.001), 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.0, k));
		if (mode == 1 && g.x > 0.0) {
			// Ground glow flicker (fire light decals).
			float t = fx_time * 7.0 + p0.x * 3.1 + p0.z * 1.7;
			v_fade *= 1.0 - g.x * (0.5 + 0.5 * sin(t) * sin(t * 1.73 + 1.3));
		}
	}
}

// 0..1 soft-edge factor for this fragment (1 = far from any surface behind it).
float vfx_soft(vec2 screen_uv, vec3 vertex_view, mat4 inv_proj) {
	if (v_soft < 0.5) {
		return 1.0;
	}
	float d = texture(depth_tex, screen_uv).r;
	vec4 v = inv_proj * vec4(screen_uv * 2.0 - 1.0, d, 1.0);
	float scene_z = -v.z / v.w;
	return clamp((scene_z + vertex_view.z) / soft_dist, 0.0, 1.0);
}
