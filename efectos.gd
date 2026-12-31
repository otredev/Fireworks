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
##   Con tam negativo la pieza es una nube de humo con textura (desde la 1.15). Sale gris: «col» solo decide cuánto brilla.
##
## Estelas finas (desde la 1.15): con la opción «cintas», el código añade dos funciones más.
##   void cinta(float id, float x, vec3 r, vec3 q, inout vec3 p, inout float ancho, inout float metro, inout vec3 c1, inout vec3 c2, inout vec4 k)
##     x  0 en la punta, 1 al final · p  punto de la estela · ancho  medio ancho en metros
##     metro  distancia recorrida al soltar ese punto (fija el dibujo al aire) · c1, c2, k  datos para tinta()
##   vec3 tinta(vec2 m, float x, vec3 c1, vec3 c2, vec4 k, float id)   color de cada píxel; m = (metro, desvío lateral)
##     Ayudas: hebra(y, grosor) hilo fino · motas(m, celda, cuantas, id, ritmo) polvo brillante · onda(x, id) azar suave 0..1

const OPCIONES := ["n", "duracion", "sigue", "categoria", "busca", "icono", "color", "sonido", "sonido2", "volumen", "tono", "cohete", "cintas", "requiere", "azar"]
const SONIDOS := ["siseo", "crepitar", "salida", "estallido1", "estallido2", "estallido3"]
const RASTRO := 32
const PASO := 0.03

const ANTES := """shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://shaders/comun.gdshaderinc"
#include "res://shaders/estelas.gdshaderinc"
uniform float n = 100.0;
uniform float dura = 5.0;
uniform float viento = 3.0;
uniform float suelo = 0.0;
uniform vec3 color = vec3(1.0);
uniform vec3 rastro[32];
uniform float resto = 0.0;
uniform vec3 app_luz = vec3(0.0);   // lo que alumbran los demás fuegos
vec3 mano(float edad) {
	if (edad <= resto) return mix(rastro[0], rastro[1], edad / max(resto, 0.0001));
	float x = clamp((edad - resto) / 0.03, 0.0, 29.99);
	int i = int(x);
	return mix(rastro[i + 1], rastro[i + 2], x - float(i));
}
"""

const DESPUES := """
varying vec3 v_col;
varying vec2 v_uv;
varying flat float v_largo;
varying flat vec3 v_nube;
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
	v_nube = tam < 0.0 ? vec3(1.0, hash3(id + 333.0, seed).xy) : vec3(0.0);
	float w = abs(tam) * px_per_m(a.z);
	float wm = max(w, 0.62);
	vec2 eje = pa - pb;
	float l = length(eje);
	eje = l > 0.01 ? eje / l : vec2(1.0, 0.0);
	v_largo = l * 0.5 / wm;
	v_uv = vec2(UV.x * (v_largo + 2.3), UV.y * 2.3);
	col = clamp(col, vec3(0.0), vec3(60.0));
	if (tam < 0.0) {
		// Humo gris y casi invisible: se ve en el fogonazo propio y cuando otro fuego lo alumbra.
		float l = max(col.r, max(col.g, col.b));
		v_col = mix(vec3(0.60, 0.62, 0.67), col / max(l, 0.0001), 0.10) * l * l / (l + 0.10) * 0.35 + app_luz * sqrt(l) * 0.16;
	} else {
		v_col = app_tinte(col, id) * min(1.0, w / wm);
		if (tam > 60.0 && app_tonos > 0.5) v_col = mix(v_col, vec3(max(col.r, max(col.g, col.b))) * 0.7, 0.75) * 0.5;   // el resplandor no pinta el cielo
	}
	VERTEX = (pa + pb) * 0.5 + eje * v_uv.x * wm + vec2(-eje.y, eje.x) * v_uv.y * wm;
	if (dot(v_col, v_col) < 0.000001 || any(isnan(VERTEX))) VERTEX = vec2(-100.0);
}
void fragment() {
	if (v_nube.x > 0.5) {
		// Humo: el relieve sale de comparar el ruido con el mismo ruido corrido hacia la luz.
		vec2 u = v_uv * 0.085 + v_nube.yz * 7.0;
		float n1 = texture(ruido, u + t * 0.0025).r;
		float n2 = texture(ruido, u * 2.7 - t * 0.004).r;
		float n3 = texture(ruido, u - normalize(v_uv + 0.001) * 0.022 + t * 0.0025).r;
		float bulto = n1 * 0.68 + n2 * 0.32 - dot(v_uv, v_uv) * 0.055;
		float borde = 1.0 - smoothstep(1.5, 2.3, length(v_uv));
		COLOR = vec4(v_col * smoothstep(0.30, 0.62, bulto) * borde * clamp(0.62 + (n1 - n3) * 5.5 + (n2 - 0.5) * 0.7, 0.12, 1.7), 1.0);
	} else {
	vec2 d = vec2(max(0.0, abs(v_uv.x) - v_largo), v_uv.y);
	float punta = mix(1.0, smoothstep(-v_largo - 0.5, v_largo, v_uv.x), step(1.5, v_largo));
	COLOR = vec4(v_col * max(0.0, exp(-dot(d, d) * 4.0) - 0.0008) * (0.12 + 0.88 * punta), 1.0);
	}
}
"""

