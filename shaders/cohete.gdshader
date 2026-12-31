shader_type canvas_item;
render_mode blend_add, unshaded;
#include "comun.gdshaderinc"
#include "subida.gdshaderinc"
uniform float n = 160.0;
uniform float power = 1.0;
varying vec3 v_col;
varying vec2 v_uv;

void vertex() {
	float id = VERTEX.x;
	v_uv = UV;
	vec3 r = hash3(id, seed);
	vec3 r2 = hash3(id + 700.0, seed);
	vec2 o = vec2(-100.0);
	v_col = vec3(0.0);
	if (id < 1.0) {
		vec3 p = path(t);
		if (t < rise) {
			o = project(p) + UV * max(px_per_m(0.0) * 0.8, 1.4) * 2.0;
			v_col = vec3(1.0, 0.72, 0.4) * 5.0 * power * mix(1.0, 0.25, t / rise);
		}
	} else {
		float te = (id + r.x) / n * rise * 0.93;
		float a = t - te;
		float l = 0.18 + 0.75 * r.y * r.y;
		if (a > 0.0 && a < l) {
			vec3 p = path(te) + rand_dir(r2) * 6.0 * sqrt(r.z) * (1.0 - exp(-2.5 * a)) / 2.5 + vec3(2.0, -6.0 * a, 0.0) * a;
			o = project(p) + UV * max(px_per_m(0.0) * 0.3, 0.62) * 2.3;
			float c = a / l;
			v_col = mix(vec3(1.0, 0.7, 0.35), vec3(1.0, 0.22, 0.03), c) * (1.0 - c) * (0.4 + 3.4 * r2.x * r2.x * r2.x) * power;
		}
	}
	VERTEX = o;
}
void fragment() { COLOR = vec4(v_col * max(0.0, exp(-dot(v_uv, v_uv) * 4.5) - 0.011), 1.0); }
