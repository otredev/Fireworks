// Fuente gigante: cientos de cometas de colores salen del suelo en abanico durante unos siete segundos.
// Cada cometa son dos cintas: su cola (cabeza blanca con purpurina, o pincel de hilos de color) y su humo rizado.
// Las chispas ponen la columna de humo del centro, el resplandor y los destellos del final.
const float ERUPCION = 6.6;
const float K = 1.15;
const float G = 52.0;
float alto() {
	float y = abs(pan.y) < 0.001 ? min(origin.y, 292.0) : origin.y;
	return max(170.0, y - suelo);
}
bool cometa(float g, out float s, out float vida, out vec3 v, out vec3 m, out vec3 p) {
	vec3 h = hash3(g + 300.0, seed);
	float ciclo = 3.1 + 0.6 * h.x;
	float sale = h.y * h.y * ciclo;
	float c = floor((t - sale) / ciclo);
	float nace = sale + c * ciclo;
	s = t - nace;
	vec3 w = hash3(g + 900.0, seed + c * 5.0);
	m = hash3(g + 1700.0, seed + c * 7.0);
	p = hash3(g + 2600.0, seed + c * 11.0);
	float H = alto();
	float abre = clamp(atan(0.72 * vp.x / vp.y * DIST / FOCAL / H), 0.36, 0.86);
	float an = w.x * 6.2831853;
	float th = abre * pow(w.y, 0.72);
	float bajo = step(0.88, p.z);
	th = mix(th, abre * 1.2 + 0.45 * w.y, bajo);
	vida = 1.75 + 0.75 * w.z;
	float e0 = (1.0 - exp(-K * vida)) / K;
	v = vec3(sin(th) * cos(an), cos(th), sin(th) * sin(an) * 0.7) * (H * (0.60 + 0.66 * sqrt(m.x)) * mix(1.0, 0.62, bajo) + G / K * (vida - e0) * 0.8) / e0;
	return c >= 0.0 && nace <= ERUPCION;
}
vec3 vuelo(vec3 v, float s, vec3 f) {
	float e = (1.0 - exp(-K * s)) / K;
	return vec3(origin.x, suelo, origin.z) + v * e + vec3(viento * 0.4, -G / K, 0.0) * (s - e) + 1.9 * s * (sin(vec3(1.9, 1.3, 1.6) * s + f * 6.28) - sin(f * 6.28));
}
vec3 color_de(float x) {
	if (x < 0.36) return vec3(0.14, 0.22, 1.0);
	if (x < 0.53) return vec3(1.0, 0.09, 0.11);
	if (x < 0.65) return vec3(1.0, 0.32, 0.05);
	if (x < 0.77) return vec3(0.78, 0.92, 0.09);
	if (x < 0.88) return vec3(0.09, 0.92, 0.58);
	return vec3(1.0, 0.16, 0.58);
}
void cinta(float id, float x, vec3 r, vec3 q, inout vec3 a, inout float ancho, inout float metro, inout vec3 c1, inout vec3 c2, inout vec4 k) {
	float g = floor(id * 0.5);
	float s;
	float vida;
	vec3 v;
	vec3 m;
	vec3 p;
	if (!cometa(g, s, vida, v, m, p)) return;
	vec3 tinte = color_de(p.x);
	if (mod(id, 2.0) < 0.5) {
		float u = s / vida;
		if (u > 1.12) return;
		float largo = min(s, (p.x < 0.36 ? 0.62 : 0.50) * (0.75 + 0.5 * m.z));
		float e = x * largo;
		float n0 = min(s - e, vida);
		if (n0 < 0.0) return;
		e = s - n0;
		a = vuelo(v, n0, m) - vec3(0.0, 9.0 * e * e, 0.0);
		ancho = p.x < 0.36 ? 1.1 + 2.6 * e : 0.7 + 5.2 * e * (0.35 + 0.65 * exp(-0.7 * s));
		metro = length(v) * (1.0 - exp(-K * n0)) / K + 30.0 * n0;
		float chispea = 0.26 + 0.75 * m.x * m.y;
		float vive = (smoothstep(chispea, chispea + 0.22, s) + 0.08) * (1.0 - smoothstep(0.74, 1.06, u)) * (0.6 + 0.7 * m.y) * smoothstep(suelo - 1.0, suelo + 6.0, a.y);
		c1 = tinte * vive;
		c2 = mix(vec3(1.0, 0.86, 0.64), vec3(1.0, 0.50, 0.13), smoothstep(0.1, 0.6, e)) * vive * (1.0 - x * x);
		k = vec4(e, p.x < 0.36 ? 0.0 : 1.0, ancho, x);
	} else {
		float largo = min(s, 1.9);
		float e = x * largo;
		float n0 = min(s - e, vida);
		if (n0 < 0.0) return;
		e = s - n0;
		a = vuelo(v, n0, m) + vec3(viento * 0.7 * e, -1.5 * e, 0.0);
		ancho = 1.3 + 2.3 * e;
		metro = length(v) * (1.0 - exp(-K * n0)) / K + 30.0 * n0;
		vec3 frio = mix(vec3(0.07, 0.40, 0.54), vec3(0.11, 0.58, 0.50), p.y);
		c1 = mix(frio, tinte, 0.10) * (0.40 + 0.75 * p.z) * smoothstep(0.05, 0.35, e) * exp(-e * 0.75) * (1.0 - x * x) * (1.0 - smoothstep(vida + 0.2, vida + 1.0, s)) * smoothstep(suelo - 1.0, suelo + 6.0, a.y);
		k = vec4(e, 2.0, ancho, x);
	}
}
vec3 tinta(vec2 m, float x, vec3 c1, vec3 c2, vec4 k, float id) {
	float e = k.x;
	if (k.y > 1.5) {
		float y0 = (onda(m.x * 1.2, id) - 0.5) * 1.9 * min(1.0, e) + (onda(m.x * 4.6, id + 0.4) - 0.5) * 0.7 * min(1.0, e * 1.5);
		float d = (m.y - y0) / (0.26 + 0.42 * e);
		return c1 * exp(-d * d) * (0.25 + 1.5 * onda(m.x * 2.7, id + 0.8)) * 0.85;
	}
	if (k.y < 0.5) {
		float solida = 1.0 - smoothstep(0.07, 0.20, e);
		vec3 c = vec3(0.90, 0.92, 1.0) * max(c1.b, 0.0) * exp(-m.y * m.y / 0.10) * 3.6 * solida;
		c += c1 * exp(-m.y * m.y / 0.80) * 2.6 * (1.0 - smoothstep(0.10, 0.30, e));
		float ancho = 0.18 + 2.2 * e;
		return c + c2 * (motas(m, 0.42, 0.62, id, 26.0) + motas(m + 5.3, 0.62, 0.40, id + 50.0, 20.0)) * exp(-m.y * m.y / (ancho * ancho)) * 3.0 * smoothstep(0.03, 0.14, e);
	}
	float q = (m.y / k.z + 1.0) * 4.0;
	float cual = floor(q);
	vec3 h = hash3(cual + 11.0, id);
	float dy = (q - cual - 0.5) * k.z * 0.25 + (onda(m.x * 1.6, id + cual * 0.21) - 0.5) * 0.35 * min(1.0, e * 3.0);
	float corta = 1.0 - smoothstep(0.35 + 0.6 * h.x, 0.5 + 0.6 * h.x, k.w);
	vec3 c = c1 * hebra(dy, 0.12) * (0.5 + 1.3 * h.y) * corta * (0.5 + onda(m.x * 3.0, id + cual)) * 2.1;
	c += mix(c1, vec3(max(c1.r, max(c1.g, c1.b))), 0.22) * exp(-m.y * m.y / 0.08) * 3.4 * (1.0 - smoothstep(0.02, 0.08, e));
	return c + c2 * motas(m, 0.5, 0.16, id, 24.0) * 0.9;
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	float H = alto();
	vec3 base = vec3(origin.x, suelo, origin.z);
	float viva = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(ERUPCION - 0.2, ERUPCION + 1.8, t));
	if (id < 1.0) {
		a = base + vec3(0.0, H * 0.45, 0.0);
		tam = H * 0.62;
		col = vec3(0.26, 0.42, 0.62) * 0.07 * viva;
	} else if (id < 52.0) {
		float dur = 2.0 + 1.5 * r.x;
		float s = t + r.y * dur;
		float vuelta = floor(s / dur);
		float e = s - vuelta * dur;
		if (t - e < 0.0 || t - e > ERUPCION) return;
		vec3 u = hash3(id + 50.0, seed + vuelta * 3.0);
		float x = e / dur;
		float sube = H * (0.55 + 0.30 * u.y) * (1.0 - exp(-2.1 * x));
		a = base + vec3((u.x - 0.5) * (7.0 + 0.17 * sube) + viento * e, sube, 0.0);
		tam = -(5.0 + 13.0 * x + 5.0 * u.z);
		col = mix(vec3(1.0, 0.54, 0.24), vec3(0.42, 0.52, 0.68), smoothstep(0.2, 0.8, x)) * 0.17 * (1.0 - x) * smoothstep(0.0, 0.08, x) * (0.6 + 0.6 * u.z);
	} else {
		float g = floor((id - 52.0) / 7.0);
		float s;
		float vida;
		vec3 v;
		vec3 m;
		vec3 p;
		if (!cometa(g, s, vida, v, m, p)) return;
		float f = s - vida - 0.40 * r.x;
		if (m.z < 0.40 || f < 0.0 || f > 0.5) return;
		a = vuelo(v, vida, m) + rand_dir(q) * (1.0 + 5.5 * r.z) - vec3(0.0, 9.0 * f, 0.0);
		b = a;
		tam = 0.45 + 0.45 * r.y;
		col = vec3(0.86, 0.92, 1.0) * 16.0 * exp(-f * 14.0) * smoothstep(suelo, suelo + 6.0, a.y);
	}
}
