shader_type canvas_item;
render_mode blend_add, unshaded;
// Cada chispa se calcula con una formula exacta (gravedad + aire + viento) en la GPU:
// la CPU solo envia el tiempo, por eso caben miles sin coste.
#include "comun.gdshaderinc"

uniform int kind = 0;
// 0 esfera, 1 anillo, 2 corazon, 3 palmera, 4 crepitar, 5 cruceta, 6 estrella, 7 carita,
// 8 mariposa, 9 espiral, 10 fuente, 12 medusa, 14 dibujo por puntos
uniform float n = 300.0;
uniform float speed = 180.0;
uniform float drag = 2.2;
uniform float grav = 9.8;
uniform float life = 2.2;
uniform float trail = 0.3;     // segundos de estela
uniform float width = 0.7;     // metros
uniform float glitter = 0.0;   // 0 estela lisa, 1 polvo de oro
uniform float strobe = 0.0;
uniform float spread = 0.06;   // irregularidad de velocidad
uniform float power = 6.0;
uniform float trail_power = 1.0;
uniform vec3 col_a = vec3(1.0);
uniform vec3 col_b = vec3(1.0);
uniform vec3 col_core = vec3(1.0);
uniform float core = 0.0;      // fraccion de chispas en el corazon de la flor
uniform float core_speed = 0.42;
uniform float emite = 0.0;     // segundos soltando chispas (0 = todas de golpe)
uniform float parte = 0.9;     // cruceta: segundo en que se divide
uniform float remolino = 0.0;  // metros de vaiven, como abejas
uniform float barrido = 0.0;   // el cambio de color recorre la esfera
uniform float cono = 0.2;
uniform sampler2D puntos : filter_nearest, repeat_disable;   // fila 0 posicion, fila 1 color propio
uniform float wind = 3.0;
uniform float turbio = 1.0;     // desorden del aire (casi 0 en las figuras)
uniform float sueltas = 0.0;    // chispas desprendidas por estrella
uniform mat3 rot = mat3(1.0);

varying vec3 v_col;
varying vec2 v_uv;
varying float v_te;
varying flat float v_id;
varying flat float v_tipo;     // 0 estela, 1 estrella, 2 chispa suelta
varying flat float v_largo;    // medio trazo de la estrella, en anchos

