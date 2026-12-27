shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Junta escena + resplandor, refleja el cielo en el lago y ajusta la exposicion.
uniform sampler2D scene : filter_linear, repeat_disable;
uniform sampler2D b1 : filter_linear, repeat_disable;
uniform sampler2D b2 : filter_linear, repeat_disable;
uniform sampler2D b3 : filter_linear, repeat_disable;
uniform sampler2D b4 : filter_linear, repeat_disable;
uniform sampler2D b5 : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float aspect = 1.7778;
uniform float t = 0.0;
uniform float bloom = 1.0;
uniform bool agua = false;
uniform float halo = 1.0;   // resplandor ancho, el que parece bruma
const float HY = 0.80;

// Ampliacion bicubica (B-spline en 4 lecturas): el resplandor queda redondo, sin cuadros.
vec3 soft(sampler2D s, vec2 uv) {
	vec2 n = vec2(textureSize(s, 0));
	vec2 p = uv * n - 0.5;
	vec2 f = fract(p);
	p -= f;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 g0 = w0 + w1;
	vec2 g1 = 1.0 - g0;
	vec2 h0 = (p - 0.5 + w1 / g0) / n;
	vec2 h1 = (p + 1.5 + w3 / g1) / n;
	return (texture(s, h0).rgb * g0.x + texture(s, vec2(h1.x, h0.y)).rgb * g1.x) * g0.y
		+ (texture(s, vec2(h0.x, h1.y)).rgb * g0.x + texture(s, h1).rgb * g1.x) * g1.y;
}
vec3 glow(vec2 uv) {
	return (soft(b1, uv) * 0.20 + soft(b2, uv) * 0.17 + soft(b3, uv) * 0.14 + (soft(b4, uv) * 0.11 + soft(b5, uv) * 0.09) * halo) * bloom;
}
vec3 tone(vec3 x) {
	x = mat3(vec3(0.93, 0.035, 0.035), vec3(0.035, 0.93, 0.035), vec3(0.035, 0.035, 0.93)) * x;
	return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}
void fragment() {
	vec2 uv = UV;
	vec3 c;
	if (!agua || uv.y < HY) {
		c = texture(scene, uv).rgb + glow(uv);
	} else {
		float d = (uv.y - HY) / (1.0 - HY);
		float z = 1.0 / (d + 0.035);
		vec2 w = vec2((uv.x - 0.5) * aspect * z * 0.10, z * 0.42);
		float n1 = texture(noise_tex, w + vec2(t * 0.010, t * 0.022)).r - 0.5;
		float n2 = texture(noise_tex, w * vec2(2.3, 2.7) + vec2(-t * 0.017, t * 0.031)).r - 0.5;
		float nn = n1 + n2 * 0.7;
		float amp = 0.25 + 0.75 * d;
		vec2 m = vec2(uv.x + nn * 0.035 * amp, HY - d * 0.74 + n2 * 0.10 * amp);
		c = vec3(0.0);
		for (int i = 0; i < 6; i++) {
			float o = (float(i) - 2.5) * 0.022 * amp;
			vec2 s = vec2(m.x + o * nn * 0.6, clamp(m.y + o, 0.002, HY - 0.002));
			c += min(texture(scene, s).rgb, vec3(5.0)) + soft(b1, s) * 0.5;
		}
		c /= 6.0;
		m.y = clamp(m.y, 0.002, HY - 0.002);
		c += glow(m) * 1.1;
		c *= mix(0.85, 0.5, d) * (1.0 + nn * 0.9);
		c += vec3(0.0006, 0.001, 0.002);
		c += glow(uv) * 0.6;
	}
	c = tone(c * 1.15);
	c = mix(12.92 * c, 1.055 * pow(max(c, vec3(1e-5)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
	vec2 q = uv - 0.5;
	c *= 1.0 - dot(q, q) * 0.35;
	c += (fract(sin(dot(FRAGCOORD.xy + fract(t) * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 110.0;
	COLOR = vec4(c, 1.0);
}
