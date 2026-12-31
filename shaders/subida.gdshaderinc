// Camino del cohete, comun a sus chispas y a su cola.
uniform vec3 target = vec3(0.0, 200.0, 0.0);
uniform float rise = 2.2;
uniform vec2 desvio = vec2(0.0);   // estilo realista: metros que se aparta y que serpentea

vec3 path(float s) {
	float u = clamp(s / rise, 0.0, 1.0);
	float e = 1.0 - (1.0 - u) * (1.0 - u);
	vec3 p = mix(origin, target, vec3(u, e, u));
	p.x += sin(u * 16.0 + seed) * 0.7 * u + (desvio.x * 4.0 + desvio.y * sin(u * 9.0 + seed)) * u * (1.0 - u);
	return p;
}