vec3 start_vel(float id, vec3 r) {
	bool is_core = id < core * n;
	vec3 d;
	float s = 1.0 + (r.z - 0.5) * 2.0 * spread;
	if (is_core) {
		d = rand_dir(r) ;
		s *= core_speed;
	} else if (kind == 1) {
		float a = (id + r.x * 0.6) / (n * (1.0 - core)) * 6.2831853;
		d = vec3(cos(a), sin(a), (r.y - 0.5) * 0.05);
	} else if (kind == 2) {
		float a = (id + r.x * 0.5) / n * 6.2831853;
		float sa = sin(a);
		d = vec3(16.0 * sa * sa * sa, 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a), 0.0) / 15.0;
		d.z = (r.y - 0.5) * 0.08;
		return d * speed * s;
	} else if (kind == 3) {
		float b = floor(id / n * 15.0);
		vec3 rb = hash3(b + 3000.0, seed);
		float a = b * 2.39996323 + rb.x * 0.5;
		float el = asin(clamp(mix(-0.3, 1.0, (b + rb.y) / 15.0), -1.0, 1.0));
		d = vec3(cos(a) * cos(el), sin(el), sin(a) * cos(el)) + (r - 0.5) * 0.13;
		return d * speed * (0.8 + 0.25 * rb.z) * mix(0.72, 1.05, r.z);
	} else if (kind == 5) {
		float p = floor(id / 4.0);
		float z = 1.0 - 2.0 * (p + 0.5) / (n / 4.0);
		float a = p * 2.39996323;
		d = normalize(vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(a), sin(a)), z) + (r - 0.5) * 0.2);
	} else if (kind == 6) {
		float a = (id + r.x * 0.4) / n * 10.0;
		float i = floor(a);
		float a0 = i * 0.62831853 + 1.5707963;
		float a1 = a0 + 0.62831853;
		bool par = mod(i, 2.0) < 0.5;
		d = vec3(mix(vec2(cos(a0), sin(a0)) * (par ? 1.0 : 0.42), vec2(cos(a1), sin(a1)) * (par ? 0.42 : 1.0), fract(a)), (r.y - 0.5) * 0.08);
		return d * speed * s;
	} else if (kind == 7) {
		float u = id / n;
		vec2 q;
		if (u < 0.55) { float a = u / 0.55 * 6.2831853; q = vec2(cos(a), sin(a)); }
		else if (u < 0.71) { float a = r.x * 6.2831853; q = vec2(cos(a), sin(a) * 1.5) * 0.09 + vec2(u < 0.63 ? -0.36 : 0.36, 0.3); }
		else { float a = mix(3.6, 5.82, (u - 0.71) / 0.29); q = vec2(cos(a), sin(a)) * 0.6; }
		return vec3(q, (r.y - 0.5) * 0.06) * speed * s;
	} else if (kind == 8) {
		float a = (id + r.x * 0.4) / n * 6.2831853;
		float q = exp(cos(a)) - 2.0 * cos(4.0 * a) - pow(abs(sin(a / 12.0)), 5.0);
		return vec3(sin(a) * q, cos(a) * q - 0.6, (r.y - 0.5) * 0.2) / 3.4 * speed * s;
	} else if (kind == 9) {
		float u = sqrt((id + 0.5) / n);
		float a = u * 6.2831853 * 2.6;
		d = vec3(cos(a) * u, sin(a) * u, (r.y - 0.5) * 0.05);
	} else if (kind == 10) {
		float a = r.x * 6.2831853;
		float k = sqrt(r.y) * cono;
		return normalize(vec3(cos(a) * k, 1.0, sin(a) * k)) * speed * s;
	} else if (kind == 14) {
		return vec3(texelFetch(puntos, ivec2(int(id), 0), 0).rg + (r.xy - 0.5) * 0.02, (r.z - 0.5) * 0.06) * speed;
	} else if (kind == 12) {
		if (id / n > 0.72) return vec3((floor(r.x * 5.0) - 2.0) * 0.19 + (r.z - 0.5) * 0.06, -0.25 - 0.95 * r.y, 0.0) * speed;
		float a = r.x * 6.2831853;
		float z = r.y;
		return vec3(sqrt(1.0 - z * z) * cos(a), z * 0.85, sqrt(1.0 - z * z) * sin(a)) * speed * s;
	} else {
		float outer = n * (1.0 - core);
		float z = 1.0 - 2.0 * (id - core * n + 0.5) / outer;
		float a = id * 2.39996323;
		d = normalize(vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(a), sin(a)), z) + (r - 0.5) * 0.16);
	}
	return rot * d * speed * s;
}

