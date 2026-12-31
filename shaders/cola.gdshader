shader_type canvas_item;
render_mode blend_add, unshaded;
// Cola del cohete: cinta 0, humo que se enciende con la brasa; las demas, hilos de fuego con polvo.
#include "comun.gdshaderinc"
#include "subida.gdshaderinc"
#include "estelas.gdshaderinc"
uniform float power = 1.0;
varying vec2 v_m;
varying vec3 v_c1;
varying vec3 v_c2;
varying vec3 v_k;
varying flat float v_id;

vec3 punto(float id, vec3 r, float s) {
	float e = t - s;
	return path(s) + vec3((r.x - 0.5) * (0.4 + 1.6 * e) + sin(s * 11.0 + r.y * 6.0) * 0.35 * e + 1.5 * e, -4.0 * e * e / (1.0 + e), 0.0);
}
void vertex() {
	v_id = VERTEX.x;
	vec3 r = hash3(v_id + 40.0, seed);
	float cabeza = min(t, rise);
	float s = cabeza - UV.x * min(cabeza, v_id < 0.5 ? 1.5 : 0.95);
	float e = t - s;
	float vive = exp(-max(0.0, t - rise) * 3.5) * mix(1.0, 0.45, min(1.0, t / rise)) * power;
	vec3 p = punto(v_id, r, s);
	vec2 a = project(p);
	vec2 d = project(punto(v_id, r, s + 0.02)) - a;
	float l = length(d);
	d = l > 0.0001 ? d / l : vec2(0.0, -1.0);
	float w = v_id < 0.5 ? 1.0 + 2.6 * e : 0.55 + 1.3 * e;
	w = max(w, 1.8 / ppm());
	v_m = vec2(p.y, UV.y * w);
	v_k = vec3(e, 0.34, 1.0);
	vec3 oro = mix(vec3(1.0, 0.74, 0.36), vec3(1.0, 0.28, 0.04), smoothstep(0.0, 0.7, e));
	float fin = 1.0 - UV.x * UV.x;
	v_c1 = v_id < 0.5 ? vec3(1.0, 0.58, 0.32) * 0.10 * exp(-e * 1.3) * fin * vive : oro * 3.4 * exp(-e * 3.2) * fin * vive;
	v_c2 = oro * 5.5 * exp(-e * 1.7) * fin * vive;
	VERTEX = a + vec2(-d.y, d.x) * UV.y * w * px_per_m(p.z);
	if (cabeza < 0.03) VERTEX = vec2(-100.0);
}
void fragment() {
	if (v_id < 0.5) {
		float w = 1.0 + 2.6 * v_k.x;
		float y = v_m.y / w;
		float n1 = texture(ruido, vec2(v_m.x * 0.021, v_m.y * 0.03 + seed * 0.013)).r;
		COLOR = vec4(v_c1 * (1.0 - y * y) * smoothstep(0.32, 0.72, n1 + 0.10 * (1.0 - abs(y))) * 1.6, 1.0);
	} else {
		COLOR = vec4(estela(v_m, v_c1, v_c2, v_k, v_id, 0.16), 1.0);
	}
}
