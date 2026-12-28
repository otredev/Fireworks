// Vuelo de cada estrella. Lo comparten las chispas y los hilos de humo, para que el humo salga justo de donde paso.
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

// Estilo realista: ninguna bomba es perfecta.
uniform vec3 sesgo = vec3(0.0);     // la explosion sale ladeada
uniform mat3 incl = mat3(1.0);      // las figuras, giradas
uniform float fallo = 0.0;          // fraccion de estrellas que no prenden o se apagan antes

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

// Velocidad inicial con las imperfecciones.
vec3 vel(float id, vec3 r) {
	vec3 v = incl * start_vel(id, r);
	return v * (1.0 + dot(v / max(length(v), 0.001), sesgo)) + sesgo * speed * 0.3;
}

// x: 0 si no prendio; y: parte de la vida que alcanza a arder.
vec2 defecto(float gid) {
	vec3 h = hash3(gid + 8100.0, seed + 3.0);
	if (h.x < fallo * 0.45) return vec2(0.0, 1.0);
	return vec2(1.0, h.x < fallo ? 0.28 + 0.5 * h.y : 1.0);
}
