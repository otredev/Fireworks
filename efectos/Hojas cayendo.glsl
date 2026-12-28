// Bengalitas que bajan planeando como hojas: arden parejo, dejan un hilo de chispas y se apagan una a una.
const float POR = 13.0;
float cabe() { return clamp(vp.x / vp.y * DIST / FOCAL / 420.0, 0.6, 1.0); }
vec3 hoja(float g, float s) {
	vec3 h = hash3(g + 200.0, seed);
	vec3 w = hash3(g + 600.0, seed);
	vec3 f = hash3(g + 1400.0, seed) * 6.2831853;
	vec3 d = rand_dir(h);
	d.y *= 0.7;
	float e = 1.0 - exp(-2.3 * s);
	float cae = 11.0 + 8.0 * w.x;
	float planea = smoothstep(0.5, 1.8, s) * (2.2 + 4.2 * w.y * w.y);
	float a1 = (1.5 + 1.3 * w.z) * s + f.x;
	float a2 = (2.9 + 1.7 * w.x) * s + f.y;
	vec3 p = origin + d * (30.0 + 78.0 * sqrt(h.z)) * cabe() * e;
	p += vec3(viento * (0.6 + 0.5 * w.z), -cae, 0.0) * (s - e / 2.3);
	p += vec3(sin(a1) + 0.35 * sin(a2), 0.28 * cos(2.0 * a1) + 0.12 * sin(a2), cos(a1 + f.z)) * planea;
	return p;
}
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
	if (id < 1.0) {
		a = origin;
		tam = 9.0;
		col = vec3(1.0, 0.80, 0.55) * 10.0 * exp(-t * 13.0);
		return;
	}
	float g = floor(id / POR);
	float k = id - g * POR;
	vec3 w2 = hash3(g + 950.0, seed);
	float par = floor(hash3(7.0, seed).x * 3.0);
	vec3 uno = par < 1.0 ? vec3(1.0, 0.16, 0.06) : (par < 2.0 ? vec3(1.0, 0.20, 0.42) : vec3(1.0, 0.36, 0.08));
	vec3 dos = par < 1.0 ? vec3(0.30, 1.0, 0.24) : (par < 2.0 ? vec3(0.34, 0.66, 1.0) : vec3(1.0, 0.68, 0.26));
	vec3 tinte = w2.x < 0.5 ? uno : dos;
	vec3 brasa = vec3(1.0, 0.34, 0.07);
	float vida = 2.5 + 2.3 * w2.y;
	float fuerza = 0.40 + 0.95 * w2.z * w2.z;
	float suelto = smoothstep(suelo + 1.0, suelo + 14.0, hoja(g, t).y);
	if (k < 1.0) {
		float u = t / vida;
		if (u > 1.0) return;
		a = hoja(g, t);
		b = hoja(g, max(0.0, t - 0.035));
		tam = 0.62 + 0.34 * w2.z;
		float f = 0.80 + 0.32 * hash3(id, floor(t * 30.0)).x + 0.10 * sin(t * (11.0 + 7.0 * r.x) + r.y * 6.28);
		vec3 luz = mix(tinte, vec3(1.0, 0.94, 0.84), 0.12 + 0.6 * exp(-t * 5.0));
		luz = mix(luz, brasa * 0.6, smoothstep(0.80, 0.98, u));
		col = luz * 8.0 * fuerza * f * smoothstep(0.0, 0.12, t) * (1.0 - 0.35 * u) * (1.0 - smoothstep(0.80, 1.0, u)) * suelto;
	} else {
		float dur = 0.35 + 0.75 * r.x * r.x;
		float s = t + r.y * dur;
		float vuelta = floor(s / dur);
		float e = s - vuelta * dur;
		float nace = t - e;
		if (nace < 0.05 || nace > vida * 0.93) return;
		vec3 u = hash3(id + 40.0, seed + vuelta * 3.0);
		vec3 z = hash3(id + 3300.0, seed + vuelta * 7.0);
		a = hoja(g, nace) + rand_dir(u) * (0.25 + 2.0 * e * sqrt(z.x)) + vec3(viento * 0.3 * e, -3.5 * e * e / (1.0 + e), 0.0);
		b = a;
		float x = e / dur;
		tam = 0.24 + 0.14 * z.z;
		col = mix(mix(tinte, vec3(1.0, 0.72, 0.34), 0.65), brasa, smoothstep(0.0, 0.8, x)) * (0.35 + 3.2 * z.y * z.y * z.y) * (0.5 + 0.6 * fuerza) * (1.0 - x) * (1.0 - x) * suelto;
	}
}
