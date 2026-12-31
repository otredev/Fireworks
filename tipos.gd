extends RefCounted
## Catálogo de fuegos. Para inventar uno nuevo, copia un bloque y cambia los números.
## r: radio en metros · life: segundos · trail: segundos de estela · n: chispas
## cat: sección del menú · busca: palabras extra para el buscador
## volumen y tono del estallido: 1 es normal; tono bajo, más grave
## directo: empieza donde tocas, sin cohete · suelo: sale desde abajo
## tintes: dorado casi siempre, pero a veces sale de otro color o multicolor
## El icono de cada tipo se dibuja en icono.gd con el mismo nombre.

const ROJO := Vector3(1.0, 0.07, 0.05)
const VERDE := Vector3(0.10, 1.0, 0.18)
const AZUL := Vector3(0.10, 0.24, 1.0)
const VIOLETA := Vector3(0.58, 0.12, 1.0)
const ORO := Vector3(1.0, 0.55, 0.16)
const PLATA := Vector3(0.85, 0.92, 1.0)
const CIAN := Vector3(0.08, 0.75, 1.0)
const ROSA := Vector3(1.0, 0.13, 0.42)
const LIMON := Vector3(0.95, 0.85, 0.10)
const COLORES := [ROJO, VERDE, AZUL, VIOLETA, ORO, PLATA, CIAN, ROSA]

## Tonos para los dorados que cambian de color, algo más claros para que brillen.
const TINTES := [Vector3(1.0, 0.10, 0.07), Vector3(0.14, 1.0, 0.24), Vector3(0.14, 0.34, 1.0), Vector3(0.62, 0.18, 1.0),
	Vector3(0.10, 0.80, 1.0), Vector3(1.0, 0.18, 0.50), Vector3(0.86, 0.93, 1.0), Vector3(1.0, 0.88, 0.16)]

const CATEGORIAS_BASE := ["Flores", "Dorados", "Figuras", "Efectos", "Desde el suelo"]

