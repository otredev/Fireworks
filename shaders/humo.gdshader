shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "comun.gdshaderinc"
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float radius = 70.0;
uniform float life = 9.0;
uniform float wind = 3.0;
uniform float density = 1.0;
uniform vec3 light = vec3(0.0);
uniform float reparto = 0.0;   // 1: la luz entra por el centro de la nube, no pareja
varying vec2 v_uv;
varying flat vec2 v_off;
varying float v_a;

void vertex() {
	vec3 r = hash3(VERTEX.x, seed);
	vec3 r2 = hash3(VERTEX.x + 300.0, seed);
	float e = 1.0 - exp(-2.0 * t);
	vec3 p = origin + rand_dir(r) * radius * (0.15 + 0.6 * r.z) * e + vec3(wind * 1.3, -0.8, 0.0) * t;
	float size = radius * (0.35 + 0.35 * r2.x) * (0.5 + 0.5 * e + t * 0.07);
	v_uv = UV;
	v_off = r2.yz * 7.0;
	float u = t / life;
	v_a = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.35, 1.0, u)) * density;
	VERTEX = project(p) + UV * size * px_per_m(p.z);
}
void fragment() {
	float d = dot(v_uv, v_uv);
	float n1 = texture(noise_tex, v_uv * 0.22 + v_off + vec2(t * 0.006, 0.0)).r;
	float n2 = texture(noise_tex, v_uv * 0.55 - v_off - vec2(0.0, t * 0.011)).r;
	float a = smoothstep(1.0, 0.0, d + (n1 - 0.5) * 0.9) * smoothstep(0.28, 0.8, n1 * 0.6 + n2 * 0.4) * smoothstep(1.0, 0.7, d);
	a *= v_a * 0.6;
	vec3 lit = vec3(0.004, 0.005, 0.009) + light * (0.5 + 0.7 * n2) * mix(1.0, 0.45 + 1.5 * exp(-d * 2.2) * n1 * 1.6, reparto);
	COLOR = vec4(lit * a, a);
}