vec3 pos_at(vec3 v0, float tt, float id) {
	vec3 extra = vec3(0.0);
	if (kind == 5 && tt > parte) {
		vec3 e1 = normalize(cross(v0, vec3(0.31, 0.92, 0.23)));
		vec3 e2 = normalize(cross(v0, e1));
		float c = mod(id, 4.0);
		vec3 w = c < 0.5 ? e1 : (c < 1.5 ? -e1 : (c < 2.5 ? e2 : -e2));
		extra = w * speed * 0.32 * (1.0 - exp(-drag * (tt - parte))) / drag;
	}
	if (remolino > 0.0 && tt > 0.0) {
		// Vuelo con propulsion propia: rumbo amplio + virajes + sacacorchos, distinto en cada una.
		vec3 a = hash3(id + 60.0, seed);
		vec3 b = hash3(id + 61.0, seed + 7.0);
		vec3 c = hash3(id + 62.0, seed + 13.0);
		vec3 f1 = a * 6.2831853;
		vec3 f2 = b * 6.2831853;
		vec3 w1 = 1.1 + 1.5 * b.yzx;
		vec3 w2 = 3.2 + 3.4 * c;
		float w3 = 10.0 + 9.0 * a.y;
		float g = w3 * tt + f1.x;
		vec3 p = 1.0 * (sin(w1 * tt + f1) - sin(f1)) + 0.34 * (sin(w2 * tt + f2) - sin(f2));
		p += 0.085 * (0.3 + c.x) * vec3(cos(g) - cos(f1.x), sin(g) - sin(f1.x), 0.0);
		extra += p * remolino * (0.55 + 0.9 * c.y) * smoothstep(0.0, 0.7, tt);
	}
	// Ninguna estrella pesa ni frena igual, y el aire las va descolocando.
	vec3 h = hash3((kind == 5 ? floor(id / 4.0) : id) + 77.0, seed);
	float dr = drag * (1.0 + (h.x - 0.5) * 0.22 * turbio);
	float tp = max(tt, 0.0);
	extra += turbio * 1.4 * tp * (sin(vec3(0.75, 0.55, 0.65) * tp + h * 6.2831853) - sin(h * 6.2831853));
	float e = (1.0 - exp(-dr * tt)) / dr;
	return origin + extra + v0 * e + vec3(wind, -grav / dr, 0.0) * (tt - e);
}

float duracion(vec3 r) { return life * mix(1.0, 0.78 + 0.38 * r.y, 0.4 + 0.6 * turbio); }