## Los fuegos de fábrica. Los que se usan están en TIPOS: estos más los que lleguen de Firestore (remoto.gd).
const BASE := {
	"Peonía": {volumen = 1.3, tono = 1.1, cat = "Flores", busca = "esfera bola clasico", n = 380, r = 88.0, drag = 2.3, life = 2.1, trail = 0.16, width = 0.85, power = 9.0, core = 0.22, dos_colores = true},
	"Crisantemo": {volumen = 1.4, tono = 1.05, cat = "Flores", busca = "esfera estela rayos", n = 300, r = 98.0, drag = 1.9, life = 2.7, trail = 0.85, width = 0.58, power = 7.0, trail_power = 1.5, strobe = 0.6, dos_colores = true},
	"Dalia": {volumen = 1.35, tono = 0.98, cat = "Flores", busca = "petalos grande esfera", n = 64, r = 92.0, drag = 1.8, life = 2.6, trail = 0.45, width = 1.7, power = 9.0, trail_power = 1.4, core = 0.3, dos_colores = true},
	"Fantasma": {volumen = 0.8, tono = 1.05, cat = "Flores", busca = "cambia color barrido ola", n = 360, r = 92.0, drag = 2.1, life = 2.9, trail = 0.12, width = 0.85, power = 9.0, barrido = 0.32, dos_colores = true, contraste = true},
	"Saturno": {volumen = 1.15, tono = 1.0, cat = "Flores", busca = "planeta anillo esfera", n = 330, r = 98.0, drag = 2.2, life = 2.4, trail = 0.16, width = 0.85, power = 9.0, kind = 1, core = 0.62, core_speed = 0.55, spread = 0.015},

	"Sauce": {volumen = 1.15, tono = 0.76, cat = "Dorados", busca = "oro lluvia cae willow", n = 260, r = 100.0, drag = 1.35, grav = 25.0, life = 5.0, trail = 2.4, width = 0.6, power = 5.0, glitter = 1.0, trail_power = 3.4, spread = 0.14, color = ORO, tintes = true},
	"Palmera": {volumen = 1.25, tono = 0.82, cat = "Dorados", busca = "oro ramas arbol", n = 130, r = 100.0, drag = 1.5, life = 2.9, trail = 1.5, width = 0.8, power = 7.0, glitter = 0.75, trail_power = 2.2, kind = 3, color = ORO, tintes = true},
	"Kamuro": {volumen = 1.45, tono = 0.72, cat = "Dorados", busca = "oro corona brocado parpadeo", n = 340, r = 108.0, drag = 1.7, grav = 18.0, life = 4.2, trail = 1.9, width = 0.55, power = 5.5, glitter = 1.0, trail_power = 3.0, strobe = 1.0, spread = 0.1, color = PLATA, tintes = true},
	"Cola de caballo": {volumen = 0.75, tono = 0.85, cat = "Dorados", busca = "oro cae lluvia", n = 170, r = 62.0, drag = 0.8, grav = 30.0, life = 3.6, trail = 1.6, width = 0.7, power = 5.5, glitter = 0.9, trail_power = 2.2, spread = 0.4, color = ORO, tintes = true},
	"Araña": {volumen = 1.3, tono = 1.2, cat = "Dorados", busca = "patas rapido lineas", n = 60, r = 112.0, drag = 3.4, life = 1.7, trail = 1.4, width = 0.65, power = 7.0, glitter = 0.35, trail_power = 3.4, spread = 0.03, color = ORO, tintes = true},

	"Corazón": {volumen = 0.75, tono = 1.05, cat = "Figuras", busca = "amor san valentin", n = 110, r = 72.0, drag = 2.2, life = 2.6, trail = 0.2, width = 1.0, power = 10.0, kind = 2, spread = 0.012, color = ROSA},
	"Estrella": {volumen = 0.8, tono = 1.1, cat = "Figuras", busca = "cinco puntas navidad", n = 130, r = 88.0, drag = 2.2, life = 2.6, trail = 0.18, width = 1.0, power = 10.0, kind = 6, spread = 0.01, color = LIMON},
	"Carita feliz": {volumen = 0.75, tono = 1.1, cat = "Figuras", busca = "sonrisa cara emoji", n = 150, r = 84.0, drag = 2.2, life = 2.8, trail = 0.12, width = 1.0, power = 10.0, kind = 7, spread = 0.008, color = LIMON},
	"Mariposa": {volumen = 0.55, tono = 1.1, cat = "Figuras", busca = "alas insecto animal", n = 170, r = 82.0, drag = 2.2, life = 2.7, trail = 0.16, width = 0.95, power = 10.0, kind = 8, spread = 0.01, dos_colores = true},
	"Anillo": {volumen = 0.9, tono = 1.12, cat = "Figuras", busca = "circulo aro", n = 150, r = 84.0, drag = 2.2, life = 2.3, trail = 0.22, width = 0.95, power = 10.0, kind = 1, core = 0.4, spread = 0.015},
	"Espiral": {volumen = 0.8, tono = 1.05, cat = "Figuras", busca = "galaxia remolino caracol", n = 190, r = 96.0, drag = 2.1, life = 2.6, trail = 0.22, width = 0.9, power = 9.5, kind = 9, spread = 0.01, dos_colores = true},

	"Crepitante": {volumen = 1.0, tono = 1.1, cat = "Efectos", busca = "chispas crackle truenos", n = 190, r = 86.0, drag = 2.0, life = 1.9, trail = 0.9, width = 0.6, power = 6.0, glitter = 0.6, trail_power = 2.2, crepita = true, color = ORO, tintes = true},
	"Crucetas": {volumen = 0.9, tono = 1.05, cat = "Efectos", busca = "cruz divide crossette", n = 112, r = 80.0, drag = 1.5, life = 2.2, trail = 0.45, width = 0.9, power = 8.0, trail_power = 1.8, kind = 5, parte = 0.85},
	"Abejas": {volumen = 0.5, tono = 1.25, cat = "Efectos", busca = "enjambre peces nadan zumban", n = 80, r = 40.0, drag = 2.8, grav = 5.0, life = 3.3, trail = 0.42, width = 0.5, power = 8.0, glitter = 0.8, trail_power = 3.4, remolino = 21.0, spread = 0.45, color = PLATA},
	"Estrobo": {volumen = 0.85, tono = 0.95, cat = "Efectos", busca = "parpadeo destellos blanco", n = 260, r = 90.0, drag = 1.9, grav = 6.0, life = 4.2, trail = 0.1, width = 0.8, power = 8.0, strobe = 1.0, spread = 0.3, color = PLATA},
	"Medusa": {volumen = 0.5, tono = 0.85, cat = "Efectos", busca = "mar tentaculos animal", n = 260, r = 84.0, drag = 1.9, grav = 7.0, life = 3.2, trail = 0.6, width = 0.7, power = 7.0, trail_power = 1.6, kind = 12, dos_colores = true},

	"Volcán": {cat = "Desde el suelo", busca = "fuente chorro", n = 700, r = 90.0, drag = 0.45, grav = 38.0, life = 2.9, trail = 0.5, width = 0.5, power = 5.0, glitter = 0.85, trail_power = 1.5, kind = 10, cono = 0.24, spread = 0.22, emite = 5.0, suelo = true, directo = true, color = ORO, tintes = true},
	"Vela romana": {cat = "Desde el suelo", busca = "bolas disparos candela", bolas = 12, ritmo = 0.62, drag = 0.5, grav = 26.0, suelo = true, directo = true, color = ORO},
}

static var TIPOS: Dictionary = BASE.duplicate(true)
static var CATEGORIAS: Array = CATEGORIAS_BASE.duplicate()

const NUMERICOS := ["drag", "grav", "life", "trail", "width", "power", "glitter", "trail_power", "strobe", "spread",
	"core", "core_speed", "kind", "emite", "parte", "remolino", "barrido", "cono"]
