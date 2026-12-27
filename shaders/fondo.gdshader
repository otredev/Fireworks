shader_type canvas_item;
render_mode unshaded;
#include "comun.gdshaderinc"
uniform int modo = 0;   // 0 cielo estrellado, 1 lago, 2 ciudad, 3 imagen propia, 4 camara
uniform sampler2D foto : filter_linear_mipmap, repeat_disable;
uniform sampler2D cam_y : filter_linear, repeat_disable;
uniform sampler2D cam_uv : filter_linear, repeat_disable;
uniform int cam_tipo = 0;      // 0 sin imagen, 1 RGB, 2 Y + CbCr
uniform float cam_aspecto = 1.7778;
uniform float cam_giro = 0.0;  // grados en sentido horario
uniform float brillo = 0.7;
uniform vec3 light = vec3(0.0);
uniform float light_x = 0.5;
uniform sampler2D noise_tex : filter_linear, repeat_enable;

float ridge(float x, float s, float f) {
	return texture(noise_tex, vec2(x * f, s)).r * 0.7 + texture(noise_tex, vec2(x * f * 6.0, s + 0.3)).r * 0.22 + texture(noise_tex, vec2(x * f * 37.0, s + 0.6)).r * 0.08;
}
vec3 estrellas(float x, float y) {
	vec2 g = vec2(x, y) * 62.0;
	vec3 r = hash3(floor(g.x) + 200.0, floor(g.y));
	vec2 dd = fract(g) - 0.15 - 0.7 * r.xy;
	float sz = 62.0 / vp.y * 0.9;
	float st = exp(-dot(dd, dd) / (sz * sz)) * pow(r.z, 34.0);
	return vec3(0.75, 0.85, 1.0) * st * 0.35 * (0.8 + 0.2 * sin(t * 3.0 + r.x * 40.0));
}

// Una fila de edificios. Devuelve color y, en a, si hay edificio.
vec4 edificios(float x, float h, float ancho, float alto, float semilla, float luces) {
	float id = floor(x / ancho);
	vec3 r = hash3(id + 800.0, semilla);
	float centro = exp(-pow(x * 0.9 + 0.15, 2.0) * 2.0);
	float cima = alto * (0.25 + 0.75 * r.x * r.x) * (0.45 + 0.75 * centro);
	float fx = fract(x / ancho);
	if (r.y > 0.6 && abs(fx - 0.5) < 0.22) cima *= 1.16;
	float dentro = step(h, cima) * step(0.0, h);
	vec2 v = vec2(fx * floor(4.0 + r.z * 3.0), h / 0.0085);
	vec3 q = hash3(id * 13.0 + floor(v.x) + 900.0, floor(v.y) + semilla * 50.0);
	vec2 f = fract(v);
	float hueco = step(0.25, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.75) * step(h, cima - 0.006);
	vec3 tono = mix(vec3(1.0, 0.58, 0.24), vec3(0.75, 0.85, 1.0), step(0.82, q.y));
	vec3 c = vec3(0.0012, 0.0015, 0.0026) + tono * hueco * step(0.66, q.x) * q.z * luces;
	return vec4(c, dentro);
}

void fragment() {
	vec2 uv = UV;
	float asp = vp.x / vp.y;
	float x = (uv.x - 0.5) * asp;
	float h = HORIZON - uv.y;            // altura sobre el horizonte
	if (modo == 0) {
		// Espacio limpio: ni bruma ni luz en el horizonte.
		COLOR = vec4(vec3(0.0004, 0.0005, 0.0011) + estrellas(x, uv.y), 1.0);
	} else if (modo == 3) {
		vec2 s = vec2(textureSize(foto, 0));
		float af = s.x / s.y;
		vec2 k = af > asp ? vec2(asp / af, 1.0) : vec2(1.0, af / asp);
		vec3 f = pow(texture(foto, (uv - 0.5) * k + 0.5).rgb, vec3(2.2)) * 0.5 * brillo * brillo;
		COLOR = vec4(f * (1.0 + light * 0.12), 1.0);
	} else if (modo == 4) {
		vec3 f = vec3(0.0);
		if (cam_tipo > 0) {
			// La imagen llega girada segun el sensor: se endereza y se recorta para llenar la pantalla.
			float a = radians(cam_giro);
			vec2 p = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
			vec2 tam = vec2(cam_aspecto, 1.0);
			vec2 girado = abs(cos(a)) * tam + abs(sin(a)) * tam.yx;
			p /= max(asp / girado.x, 1.0 / girado.y);
			vec2 q = vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y) / tam + 0.5;
			f = texture(cam_y, q).rgb;
			if (cam_tipo == 2) {
				vec2 cc = texture(cam_uv, q).rg - 0.5;
				f = f.rrr + vec3(1.402 * cc.y, -0.3441 * cc.x - 0.7141 * cc.y, 1.772 * cc.x);
			}
			f = pow(clamp(f, 0.0, 1.0), vec3(2.2)) * 0.5 * brillo * brillo;
		}
		COLOR = vec4(f * (1.0 + light * 0.10), 1.0);
	} else {
	vec3 c = mix(vec3(0.006, 0.0075, 0.015), vec3(0.0016, 0.0024, 0.0075), smoothstep(0.0, 0.75, h));
	c += vec3(0.011, 0.006, 0.003) * exp(-max(h, 0.0) * 11.0);
	// estrellas
	c += estrellas(x, uv.y) * smoothstep(0.02, 0.35, h) * (modo == 2 ? 0.5 : 1.0);
	// bruma iluminada por las explosiones
	float gl = exp(-pow((uv.x - light_x) * asp, 2.0) * 1.6);
	c += light * (0.008 + 0.014 * gl) * (0.35 + exp(-max(h, 0.0) * 5.0));
	if (modo == 2) {
		c += vec3(0.012, 0.007, 0.005) * exp(-max(h, 0.0) * 7.0);
		vec4 e = edificios(x + 0.013, h, 0.031, 0.25, 3.0, 0.22);
		c = mix(c, e.rgb + light * 0.006 * gl, e.a);
		e = edificios(x, h, 0.047, 0.15, 7.0, 0.55);
		c = mix(c, e.rgb + light * 0.004 * gl, e.a);
	} else {
	// colinas lejanas y arboles cercanos
	float far = 0.025 + 0.085 * ridge(x + 3.0, 0.21, 0.16);
	float near = 0.006 + 0.038 * ridge(x + 9.0, 0.63, 0.5);
	float px = 1.0 / vp.y;
	c = mix(c, vec3(0.0032, 0.0042, 0.008) + light * 0.010 * gl, smoothstep(px, -px, h - far));
	c = mix(c, vec3(0.0008, 0.001, 0.0016) + light * 0.0035 * gl, smoothstep(px, -px, h - near));
	}
	// luces del pueblo en la orilla
	float cell = floor(x * 60.0);
	vec3 q = hash3(cell + 500.0, 11.0);
	if (q.z > 0.55) {
		vec2 lp = vec2((cell + 0.2 + 0.6 * q.x) / 60.0, 0.003 + 0.012 * q.y);
		float l = length(vec2(x, h) - lp) * vp.y;
		c += mix(vec3(1.0, 0.55, 0.2), vec3(1.0, 0.85, 0.65), q.y) * exp(-l * l * 0.55) * 1.3 * q.x;
	}
	COLOR = vec4(c, 1.0);
	}
}
