shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Hilo de humo que deja una estrella: una sola cinta fina por hilo, para que el telefono no lo note.
#include "comun.gdshaderinc"
#include "vuelo.gdshaderinc"
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float hilos = 30.0;
uniform float dura = 5.0;
uniform float density = 0.1;
uniform vec3 light = vec3(0.0);
varying vec2 v_uv;
varying float v_a;
varying flat float v_id;

vec3 humo(vec3 v0, float te, float id, vec3 h) {
	float edad = t - te;
	vec3 gira = sin(te * vec3(7.0, 5.0, 6.0) + h * 6.2831853 + edad * 0.4);
	return pos_at(v0, te, id) + vec3(wind * 1.1, -0.6, 0.0) * edad + gira * 1.8 * (1.0 - exp(-edad * 0.7));
}
void vertex() {
	float seg = VERTEX.y;
	vec2 o = vec2(-100.0);
	v_a = 0.0;
	v_id = VERTEX.x;
	v_uv = vec2(0.0);
	if (seg > -0.5) {
		float id = floor((VERTEX.x + 0.5) / hilos * n);
		float gid = kind == 5 ? floor(id / 4.0) : id;
		vec3 r = hash3(gid, seed);
		vec3 h = hash3(id + 400.0, seed + 9.0);
		vec2 mal = defecto(gid);
		float li = duracion(r) * mal.y * 0.9;
		float te = seg * min(t, li);
		float edad = t - te;
		vec3 v0 = vel(id, r);
		vec3 p = humo(v0, te, id, h);
		vec2 a = project(p);
		vec2 e = project(humo(v0, te + 0.03, id, h)) - a;
		float l = length(e);
		e = l > 0.0001 ? e / l : vec2(0.0, 1.0);
		float w = (0.5 + 2.4 * (1.0 - exp(-edad * 0.8)) + 0.35 * edad) * px_per_m(p.z);
		float wm = max(w, 1.0);
		o = a + vec2(-e.y, e.x) * UV.y * wm * 1.7;
		v_uv = vec2(te, UV.y * 1.7);
		v_a = density * mal.x * (0.45 + 0.9 * h.x) * min(1.0, w / wm) * smoothstep(0.0, 0.3, edad) * exp(-edad / 2.4)
			* smoothstep(0.02, 0.3, te) * (1.0 - smoothstep(dura * 0.55, dura, t));
	}
	VERTEX = o;
}
void fragment() {
	float n1 = texture(noise_tex, vec2(v_uv.x * 0.45 + v_id * 0.173, v_uv.y * 0.07 + v_id * 0.311 + t * 0.01)).r;
	float a = v_a * max(0.0, exp(-v_uv.y * v_uv.y * 1.6) - 0.01) * smoothstep(0.22, 0.75, n1);
	COLOR = vec4((vec3(0.006, 0.007, 0.010) + light) * a, a);
}
