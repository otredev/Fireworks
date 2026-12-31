// Esfera de dos colores, cada mitad de uno. Las cintas son las estrellas con su estela; las chispas, fogonazo, humo y polvo.
const float FRENO = 1.95;
float cabe() { return clamp(vp.x / vp.y * DIST / FOCAL / 420.0, 0.6, 1.0); }
vec3 sale(float g, float total, out float lado) {
	vec3 h = hash3(g + 300.0, seed);
	vec3 w = hash3(g + 900.0, seed);
	float z = 1.0 - 2.0 * (g + 0.5) / total;
	float an = g * 2.39996323;
	float corte = hash3(11.0, seed).x * 6.2831853;
	vec3 d = normalize(vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(an), sin(an)), z) + (h - 0.5) * 0.32);
	lado = dot(d, vec3(cos(corte), sin(corte), 0.0)) + (w.z - 0.5) * 0.06;
	return d * 104.0 * cabe() * FRENO * (0.84 + 0.22 * sqrt(w.y));
}
vec3 lugar(vec3 v, float s, vec3 f) {
	float e = (1.0 - exp(-FRENO * s)) / FRENO;
	return origin + v * e + vec3(viento, -5.4, 0.0) * (s - e) + 1.5 * s * (sin(vec3(0.9, 0.7, 0.8) * s + f * 6.28) - sin(f * 6.28));
}
vec3 tinte(float lado) {
	float par = floor(hash3(11.0, seed).y * 5.0);
	if (par < 1.0) return lado > 0.0 ? vec3(1.0, 0.09, 0.07) : vec3(0.14, 0.30, 1.0);
	if (par < 2.0) return lado > 0.0 ? vec3(0.12, 1.0, 0.22) : vec3(0.62, 0.16, 1.0);
	if (par < 3.0) return lado > 0.0 ? vec3(1.0, 0.54, 0.14) : vec3(0.14, 0.30, 1.0);
	if (par < 4.0) return lado > 0.0 ? vec3(1.0, 0.16, 0.44) : vec3(0.12, 0.78, 1.0);
	return lado > 0.0 ? vec3(1.0, 0.09, 0.07) : vec3(0.12, 1.0, 0.22);
}
void cinta(float id, float x, vec3 r, vec3 q, inout vec3 p, inout float ancho, inout float metro, inout vec3 c1, inout vec3 c2, inout vec4 k) {
	float lado;
	vec3 v = sale(id, n, lado);
	vec3 m = hash3(id + 1700.0, seed);
	float vida = 2.75 * (0.60 + 0.52 * r.x);
	float u = t / vida;
	if (u > 1.25) return;
	float e = pow(x, 1.2) * min(t, 0.95 + 0.60 * r.y);
	float s = min(t - e, vida);
	if (s < 0.0) return;
	e = t - s;
	p = lugar(v, s, m) - vec3(0.0, 4.2 * e * e / (1.0 + e), 0.0);
	p += sin(vec3(13.0, 11.0, 12.0) * s + m * 40.0) * 0.30 * e;
	ancho = 0.75 + 1.2 * e;
	metro = length(v) * (1.0 - exp(-FRENO * s)) / FRENO + 6.0 * s;
	vec3 c = tinte(lado);
	vec3 brasa = mix(vec3(1.0, 0.62, 0.26), vec3(1.0, 0.28, 0.05), smoothstep(0.1, 1.0, e));
	float vive = (0.45 + 1.15 * m.y * m.y) * (1.0 - smoothstep(0.62, 1.05, u)) * (1.0 - x * x) * (1.0 + 1.0 * exp(-t * 6.0)) * mix(0.25, 1.0, smoothstep(3.0, 45.0, metro));
	c1 = mix(mix(c, vec3(1.0, 0.95, 0.86), 0.45 * exp(-t * 8.0)), brasa, smoothstep(0.35, 1.2, e) * 0.55) * 2.6 * exp(-e * 1.3) * vive;
	c2 = mix(c, brasa, 0.10 + 0.45 * smoothstep(0.1, 0.9, e)) * 1.7 * exp(-e * 0.8) * vive;
	k = vec4(e, 0.26 + 0.2 * m.x, exp(-e * 16.0) * (1.0 - smoothstep(0.70, 1.0, u)), 0.0);
}
vec3 tinta(vec2 m, float x, vec3 c1, vec3 c2, vec4 k, float id) {
	float parpadea = 0.7 + 0.6 * hash3(id, floor(t * 28.0)).x;
	return estela(m, c1, c2, vec3(k.x, k.y, 1.0), id, 0.19) + mix(c1, vec3(max(c1.r, max(c1.g, c1.b))), 0.15) * k.z * parpadea * 1.7 * exp(-m.y * m.y / 0.16);
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	float R = 104.0 * cabe();
	float lado;
	if (id < 1.0) {
		a = origin;
		tam = 11.0;
		col = vec3(1.0, 0.88, 0.72) * 15.0 * exp(-t * 13.0);
	} else if (id < 34.0) {
		float abre = 1.0 - exp(-2.0 * t);
		vec3 d = rand_dir(r);
		float corte = hash3(11.0, seed).x * 6.2831853;
		a = origin + d * R * (0.12 + 0.62 * q.x) * abre + vec3(viento * 1.1 * t, -1.5 * t, 0.0);
		tam = -(9.0 + 13.0 * q.y) * (0.45 + 0.6 * abre + 0.06 * t);
		col = mix(tinte(dot(d, vec3(cos(corte), sin(corte), 0.0))), vec3(0.6), 0.30) * 0.085 * (1.0 - 0.5 * q.x) * smoothstep(0.02, 0.4, t) * exp(-t * 0.85);
	} else {
		float dur = 0.45 + 1.2 * r.x * r.x;
		float s = t + r.y * dur;
		float vuelta = floor(s / dur);
		float e = s - vuelta * dur;
		float nace = t - e;
		if (nace < 0.10 || nace > 2.3) return;
		vec3 c1 = hash3(id + 40.0, seed + vuelta * 3.0);
		vec3 c2 = hash3(id + 7300.0, seed + vuelta * 7.0);
		float g = floor(c1.x * 380.0);
		vec3 v = sale(g, 380.0, lado);
		a = lugar(v, nace, hash3(g + 1700.0, seed)) + rand_dir(c2) * (0.5 + 4.0 * e * sqrt(c1.y)) - vec3(0.0, 8.0 * e * e / (1.0 + e), 0.0);
		b = a;
		tam = 0.20 + 0.14 * c2.z;
		float x = e / dur;
		col = mix(tinte(lado), mix(vec3(1.0, 0.72, 0.36), vec3(1.0, 0.28, 0.05), x), 0.4 + 0.6 * x) * (0.5 + 6.0 * c1.z * c1.z * c1.z) * (0.4 + 1.4 * step(0.6, hash3(id + 90.0, floor(t * 20.0 + r.z * 9.0)).x)) * (1.0 - x) * (1.0 - smoothstep(1.7, 2.4, nace));
	}
}
