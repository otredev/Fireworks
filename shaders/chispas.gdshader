shader_type canvas_item;
render_mode blend_add, unshaded;
// Cada chispa se calcula con una formula exacta (gravedad + aire + viento) en la GPU:
// la CPU solo envia el tiempo, por eso caben miles sin coste.
#include "comun.gdshaderinc"

#include "vuelo.gdshaderinc"
#include "estelas.gdshaderinc"

varying vec3 v_col;
varying vec2 v_uv;
varying vec3 v_polvo;
varying vec4 v_k;             // estela: edad, cuantas motas, cuanto polvo, grosor del hilo
varying flat float v_id;
varying flat float v_tipo;     // 0 estela, 1 estrella, 2 chispa suelta
varying flat float v_largo;    // medio trazo de la estrella, en anchos

void vertex() {
	float id = VERTEX.x;
	float seg = VERTEX.y;      // <0: punto luminoso; 0..1: a lo largo de la estela
	vec2 corner = UV;
	v_id = id;
	v_uv = corner;
	v_polvo = vec3(0.0);
	v_k = vec4(0.0);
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
		vec2 mal = defecto(pid);
		float li = duracion(rp) * mal.y;
		float tp = li * 0.94 + r.z * 0.95;
		float a = t - tp;
		vec3 p = pos_at(vel(pid, rp), li, pid) + rand_dir(r) * 9.0 * sqrt(r2.x) + vec3(wind, -3.0, 0.0) * (tp - li);
		float w = max(px_per_m(p.z) * 0.8, 1.3);
		float b = a > 0.0 ? exp(-a * 26.0) : 0.0;
		if (b > 0.01) outp = project(p) + corner * w * 2.0;
		c = vec3(1.0, 0.86, 0.62) * b * 26.0 * r2.y * mal.x;
	} else {
		float gid = kind == 5 ? floor(id / 4.0) : id;
		vec3 r = hash3(gid, seed);
		vec3 r2 = hash3(gid + 5000.0, seed);
		bool is_core = id < core * n;
		vec2 mal = defecto(gid);
		float li = duracion(r) * (is_core ? 0.8 : 1.0) * mal.y;
		vec3 v0 = vel(id, r);
		vec3 hue = is_core ? col_core : mix(col_a, col_b, smoothstep(0.42, 0.58, tl / li + (r2.x - 0.5) * 0.1 + barrido * v0.x / speed));
		if (kind == 14) {
			vec3 propio = texelFetch(puntos, ivec2(int(id), 1), 0).rgb;
			if (dot(propio, propio) > 0.0) hue = propio;
		}
		float bright = mix(1.0, 0.35 + 1.5 * r2.y * r2.y, 0.35 + 0.65 * turbio) * mal.x;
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
			float w = width * mix(0.72, 0.42, glitter) * px_per_m(p.z) * (0.8 + 0.4 * r2.y);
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
			c = k * env * power * 1.15 * mix(1.0, 0.30 * (1.0 - 0.6 * u), glitter) * bright * comp / (1.0 + 0.45 * v_largo);
			if (env > 0.002) outp = (s1 - eje * l * 0.5) + eje * v_uv.x * w + lado * v_uv.y * w;
		} else {
			// Cola incandescente: continua, afilada y con tramos mas y menos vivos.
			float age = seg * min(trail * (0.7 + 0.6 * r2.z), max(tl, 0.0)) * mix(0.35, 1.0, seg);
			float te = tl - age;
			vec3 cae = vec3(wind * 0.7 * age, -8.5 * age * age / (1.0 + age), 0.0);
			cae += glitter * age * (sin(vec3(17.0, 14.0, 16.0) * te + r2 * 40.0) * 0.17 + sin(vec3(7.0, 9.0, 8.0) * te + r2.zxy * 40.0) * 0.36);
			vec3 p = pos_at(v0, te, id) + cae;
			vec3 q = pos_at(v0, te + 0.02, id) + cae;
			vec2 a = project(p);
			vec2 tan2 = project(q) - a;
			float l = length(tan2);
			tan2 = l > 0.0001 ? tan2 / l : vec2(0.0, 1.0);
			float polvo = clamp(glitter * 1.2 + 0.5 * smoothstep(0.3, 0.6, trail), 0.0, 1.0);
			float ancho = max(width * 1.5, mix(0.6, 0.65 + 0.95 * pow(age, 0.8), polvo));
			ancho = max(ancho, 1.8 / ppm());
			outp = a + vec2(-tan2.y, tan2.x) * corner.y * ancho * px_per_m(p.z);
			float dr = max(drag, 0.05);
			float metro = length(v0) * (1.0 - exp(-dr * te)) / dr + grav / dr * te;
			v_uv = vec2(metro, corner.y * ancho);
			v_k = vec4(age, 0.20 + 0.22 * r2.z, polvo, width * mix(0.36, 0.24, glitter));
			float cool = age / trail * mix(1.0, 0.55, glitter);
			vec3 gold = mix(vec3(1.0, 0.66, 0.24), vec3(1.0, 0.27, 0.04), smoothstep(0.05, 0.9, cool));
			vec3 k = mix(mix(hue, vec3(1.0, 0.9, 0.8), exp(-te * 7.0) * 0.8), gold, max(glitter, smoothstep(0.2, 0.9, cool) * 0.75));
			float u = te / li;
			float env = u < 1.0 ? 1.0 - smoothstep(0.7, 1.0, u) : 0.0;
			env *= mix(pow(max(0.0, 1.0 - seg), 1.6), (1.0 - seg * seg) * exp(-age * 0.30), glitter);
			env *= mix(1.0, mix(0.35, 1.0, smoothstep(3.0, 50.0, metro)), glitter) * (1.0 + 0.9 * exp(-te * 4.0));
			float base = env * power * trail_power * bright * (is_core ? 0.4 : 1.0);
			c = k * base * mix(0.40, 0.21, glitter);
			v_polvo = mix(k, mix(vec3(1.0, 0.68, 0.26), vec3(1.0, 0.30, 0.04), smoothstep(0.1, 1.9, age)), 0.25 + 0.6 * glitter) * base * mix(0.18, 0.17, glitter);
		}
	}
	if (kind != 4 && tl <= 0.0) outp = vec2(-100.0);
	v_col = app_tinte(c, id);
	v_polvo = app_tinte(v_polvo, id);
	VERTEX = outp;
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
		COLOR = vec4(estela(v_uv, v_col, v_polvo, v_k.xyz, v_id, v_k.w), 1.0);
		g = -1.0;
	}
	if (g >= 0.0) COLOR = vec4(v_col * g, 1.0);
}
