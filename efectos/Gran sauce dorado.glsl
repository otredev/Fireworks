// Una sola bomba enorme: sube con una cola gruesa, revienta en blanco y cae como lluvia de oro hasta el suelo.
// Las cintas son las estelas (las 9 primeras, la cola del cohete); las chispas, el fogonazo, el humo y el oro suelto.
const float SUBE = 2.2;
const float FRENO = 1.45;
const float COLA = 9.0;
float radio() { return 152.0 * clamp(vp.x / vp.y * DIST / FOCAL / 330.0, 0.74, 1.0); }
vec3 foco() {
	float alto = abs(pan.y) < 0.001 ? min(origin.y, 338.0 - radio()) : origin.y;
	return vec3(origin.x, alto, origin.z);
}
vec3 cohete(float s) {
	float u = clamp(s / SUBE, 0.0, 1.0);
	return vec3(origin.x + sin(u * 5.0 + seed) * 1.6 * (1.0 - u), mix(suelo, foco().y, 1.0 - pow(1.0 - u, 1.75)), origin.z);
}
vec3 oro(float x) {
	vec3 c = mix(vec3(1.0, 0.70, 0.27), vec3(1.0, 0.46, 0.07), smoothstep(0.0, 0.3, x));
	return mix(c, vec3(1.0, 0.24, 0.03), smoothstep(0.35, 1.0, x));
}
vec3 sale(float g, float total) {
	vec3 h = hash3(g + 300.0, seed);
	vec3 w = hash3(g + 900.0, seed);
	float z = 1.0 - 2.0 * (g + 0.5) / total;
	float an = g * 2.39996323;
	vec3 d = normalize(vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(an), sin(an)), z) + (h - 0.5) * 0.42);
	return d * radio() * FRENO * (0.80 + 0.30 * sqrt(w.x));
}
vec3 estrella(vec3 v, float s, vec3 f) {
	float e = (1.0 - exp(-FRENO * s)) / FRENO;
	vec3 aire = 1.7 * s * (sin(vec3(0.8, 0.6, 0.7) * s + f * 6.28) - sin(f * 6.28));
	return foco() + v * e + vec3(viento * 0.35, -19.0 - 6.0 * f.x, 0.0) * (s - e) + aire;
}
void cinta(float id, float x, vec3 r, vec3 q, inout vec3 p, inout float ancho, inout float metro, inout vec3 c1, inout vec3 c2, inout vec4 k) {
	float y = t - SUBE;
	if (id < COLA) {
		float punta = min(t, SUBE);
		float s = punta - x * min(punta, 1.5);
		float e = t - s;
		p = cohete(s) + vec3((r.x - 0.5) * (0.8 + 3.2 * e) + sin(s * 9.0 + r.y * 6.0) * 0.5 * e + viento * 0.5 * e, -5.0 * e * e / (1.0 + e), 0.0);
		ancho = 1.0 + 2.8 * e * (0.5 + r.z);
		metro = p.y;
		float vive = exp(-max(0.0, y) * 2.6) * smoothstep(0.0, 0.2, t);
		c1 = oro(e * 0.7) * 3.2 * exp(-e * 3.6) * vive;
		c2 = oro(0.15 + e * 0.5) * 9.0 * exp(-e * 1.5) * vive;
		k = vec4(e, 0.55 * exp(-e * 0.7), 0.0, 1.0);
		return;
	}
	if (y < 0.0) return;
	float g = id - COLA;
	vec3 w = hash3(g + 900.0, seed);
	vec3 m = hash3(g + 1700.0, seed);
	vec3 v = sale(g, max(1.0, n - COLA));
	float vida = 4.3 + 2.3 * w.y;
	float u = y / vida;
	float largo = min(y, mix(1.7, 3.3, smoothstep(0.9, 3.4, y)) * (0.75 + 0.5 * w.z));
	float e = pow(x, 1.2) * largo;
	float s = min(y - e, vida);
	if (s < 0.0) return;
	float pasa = y - s;
	p = estrella(v, s, m) + vec3(viento * 0.25 * pasa, -4.6 * pasa * pasa / (1.0 + pasa), 0.0);
	p += sin(vec3(17.0, 14.0, 16.0) * s + m * 40.0) * 0.17 * pasa + sin(vec3(7.0, 9.0, 8.0) * s + m.zxy * 40.0) * 0.40 * pasa;
	ancho = 0.70 + 1.0 * pow(pasa, 0.8);
	metro = length(v) * (1.0 - exp(-FRENO * s)) / FRENO + 21.0 * s;
	float fuerza = 0.30 + 1.5 * m.y * m.y * m.y + 0.35 * m.z;
	float fin = (1.0 - smoothstep(0.55, 1.1, u)) * smoothstep(suelo, suelo + 12.0, p.y);
	float joven = (1.0 + 1.6 * exp(-y * 4.0)) * mix(0.28, 1.0, smoothstep(4.0, 70.0, metro));
	c1 = oro(0.04 + 0.42 * pasa) * 3.5 * fuerza * joven * exp(-pasa * 0.42) * (1.0 - 0.75 * x) * fin;
	c2 = oro(0.10 + 0.32 * pasa) * 2.3 * (0.45 + 0.55 * fuerza) * joven * exp(-pasa * 0.40) * (1.0 - x * x) * fin;
	k = vec4(pasa, 0.20 + 0.25 * m.x, exp(-pasa * 11.0) * (1.0 - smoothstep(0.5, 0.95, u)), 0.0);
}
vec3 tinta(vec2 m, float x, vec3 c1, vec3 c2, vec4 k, float id) {
	if (k.w > 0.5) {
		float nucleo = exp(-m.y * m.y / (0.6 + k.x * 1.5)) * (0.5 + onda(m.x * 1.7, id));
		return c1 * nucleo + c2 * (motas(m, 0.62, k.y, id, 26.0) + motas(m + 7.3, 1.1, k.y * 0.7, id + 50.0, 20.0));
	}
	float roto = onda(m.x * 1.9, id) * 0.55 + onda(m.x * 6.5, id + 0.37) * 0.45;
	float curva = (onda(m.x * 3.1, id + 0.7) - 0.5) * 0.9 * min(1.0, k.x);
	float suave = mix(1.0, 0.12 + 2.3 * smoothstep(0.38, 0.86, roto), clamp(k.x * 3.5, 0.0, 1.0));
	vec3 c = c1 * hebra(m.y - curva, 0.12) * suave;
	c += c2 * (motas(m, 0.38, k.y, id, 24.0) + motas(m + vec2(3.7, 9.1), 0.70, k.y * 0.6, id + 50.0, 15.0)) * exp(-m.y * m.y / (0.25 + 1.1 * k.x));
	return c + mix(vec3(1.0, 0.62, 0.22), vec3(1.0, 0.84, 0.52), k.z) * (c1.r * 0.8 + 0.25 * k.z) * k.z * hebra(m.y - curva, 0.19);
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	float y = t - SUBE;
	float R = radio();
	if (id < 1.0) {
		if (y < 0.0) {
			a = cohete(t);
			tam = 2.6;
			col = vec3(1.0, 0.82, 0.55) * 8.0 * smoothstep(0.0, 0.15, t);
		} else {
			a = foco();
			tam = 10.0 + R * 0.42 * (1.0 - exp(-4.5 * y));
			col = mix(vec3(1.0, 0.50, 0.13), vec3(1.0, 0.86, 0.58), exp(-y * 6.0)) * 13.0 * exp(-y * 5.6);
		}
	} else if (id < 2.0) {
		if (y < 0.0) return;
		a = foco();
		tam = 240.0;
		col = vec3(1.0, 0.46, 0.17) * (0.36 * exp(-y * 1.9) + 0.075 * exp(-y * 0.42)) * smoothstep(0.0, 0.05, y);
	} else if (id < 40.0) {
		float k = (id - 2.0 + r.x) / 38.0;
		float e = t - SUBE * k;
		if (e < 0.0) return;
		a = cohete(SUBE * k) + vec3(sin(k * 31.0 + seed) * 1.7 * (1.0 - exp(-e)) + viento * 0.8 * e, -1.0 * e, 0.0) + (q - 0.5) * 3.0;
		tam = -(2.0 + 1.9 * r.y) * (1.0 + 0.26 * e);
		float luz = y < 0.0 ? 0.16 * exp(-e * 1.8) : 0.06 + 0.62 * exp(-y * 1.4) + 0.16 * exp(-y * 0.4);
		col = vec3(1.0, 0.50, 0.20) * luz * (0.6 + 0.7 * r.z) * smoothstep(0.0, 0.35, e) * exp(-max(0.0, e - 1.5) * 0.30);
	} else if (id < 84.0) {
		if (y < 0.0) return;
		float abre = 1.0 - exp(-1.7 * y);
		float lejos = pow(q.x, 0.7);
		a = foco() + rand_dir(r) * R * (0.10 + 0.78 * lejos) * abre * vec3(1.0, 0.92, 0.5) + vec3(viento * 1.1 * y, -3.4 * y, 0.0);
		tam = -(13.0 + 17.0 * q.y) * (0.45 + 0.62 * abre + 0.04 * y);
		col = mix(vec3(1.0, 0.52, 0.17), vec3(1.0, 0.36, 0.12), q.z) * (0.16 - 0.05 * lejos) * smoothstep(0.03, 0.55, y) * (0.75 * exp(-y * 0.50) + 0.25 * exp(-y * 0.22));
	} else {
		if (y < 0.0) return;
		float dur = 0.7 + 1.9 * r.x * r.x;
		float s = y + r.y * dur;
		float vuelta = floor(s / dur);
		float e = s - vuelta * dur;
		float nace = y - e;
		if (nace < 0.12 || nace > 5.2) return;
		vec3 c1 = hash3(id + 40.0, seed + vuelta * 3.0);
		vec3 c2 = hash3(id + 7300.0, seed + vuelta * 7.0);
		float g = floor(c1.x * 380.0);
		vec3 m = hash3(g + 1700.0, seed);
		a = estrella(sale(g, 380.0), nace, m) + rand_dir(c2) * (0.6 + 3.8 * e * sqrt(c1.y)) + vec3(viento * 0.6 * e, -7.5 * e * e / (1.0 + e) - 2.0 * e, 0.0);
		b = a + vec3(0.0, 0.35, 0.0);
		tam = 0.20 + 0.16 * c2.z;
		float x = e / dur;
		float brilla = 0.25 + 2.0 * step(0.66, hash3(id + 90.0, floor(t * 20.0 + r.z * 9.0)).x);
		col = oro(0.05 + 0.8 * x) * (0.8 + 9.0 * c1.z * c1.z * c1.z) * brilla * (1.0 - x) * (1.0 - smoothstep(3.6, 5.6, nace)) * smoothstep(suelo, suelo + 10.0, a.y);
	}
}
