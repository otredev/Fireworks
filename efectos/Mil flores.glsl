// Una bomba oscura reparte capullos; un segundo despues se abren todos a la vez y crepitan al apagarse.
// Por flor: 1 destello, 24 estrellas, 24 colas y 38 chispas (primero se desprenden, luego crepitan).
const float POR = 87.0;
const float EST = 24.0;
vec3 tono(float k) {
	k = mod(k, 7.0);
	if (k < 1.0) return vec3(1.0, 0.16, 0.12);
	if (k < 2.0) return vec3(0.18, 1.0, 0.30);
	if (k < 3.0) return vec3(0.22, 0.42, 1.0);
	if (k < 4.0) return vec3(1.0, 0.66, 0.22);
	if (k < 5.0) return vec3(0.72, 0.24, 1.0);
	if (k < 6.0) return vec3(1.0, 0.30, 0.62);
	return vec3(0.25, 0.92, 1.0);
}
float cabe() { return clamp(vp.x / vp.y * DIST / FOCAL / 420.0, 0.6, 1.0); }
vec3 capullo(float g, float total, float s) {
	vec3 h = hash3(g + 300.0, seed);
	float z = 1.0 - 2.0 * (g + 0.5) / total;
	float an = g * 2.39996323 + seed;
	vec3 d = vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(an), sin(an)), z) + (h - 0.5) * 0.30;
	float e = 1.0 - exp(-2.1 * s);
	return origin + d * (48.0 + 84.0 * sqrt(h.x)) * cabe() * e + vec3(viento, -4.5, 0.0) * (s - e / 2.1);
}
vec3 petalo(float m, vec3 h, vec3 e1, float radio) {
	float z = 1.0 - 2.0 * (m + 0.5) / EST;
	float an = m * 2.39996323 + h.z * 6.28;
	vec3 d = vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(an), sin(an)), z) + (e1 - 0.5) * 0.55;
	return d * radio * (0.72 + 0.42 * e1.y);
}
vec3 vuelo(vec3 v, float s) {
	float e = 1.0 - exp(-3.3 * s);
	return v * e + vec3(viento * 0.4, -5.5, 0.0) * (s - e / 3.3);
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	if (id < 1.0) {
		a = origin;
		tam = 13.0;
		col = vec3(1.0, 0.86, 0.66) * 16.0 * exp(-t * 11.0);
		return;
	}
	float total = max(1.0, floor(n / POR));
	float g = floor(id / POR);
	if (g >= total) return;
	float k = id - g * POR;
	vec3 h = hash3(g + 300.0, seed);
	vec3 w = hash3(g + 800.0, seed);
	float abre = 1.05 + 0.16 * h.x + 0.22 * w.x;
	float y = t - abre;
	if (y < 0.0) {
		if (k > 3.5) return;
		float s = max(0.0, t - k * 0.05 - 0.03 * r.x);
		a = capullo(g, total, s) + (r - 0.5) * 1.4 * k;
		b = capullo(g, total, max(0.0, s - 0.03)) + (r - 0.5) * 1.4 * k;
		tam = 0.55;
		col = vec3(1.0, 0.52, 0.18) * (1.5 - 0.35 * k) * (0.5 + r.y) * exp(-t * 1.6) * smoothstep(0.0, 0.05, s);
		return;
	}
	vec3 c = capullo(g, total, abre) + vec3(viento * 0.8, -5.0, 0.0) * y;
	if (k < 1.0) {
		a = c;
		tam = 1.9;
		col = mix(tono(floor(w.y * 7.0)), vec3(1.0), 0.40) * 5.0 * exp(-y * 18.0);
		return;
	}
	float m = k < EST + 0.5 ? k - 1.0 : (k < 2.0 * EST + 0.5 ? k - 1.0 - EST : floor(r.x * EST));
	vec3 e1 = hash3(g * 31.0 + m + 2000.0, seed);
	vec3 e2 = hash3(g * 31.0 + m + 6000.0, seed);
	vec3 v = petalo(m, h, e1, (15.0 + 9.0 * h.y) * cabe());
	float vida = (1.05 + 0.35 * w.z) * (0.62 + 0.60 * e2.x);
	float u = y / vida;
	vec3 tinte = tono(floor(w.y * 7.0));
	tinte = mix(tinte, tinte.gbr, 0.10 * e2.y);
	float fuerza = 0.45 + 1.1 * e2.z * e2.z;
	vec3 brasa = vec3(1.0, 0.40, 0.09);
	if (k < EST + 0.5) {
		if (u > 1.0) return;
		a = c + vuelo(v, y);
		b = c + vuelo(v, max(0.0, y - 0.03));
		tam = (0.55 + 0.40 * e1.z) * mix(0.8, 1.0, cabe());
		float tiembla = 0.62 + 0.7 * hash3(id, floor(t * 30.0)).x;
		vec3 luz = mix(tinte, vec3(1.0, 0.93, 0.82), 0.85 * exp(-y * 10.0));
		luz = mix(luz, brasa * 0.55, smoothstep(0.62, 1.0, u));
		col = luz * 9.0 * fuerza * (1.0 + 1.3 * exp(-y * 9.0)) * pow(1.0 - u, 0.7) * tiembla;
	} else if (k < 2.0 * EST + 0.5) {
		if (u > 1.0) return;
		float cola = 0.10 + 0.16 * e1.x;
		a = c + vuelo(v, y);
		b = c + vuelo(v, max(0.0, y - cola)) - vec3(0.0, 1.2 * cola, 0.0);
		tam = 0.34;
		col = mix(tinte, brasa, 0.35 + 0.5 * u) * 1.9 * fuerza * (1.0 - u) * smoothstep(0.02, 0.12, y);
	} else {
		float nace = vida * (0.12 + 0.75 * r.y);
		float x = y - nace;
		vec3 dir = rand_dir(q);
		if (x > 0.0 && x < 0.5) {
			float v1 = 1.0 - x / 0.5;
			a = c + vuelo(v, nace) + vuelo(v, x) * 0.10 + dir * 3.0 * x - vec3(0.0, 4.0 * x * x, 0.0);
			b = a;
			tam = 0.30;
			col = mix(mix(tinte, vec3(1.0, 0.74, 0.36), 0.6), brasa, 1.0 - v1) * (0.5 + 4.0 * r.z * r.z * r.z) * v1 * v1;
		}
		float ciclo = 0.34 + 0.30 * q.z;
		float s = y - vida * 0.86 - 0.42 * r.z;
		float vuelta = floor(s / ciclo);
		if (s < 0.0 || vuelta > 1.5) return;
		float e = s - vuelta * ciclo;
		vec3 o = hash3(id + 70.0, seed + 5.0 + vuelta * 3.0);
		float pop = exp(-e * 30.0);
		if (pop < 0.02) return;
		a = c + vuelo(v, vida) + rand_dir(o) * (1.5 + 6.5 * o.z) * mix(0.75, 1.0, cabe()) - vec3(0.0, 3.0 * s, 0.0);
		b = a;
		tam = 0.62 + 0.5 * o.x;
		col = mix(vec3(1.0, 0.80, 0.50), vec3(1.0, 0.96, 0.90), o.y) * (7.0 + 20.0 * o.x * o.x) * pop;
	}
}
