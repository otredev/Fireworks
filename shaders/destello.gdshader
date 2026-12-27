shader_type canvas_item;
render_mode blend_add, unshaded;
#include "comun.gdshaderinc"
uniform vec3 color = vec3(1.0);
uniform float amount = 0.0;
uniform float size = 60.0;
varying vec2 v_uv;
void vertex() {
	v_uv = UV;
	VERTEX = project(origin) + UV * size * px_per_m(0.0);
}
void fragment() {
	float d = length(v_uv);
	float g = 0.02 / (d * d + 0.006) * smoothstep(1.0, 0.25, d);
	COLOR = vec4(color * g * amount, 1.0);
}
