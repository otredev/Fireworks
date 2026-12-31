// Detalle fino de las estelas, calculado en cada pixel: hilos rotos y polvo que centellea.
// Las distancias van en metros y se cuentan desde donde se solto cada punto, asi el dibujo queda quieto en el aire.
uniform sampler2D ruido : filter_linear, repeat_enable;
// Los fuegos dorados salen a veces de otro color: main.gd elige los tonos y aqui se cambia el oro por ellos.
// Lo casi blanco (cabezas, destellos) sigue blanco. Con varios tonos, cada estrella lleva el suyo.
uniform float app_tonos = 0.0;
uniform vec3 app_tono[5];
vec3 app_tinte(vec3 c, float id) {
	float l = max(c.r, max(c.g, c.b));
	if (app_tonos < 0.5 || l <= 0.0) return c;
	vec3 k = app_tono[int(hash3(id, 411.0).x * 0.999 * app_tonos)];
	k = pow(k, vec3(0.75 + 0.6 * (1.0 - c.g / l)));                  // al enfriarse, mas profundo
	k *= mix(1.7, 1.0, clamp(dot(k, vec3(0.3, 0.6, 0.1)) * 1.6, 0.0, 1.0));   // el azul y el rojo se ven mas apagados
	return l * mix(k, vec3(1.0, 0.95, 0.9), 0.75 * smoothstep(0.42, 0.95, c.b / l));
}
float ppm() { return FOCAL * vp.y / DIST; }
float onda(float x, float id) {
	return clamp((texture(ruido, vec2(x * 0.0171, id * 0.1373 + 0.31)).r - 0.22) * 1.8, 0.0, 1.0);
}
float hebra(float y, float grosor) {
	float w = max(grosor, 0.62 / ppm());
	return exp(-y * y / (w * w)) * min(1.0, grosor / w);
}
float motas(vec2 m, float celda, float cuantas, float id, float ritmo) {
	float c = max(celda, 2.2 / ppm());
	vec2 g = floor(m / c);
	vec3 h = hash3(g.x * 32.0 + g.y + 16.0, id * 7.0 + seed);
	if (h.x > cuantas) return 0.0;
	vec2 d = (m / c - g - 0.25 - 0.5 * h.yz) * c * ppm() / 0.72;
	vec3 z = hash3(g.x * 32.0 + g.y + floor(t * ritmo + h.y * 9.0) * 577.0, id + 77.0);
	return exp(-dot(d, d)) * (0.15 + 2.6 * z.x * z.x * z.x) * (0.4 + 1.2 * h.z);
}
// Estela completa: hilo irregular mas polvo. k = (edad, cuantas motas, 0..1 cuanto polvo)
vec3 estela(vec2 m, vec3 c1, vec3 c2, vec3 k, float id, float grosor) {
	float roto = onda(m.x * 1.9, id) * 0.55 + onda(m.x * 6.5, id + 0.37) * 0.45;
	float curva = (onda(m.x * 3.1, id + 0.7) - 0.5) * 0.9 * min(1.0, k.x) * k.z;
	float suave = mix(1.0, 0.12 + 2.3 * smoothstep(0.38, 0.86, roto), clamp(k.x * 3.5, 0.0, 1.0));
	vec3 c = c1 * hebra(m.y - curva, grosor) * suave;
	if (k.z > 0.02) {
		c += c2 * (motas(m, 0.42, k.y, id, 24.0) + motas(m + vec2(3.7, 9.1), 0.75, k.y * 0.6, id + 50.0, 15.0)) * exp(-m.y * m.y / (0.25 + 1.1 * k.x));
	}
	return c;
}
