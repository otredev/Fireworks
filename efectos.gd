extends RefCounted
## Efectos completos que llegan de Firestore como texto (documento «efectos»).
## Cada campo es un fuego:  opciones ### código
## El código define una función que coloca cada chispa; la app pone el dibujo, el tiempo y el azar.
##
##   void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam)
##     id  número de chispa · r, q  azar fijo de esa chispa (0..1)
##     a, b  extremos del trazo, en metros (iguales = punto) · col  color y brillo · tam  grosor en metros
##   A mano: t, dura, n, seed, viento, origin, color, suelo, PI, hash3(a, b), rand_dir(r), mano(edad)
##   mano(edad): dónde estaba el dedo hace «edad» segundos.

const OPCIONES := ["n", "duracion", "sigue", "categoria", "busca", "icono", "color", "sonido", "sonido2", "volumen", "tono", "cohete", "requiere", "azar"]
const SONIDOS := ["siseo", "crepitar", "salida", "estallido1", "estallido2", "estallido3"]
const RASTRO := 32
const PASO := 0.03

const ANTES := """shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://shaders/comun.gdshaderinc"
uniform float n = 100.0;
uniform float dura = 5.0;
uniform float viento = 3.0;
uniform float suelo = 0.0;
uniform vec3 color = vec3(1.0);
uniform vec3 rastro[32];
uniform float resto = 0.0;
varying vec3 v_col;
varying vec2 v_uv;
varying flat float v_largo;
vec3 mano(float edad) {
	if (edad <= resto) return mix(rastro[0], rastro[1], edad / max(resto, 0.0001));
	float x = clamp((edad - resto) / 0.03, 0.0, 29.99);
	int i = int(x);
	return mix(rastro[i + 1], rastro[i + 2], x - float(i));
}
"""

const DESPUES := """
void vertex() {
	float id = VERTEX.x;
	vec3 a = origin;
	vec3 b = vec3(1e9);
	vec3 col = vec3(0.0);
	float tam = 1.0;
	chispa(id, hash3(id, seed), hash3(id + 5000.0, seed), a, b, col, tam);
	if (b.x > 1e8) b = a;
	vec2 pa = project(a);
	vec2 pb = project(b);
	float w = max(0.0, tam) * px_per_m(a.z);
	float wm = max(w, 0.62);
	vec2 eje = pa - pb;
	float l = length(eje);
	eje = l > 0.01 ? eje / l : vec2(1.0, 0.0);
	v_largo = l * 0.5 / wm;
	v_uv = vec2(UV.x * (v_largo + 2.3), UV.y * 2.3);
	v_col = clamp(col, vec3(0.0), vec3(60.0)) * min(1.0, w / wm);
	VERTEX = (pa + pb) * 0.5 + eje * v_uv.x * wm + vec2(-eje.y, eje.x) * v_uv.y * wm;
	if (dot(v_col, v_col) < 0.000001 || any(isnan(VERTEX))) VERTEX = vec2(-100.0);
}
void fragment() {
	vec2 d = vec2(max(0.0, abs(v_uv.x) - v_largo), v_uv.y);
	float punta = mix(1.0, smoothstep(-v_largo - 0.5, v_largo, v_uv.x), step(1.5, v_largo));
	COLOR = vec4(v_col * max(0.0, exp(-dot(d, d) * 4.0) - 0.0008) * (0.12 + 0.88 * punta), 1.0);
}
"""


## Devuelve el shader listo, o null si el texto no compila.
static func compilar(codigo: String) -> Shader:
	if codigo.length() > 40000 or "#" in codigo or "while" in codigo or not "void chispa(" in codigo:
		return null
	var s := Shader.new()
	s.code = ANTES + codigo + DESPUES
	# Si no compila, Godot no llega a registrar sus parámetros.
	return s if s.get_shader_uniform_list().size() > 5 else null
