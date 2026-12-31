shader_type canvas_item;
render_mode blend_add, unshaded;
// Vela romana: bolas que suben una a una y sueltan chispas sueltas, cada una con su propia caida.
#include "comun.gdshaderinc"
#include "estelas.gdshaderinc"
uniform float bolas = 12.0;
uniform float ritmo = 0.62;    // segundos entre disparos
uniform float speed = 120.0;
uniform float drag = 0.5;
uniform float grav = 26.0;
uniform float life = 3.0;
uniform float wind = 3.0;
uniform float cola = 1.0;      // largo de la estela
uniform bool explota = false;  // la bola desaparece de golpe; main.gd pone la explosion
uniform vec3 color_fijo = vec3(0.0);
varying vec3 v_col;
varying vec2 v_uv;
varying flat float v_raya;
varying vec2 v_m;
varying flat vec4 v_info;     // bola, metros de la cola, semiancho, vida

// main.gd usa la misma cuenta para el sonido.
float nace(float b) { return b * ritmo + 0.16 * sin(b * 12.9898 + seed); }

vec3 vel0(float b) {
	vec3 r = hash3(b, seed);
	float a = (r.x - 0.5) * 0.24;
	return vec3(sin(a), cos(a), (r.y - 0.5) * 0.1) * speed * (0.93 + 0.1 * r.z);
}
vec3 lugar(vec3 v, float s) {
	float e = (1.0 - exp(-drag * s)) / drag;
	return origin + v * e + vec3(wind, -grav / drag, 0.0) * (s - e);
}
vec3 tinte(float b) {
	// Sales metalicas reales: estroncio, bario, cobre, sodio, magnesio, litio.
	float q = floor(mod(b * 5.0 + seed, 6.0));
	if (q < 1.0) return vec3(1.0, 0.08, 0.05);
	if (q < 2.0) return vec3(0.12, 1.0, 0.20);
	if (q < 3.0) return vec3(1.0, 0.52, 0.14);
	if (q < 4.0) return vec3(0.16, 0.36, 1.0);
	if (q < 5.0) return vec3(0.85, 0.92, 1.0);
	return vec3(1.0, 0.14, 0.40);
}

void vertex() {
	float id = VERTEX.x;
	v_uv = UV;
	v_raya = 0.0;
	v_m = vec2(0.0);
	v_info = vec4(0.0);
	v_col = vec3(0.0);
	vec2 o = vec2(-100.0);
	float ppm = px_per_m(0.0);
	float b = mod(id, bolas);
	float s = t - nace(b);
	vec3 v = vel0(b);
	vec3 r0 = hash3(b, seed);
	float li = life * (0.9 + 0.12 * r0.y);
	vec3 hue = dot(color_fijo, color_fijo) > 0.0 ? color_fijo : tinte(b);
	float vivo = s > 0.0 ? smoothstep(0.0, 0.05, s) * (explota ? step(s / li, 0.93) : 1.0 - smoothstep(0.86, 1.0, s / li)) : 0.0;

	if (id < bolas * 2.0) {
		if (vivo > 0.002) {
			float f = hash3(b + 90.0, floor(t * 30.0)).x;
			vec2 p = project(lugar(v, s));
			if (id < bolas) {
				o = p + UV * max(ppm * 1.4, 1.9) * 2.4;
				v_col = hue * 15.0 * vivo * (0.88 + 0.24 * f);
			} else {
				// Rastro luminoso continuo, como lo capta el ojo: ancho en la bola y afilado atras.
				vec2 q = project(lugar(v, max(0.0, s - 0.34 * sqrt(cola))));
				vec2 d = p - q;
				float l = max(length(d), 0.001);
				d /= l;
				v_raya = 1.0;
				float w = max(1.9, 1.8 / ppm);
				o = mix(q, p, UV.x * 0.5 + 0.5) + vec2(-d.y, d.x) * UV.y * w * ppm;
				float largo = l / ppm;
				v_m = vec2(length(v) * (1.0 - exp(-drag * s)) / drag - (0.5 - UV.x * 0.5) * largo, UV.y * w);
				v_info = vec4(b, largo, w, 0.0);
				v_col = hue * vivo;
			}
		}
	} else {
		vec3 r = hash3(id, seed + 31.0);
		vec3 q = hash3(id + 4000.0, seed + 31.0);
		float te = r.x * li * (explota ? 0.93 : 0.97);          // instante en que la bola suelto esta chispa
		float a = s - te;
		float dura = (0.18 + 1.15 * r.y * r.y) * cola;
		if (a > 0.0 && a < dura) {
			vec3 vb = v * exp(-drag * te) + vec3(wind, -grav / drag, 0.0) * (1.0 - exp(-drag * te));
			vec3 p = lugar(v, te) + vb * 0.22 * (1.0 - exp(-4.0 * a)) / 4.0
				+ rand_dir(q) * 15.0 * sqrt(r.z) * (1.0 - exp(-2.0 * a)) / 2.0 + vec3(wind * 0.5, -7.0 * a, 0.0) * a;
			float c = a / dura;
			float w = ppm * mix(0.36, 0.16, c);
			float wm = max(w, 0.62);
			o = project(p) + UV * wm * 2.4;
			vec3 k = mix(vec3(1.0, 0.80, 0.50), vec3(1.0, 0.26, 0.045), smoothstep(0.0, 0.7, c));
			k = mix(k, hue, 0.22 * (1.0 - c));
			float tw = 0.55 + 0.9 * hash3(id, floor(t * 22.0)).y;
			v_col = k * (1.0 - c) * (1.0 - c) * (1.0 + 4.5 * q.y * q.y) * tw * min(1.0, w * w / (wm * wm) + 0.15);
		}
	}
	VERTEX = o;
}

void fragment() {
	float g;
	if (v_raya > 0.5) {
		float x = v_uv.x * 0.5 + 0.5;
		float edad = (1.0 - x) * 0.6;
		vec3 oro = mix(vec3(1.0, 0.70, 0.32), vec3(1.0, 0.30, 0.05), 1.0 - x);
		float brillo = max(v_col.r, max(v_col.g, v_col.b));
		vec3 c = estela(v_m, mix(v_col, oro * brillo, 0.35 * (1.0 - x)) * 5.5, mix(v_col, oro * brillo, 0.75) * 7.0, vec3(edad + 0.12, 0.42, 1.0), v_info.x, 0.24);
		COLOR = vec4(c * x * x * smoothstep(1.0, 0.94, x), 1.0);
		g = -1.0;
	} else {
		g = max(0.0, exp(-dot(v_uv, v_uv) * 5.0) - 0.0068);
	}
	if (g >= 0.0) COLOR = vec4(v_col * g, 1.0);
}
