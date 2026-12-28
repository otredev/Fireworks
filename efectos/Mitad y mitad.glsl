// Esfera de dos colores. Por estrella: 1 cabeza, 7 tramos de cola y 6 chispas que se desprenden.
const float POR = 14.0;
const float TRAMOS = 7.0;
float cabe() { return clamp(vp.x / vp.y * DIST / FOCAL / 420.0, 0.6, 1.0); }
vec3 lugar(vec3 v, float s, float freno, vec3 f) {
	float e = (1.0 - exp(-freno * s)) / freno;
	vec3 aire = 1.5 * s * (sin(vec3(0.9, 0.7, 0.8) * s + f * 6.2831853) - sin(f * 6.2831853));
	return origin + v * e + vec3(viento, -9.8 / freno, 0.0) * (s - e) + aire;
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	if (id < 1.0) {
		a = origin;
		tam = 12.0;
		col = vec3(1.0, 0.88, 0.72) * 15.0 * exp(-t * 14.0);
		return;
	}
	float total = max(1.0, floor(n / POR));
	float g = floor(id / POR);
	if (g >= total) return;
	float k = id - g * POR;
	vec3 h = hash3(g + 300.0, seed);
	vec3 w = hash3(g + 900.0, seed);
	vec3 m = hash3(g + 1700.0, seed);
	vec3 s0 = hash3(11.0, seed);
	float z = 1.0 - 2.0 * (g + 0.5) / total;
	float an = g * 2.39996323;
	vec3 d = vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(an), sin(an)), z);
	float corte = s0.x * 6.2831853;
	vec3 eje = vec3(cos(corte), sin(corte), 0.0);
	d = normalize(d + (h - 0.5) * 0.34);
	float lado = dot(d, eje) + (m.x - 0.5) * 0.07;
	float par = floor(s0.y * 5.0);
	vec3 uno = vec3(1.0, 0.10, 0.07);
	vec3 dos = vec3(0.16, 0.34, 1.0);
	if (par >= 1.0) { uno = vec3(0.14, 1.0, 0.24); dos = vec3(0.64, 0.18, 1.0); }
	if (par >= 2.0) { uno = vec3(1.0, 0.56, 0.16); dos = vec3(0.16, 0.34, 1.0); }
	if (par >= 3.0) { uno = vec3(1.0, 0.18, 0.46); dos = vec3(0.14, 0.80, 1.0); }
	if (par >= 4.0) { uno = vec3(1.0, 0.10, 0.07); dos = vec3(0.14, 1.0, 0.24); }
	vec3 tinte = lado > 0.0 ? uno : dos;
	vec3 brasa = vec3(1.0, 0.32, 0.06);
	float freno = 1.95 * (0.86 + 0.28 * w.x);
	vec3 v = d * 103.0 * cabe() * 1.95 * (0.86 + 0.20 * w.y);
	float vida = 2.75 * (0.58 + 0.52 * w.z);
	float u = t / vida;
	float fuerza = 0.38 + 1.25 * m.y * m.y;
	if (k < 1.0) {
		if (u > 1.0) return;
		a = lugar(v, t, freno, m);
		b = lugar(v, max(0.0, t - 0.028), freno, m);
		tam = (0.62 + 0.42 * m.z) * mix(0.8, 1.0, cabe());
		float f = 0.66 + 0.55 * hash3(id, floor(t * 30.0)).x + 0.12 * sin(t * (9.0 + 8.0 * m.z) + m.x * 6.28);
		vec3 luz = mix(tinte, vec3(1.0, 0.94, 0.85), 0.85 * exp(-t * 6.5));
		luz = mix(luz, brasa * 0.5, smoothstep(0.70, 1.0, u));
		col = luz * 9.0 * fuerza * f * (1.0 + 1.2 * exp(-t * 7.0)) * (1.0 - smoothstep(0.55, 1.0, u));
	} else if (k < TRAMOS + 0.5) {
		if (u > 1.0) return;
		float largo = 0.34 + 0.34 * h.x;
		float x1 = (k - 1.0) / TRAMOS;
		float x2 = k / TRAMOS;
		float e1 = min(t, x1 * x1 * largo + x1 * 0.06);
		float e2 = min(t, x2 * x2 * largo + x2 * 0.06);
		if (e2 - e1 < 0.002) return;
		a = lugar(v, t - e1, freno, m) - vec3(0.0, 4.0 * e1 * e1, 0.0);
		b = lugar(v, t - e2, freno, m) - vec3(0.0, 4.0 * e2 * e2, 0.0);
		tam = 0.46 * (1.0 - 0.6 * x1);
		float grano = 0.45 + 1.1 * hash3(g * 9.0 + floor((t - e1) * 24.0), seed + 31.0).x;
		col = mix(tinte, brasa, 0.15 + 0.65 * x1) * 3.0 * fuerza * pow(1.0 - x1, 1.8) * grano * (1.0 - smoothstep(0.45, 0.95, u));
	} else {
		float dur = 0.30 + 0.75 * r.x * r.x;
		float s = t + r.y * dur;
		float vuelta = floor(s / dur);
		float e = s - vuelta * dur;
		float nace = t - e;
		if (nace < 0.10 || nace > vida * 0.92) return;
		vec3 c1 = hash3(id + 40.0, seed + vuelta * 3.0);
		vec3 c2 = hash3(id + 7300.0, seed + vuelta * 7.0);
		vec3 p0 = lugar(v, nace, freno, m);
		vec3 vel = v * exp(-freno * nace);
		float x = e / dur;
		a = p0 + vel * 0.14 * (1.0 - exp(-5.0 * e)) / 5.0 + rand_dir(c1) * 4.5 * e * sqrt(c2.x) + vec3(viento * 0.6 * e, -8.5 * e * e / (1.0 + e), 0.0);
		b = a;
		tam = 0.24 + 0.14 * c2.z;
		col = mix(mix(tinte, vec3(1.0, 0.76, 0.42), 0.6), brasa, smoothstep(0.0, 0.7, x)) * (0.3 + 4.2 * pow(c2.y, 4.0)) * (0.5 + 0.6 * fuerza) * (1.0 - x) * (1.0 - x);
	}
}