void vertex() {
	float id = VERTEX.x;
	float seg = VERTEX.y;      // <0: punto luminoso; 0..1: a lo largo de la estela
	vec2 corner = UV;
	v_id = id;
	v_uv = corner;
	v_te = t;
	v_tipo = seg < -1.5 ? 2.0 : (seg < 0.0 ? 1.0 : 0.0);
	v_largo = 0.0;
	vec2 outp = vec2(-100.0);
	float tl = t - emite * id / n;   // edad de esta chispa
	vec3 c = vec3(0.0);

	if (kind == 4) {
		v_tipo = 2.0;
		// Crepitar: destellos diminutos donde murio cada chispa madre.
		float per = 7.0;
		float pid = floor(id / per);
		vec3 rp = hash3(pid, seed);
		vec3 r = hash3(id + 9000.0, seed);
		vec3 r2 = hash3(id + 15000.0, seed);
		float li = duracion(rp);
		float tp = li * 0.94 + r.z * 0.95;
		float a = t - tp;
		vec3 p = pos_at(start_vel(pid, rp), li, pid) + rand_dir(r) * 9.0 * sqrt(r2.x) + vec3(wind, -3.0, 0.0) * (tp - li);
		float w = max(px_per_m(p.z) * 0.8, 1.3);
		float b = a > 0.0 ? exp(-a * 26.0) : 0.0;
		if (b > 0.01) outp = project(p) + corner * w * 2.0;
		c = vec3(1.0, 0.86, 0.62) * b * 26.0 * r2.y;
	} else {
		float gid = kind == 5 ? floor(id / 4.0) : id;
		vec3 r = hash3(gid, seed);
		vec3 r2 = hash3(gid + 5000.0, seed);
		bool is_core = id < core * n;
		float li = duracion(r) * (is_core ? 0.8 : 1.0);
		vec3 v0 = start_vel(id, r);
		vec3 hue = is_core ? col_core : mix(col_a, col_b, smoothstep(0.42, 0.58, tl / li + (r2.x - 0.5) * 0.1 + barrido * v0.x / speed));
		if (kind == 14) {
			vec3 propio = texelFetch(puntos, ivec2(int(id), 1), 0).rgb;
			if (dot(propio, propio) > 0.0) hue = propio;
		}
		float bright = mix(1.0, 0.35 + 1.5 * r2.y * r2.y, 0.35 + 0.65 * turbio);
		if (seg < -1.5) {
			// Chispas desprendidas: se sueltan de la estrella, heredan algo de su velocidad,
			// frenan enseguida, caen y se enfrian de amarillo a rojo oscuro.
			float k = -seg - 2.0;
			vec3 h = hash3(id * 7.0 + k * 311.0, seed + 5.0);
			float dura = trail * (0.25 + 1.5 * h.y * h.y);
			float fase = h.x * dura;
			float ciclo = floor((tl - fase) / dura);
			float te = ciclo * dura + fase;
			float a = tl - te;
			float u = te / li;
			if (te > 0.02 && u < 0.97) {
				vec3 g = hash3(id * 7.0 + k * 311.0 + 1500.0, seed + ciclo * 17.0);
				vec3 q = hash3(id * 7.0 + k * 311.0 + 2900.0, seed + ciclo * 17.0);
				vec3 p0 = pos_at(v0, te, id);
				vec3 v = (pos_at(v0, te + 0.03, id) - p0) / 0.03;
				vec3 p = p0 + v * 0.16 * (1.0 - exp(-5.0 * a)) / 5.0
					+ rand_dir(g) * (5.0 + 0.05 * length(v)) * sqrt(q.x) * (1.0 - exp(-2.2 * a)) / 2.2
					+ vec3(wind * 0.7 * a, -8.5 * a * a / (1.0 + a), 0.0);
				float cc = a / dura;
				float ppm = px_per_m(p.z);
				float w = ppm * mix(0.34, 0.15, cc) * (0.8 + 0.5 * q.z);
				float wm = max(w, 0.62);
				outp = project(p) + corner * wm * 2.3;
				vec3 col = mix(vec3(1.0, 0.83, 0.52), vec3(1.0, 0.45, 0.12), smoothstep(0.0, 0.35, cc));
				col = mix(col, vec3(1.0, 0.16, 0.02), smoothstep(0.3, 0.9, cc));
				col = mix(hue, col, 0.3 + 0.7 * max(glitter, smoothstep(0.0, 0.4, cc)));
				float brillo = 0.35 + 4.2 * pow(q.y, 5.0) + 1.1 * q.y;      // pocas muy vivas, muchas tenues
				float tw = 0.6 + 0.8 * hash3(id * 7.0 + k * 311.0, floor(t * 26.0)).z;
				c = col * brillo * tw * (1.0 - cc) * (1.0 - 0.5 * cc) * min(1.0, w * w / (wm * wm) + 0.12)
					* power * trail_power * 0.3 * (1.0 - smoothstep(0.75, 0.97, u)) * (0.35 + 0.65 * glitter)
					* mix(1.0, smoothstep(0.0, 0.16, a / trail) * (1.0 - 0.45 * u), glitter);
			}
		} else if (seg < 0.0) {
			float u = tl / li;
			vec3 p = pos_at(v0, tl, id);
			vec3 pa = pos_at(v0, max(0.0, tl - 0.022), id);
			float w = width * mix(0.72, 0.6, glitter) * px_per_m(p.z) * (0.8 + 0.4 * r2.y);
			float wmin = 0.95;
			float comp = min(1.0, (w * w) / (wmin * wmin));
			w = max(w, wmin);
			// Trazo de movimiento, como lo registran el ojo o una camara.
			vec2 s1 = project(p);
			vec2 eje = s1 - project(pa);
			float l = length(eje);
			eje = l > 0.01 ? eje / l : vec2(1.0, 0.0);
			v_largo = l * 0.5 / w;
			vec2 lado = vec2(-eje.y, eje.x);
			v_uv = vec2(corner.x * (v_largo + 2.4), corner.y * 2.4);
			// nace blanca, toma su color, muere en ascua naranja
			vec3 k = mix(hue, vec3(1.0, 0.93, 0.85), exp(-tl * 6.0) * 0.8);
			k = mix(k, vec3(1.0, 0.30, 0.05) * 0.4, smoothstep(0.78, 1.0, u));
			float env = u < 1.0 ? (1.0 - smoothstep(0.6, 1.0, u)) * (1.0 + 1.5 * exp(-tl * 7.0)) * smoothstep(0.0, 0.10 + 0.08 * r2.x, tl) : 0.0;
			if (kind == 5) env += 4.0 * exp(-abs(tl - parte) * 30.0);
			// La combustion no es pareja: tiembla a dos ritmos.
			vec3 f = hash3(id, floor(t * 28.0 + r.x * 9.0));
			env *= 0.72 + 0.4 * f.x + 0.16 * sin(tl * (9.0 + 8.0 * r2.x) + r2.z * 6.28);
			float st = strobe * smoothstep(0.35, 0.6, u);
			env *= mix(1.0, step(0.72, f.y) * 4.0, st);
			c = k * env * power * 1.15 * mix(1.0, 0.34 * (1.0 - 0.6 * u), glitter) * bright * comp / (1.0 + 0.45 * v_largo);
			if (env > 0.002) outp = (s1 - eje * l * 0.5) + eje * v_uv.x * w + lado * v_uv.y * w;
		} else {
			// Cola incandescente: continua, afilada y con tramos mas y menos vivos.
			float age = seg * min(trail * (0.7 + 0.6 * r2.z), max(tl, 0.0)) * mix(0.35, 1.0, seg);
			float te = tl - age;
			v_te = te;
			vec3 cae = vec3(wind * 0.7 * age, -8.5 * age * age / (1.0 + age), 0.0);
			vec3 p = pos_at(v0, te, id) + cae;
			vec3 q = pos_at(v0, te + 0.02, id) + cae;
			vec2 a = project(p);
			vec2 tan2 = project(q) - a;
			float l = length(tan2);
			tan2 = l > 0.0001 ? tan2 / l : vec2(0.0, 1.0);
			float w = width * px_per_m(p.z) * mix(0.62, 0.3 + glitter * 0.9, seg);
			float wm = max(w, 0.8);
			outp = a + vec2(-tan2.y, tan2.x) * corner.y * wm * 1.8;
			float cool = age / trail;
			vec3 gold = mix(vec3(1.0, 0.62, 0.24), vec3(1.0, 0.20, 0.03), smoothstep(0.0, 0.7, cool));
			vec3 k = mix(mix(hue, vec3(1.0, 0.9, 0.8), exp(-te * 7.0) * 0.8), gold, max(glitter, smoothstep(0.2, 0.9, cool) * 0.75));
			float u = te / li;
			float env = u < 1.0 ? 1.0 - smoothstep(0.7, 1.0, u) : 0.0;
			env *= pow(max(0.0, 1.0 - seg), 1.8);
			c = k * env * power * 0.34 * trail_power * bright * min(1.0, w / wm) * (is_core ? 0.4 : 1.0) * mix(1.0, 0.26 * smoothstep(0.0, 0.12, seg + 0.03) * (1.0 - 0.5 * u), glitter);
		}
	}
	if (kind != 4 && tl <= 0.0) outp = vec2(-100.0);
	v_col = c;
	VERTEX = outp;
}

float ruido1(float x, float id) {
	float i = floor(x);
	float f = x - i;
	return mix(hash3(id + 20000.0, i).x, hash3(id + 20000.0, i + 1.0).x, f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float g;
	if (v_tipo > 1.5) {
		g = max(0.0, exp(-dot(v_uv, v_uv) * 5.0) - 0.0068);
	} else if (v_tipo > 0.5) {
		// Nucleo pequeno muy vivo y falda tenue, estirados a lo largo del movimiento.
		vec2 d = vec2(max(0.0, abs(v_uv.x) - v_largo), v_uv.y);
		float r2 = dot(d, d);
		g = max(0.0, exp(-r2 * 3.4) + 0.06 * exp(-r2 * 0.8) - 0.0007);
	} else {
		g = max(0.0, exp(-v_uv.y * v_uv.y * 4.0) - 0.018);
		g *= 0.45 + 1.1 * ruido1(v_te * 26.0, v_id) * (0.5 + ruido1(v_te * 9.0, v_id + 7.0));
	}
	COLOR = vec4(v_col * g, 1.0);
}