const CINTAS := """
varying vec2 v_m;
varying vec3 v_c1;
varying vec3 v_c2;
varying vec4 v_k;
varying float v_x;
varying flat float v_id;
void vertex() {
	v_id = VERTEX.x;
	v_x = UV.x;
	vec3 r = hash3(v_id, seed);
	vec3 q = hash3(v_id + 5000.0, seed);
	vec3 p = origin;
	vec3 p2 = origin;
	float ancho = 0.0;
	float ancho2 = 0.0;
	float metro = 0.0;
	float metro2 = 0.0;
	v_c1 = vec3(0.0);
	v_c2 = vec3(0.0);
	v_k = vec4(0.0);
	vec3 c1;
	vec3 c2;
	vec4 k;
	cinta(v_id, v_x, r, q, p, ancho, metro, v_c1, v_c2, v_k);
	float dx = v_x > 0.5 ? -0.02 : 0.02;
	cinta(v_id, v_x + dx, r, q, p2, ancho2, metro2, c1, c2, k);
	vec2 a = project(p);
	vec2 e = (project(p2) - a) * sign(dx);
	float l = length(e);
	e = l > 0.0001 ? e / l : vec2(0.0, 1.0);
	float w = max(ancho, 1.8 / ppm());
	v_m = vec2(metro, UV.y * w);
	VERTEX = a + vec2(-e.y, e.x) * UV.y * w * px_per_m(p.z);
	if (ancho <= 0.0 || any(isnan(VERTEX))) VERTEX = vec2(-100.0);
}
void fragment() {
	// El final siempre se desvanece: ninguna estela termina en un corte recto.
	float fin = 1.0 - smoothstep(0.35, 1.0, v_x);
	COLOR = vec4(app_tinte(clamp(tinta(v_m, v_x, v_c1, v_c2, v_k, v_id), vec3(0.0), vec3(60.0)), v_id) * fin * fin * (0.4 + 0.6 * fin), 1.0);
}
"""


## Devuelve los shaders listos (chispas y, si las hay, cintas), o una lista vacía si el texto no compila.
static func compilar(codigo: String) -> Array:
	if codigo.length() > 40000 or "#" in codigo or "while" in codigo or not "void chispa(" in codigo:
		return []
	var r := []
	for final: String in ([DESPUES, CINTAS] if "void cinta(" in codigo else [DESPUES]):
		var s := Shader.new()
		s.code = ANTES + codigo + final
		# Si no compila, Godot no llega a registrar sus parámetros.
		if s.get_shader_uniform_list().size() <= 5:
			return []
		r.append(s)
	return r
