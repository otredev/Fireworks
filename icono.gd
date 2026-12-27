extends Control
## Iconos dibujados por código: cada uno imita la forma del fuego que representa.

var nombre := "":
	set(v):
		nombre = v
		queue_redraw()

const ORO := Color(1.0, 0.74, 0.34)
const PLATA := Color(0.88, 0.94, 1.0)
const ROJO := Color(1.0, 0.36, 0.32)
const VERDE := Color(0.42, 0.95, 0.5)
const AZUL := Color(0.42, 0.62, 1.0)
const CIAN := Color(0.4, 0.86, 1.0)
const ROSA := Color(1.0, 0.45, 0.68)
const VIOLETA := Color(0.75, 0.5, 1.0)
const LIMON := Color(1.0, 0.9, 0.35)
const GRIS := Color(0.72, 0.76, 0.88)

const Tipos := preload("res://tipos.gd")

var _c: Vector2
var _s: float


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 40)


func _p(x: float, y: float) -> Vector2:
	return _c + Vector2(x, y) * _s


func _punto(x: float, y: float, r: float, col: Color) -> void:
	draw_circle(_p(x, y), r * _s, col, true, -1.0, true)


func _linea(pts: Array, w: float, col: Color, desvanece := false) -> void:
	var a := PackedVector2Array()
	var cs := PackedColorArray()
	for i in pts.size():
		a.append(_p(pts[i].x, pts[i].y))
		cs.append(Color(col, lerpf(0.15, 1.0, float(i) / (pts.size() - 1)) if desvanece else 1.0))
	draw_polyline_colors(a, cs, w * _s, true)


func _aro(n: int, r: float, tam: float, col: Color, fase := 0.0, ry := -1.0) -> void:
	for i in n:
		var a := TAU * i / n + fase
		_punto(cos(a) * r, sin(a) * (r if ry < 0.0 else ry), tam, col)


## Rayos desde el centro que caen: caida curva la punta hacia abajo.
func _rayos(n: int, r0: float, r1: float, w: float, col: Color, caida := 0.0, punta := 0.0, a0 := 0.0, a1 := TAU, cy := 0.0) -> void:
	for i in n:
		var a := a0 + (a1 - a0) * (float(i) / n if is_equal_approx(a1 - a0, TAU) else float(i) / (n - 1))
		var pts := []
		for k in 7:
			var u := k / 6.0
			var r := lerpf(r0, r1, u)
			pts.append(Vector2(cos(a) * r, sin(a) * r + caida * u * u + cy))
		_linea(pts, w, col, true)
		if punta > 0.0:
			_punto(pts[6].x, pts[6].y, punta, col)


func _curva(f: Callable, n: int, tam: float, col: Color) -> void:
	for i in n:
		var q: Vector2 = f.call(float(i) / n)
		_punto(q.x, q.y, tam, col)


func _color(v: Vector3) -> Color:
	return Color(v.x, v.y, v.z).linear_to_srgb().lerp(Color.WHITE, 0.15)


func _dibujo_puntos(d: Dictionary) -> void:
	var tam := clampf(1.7 / sqrt(float(d.puntos.size())), 0.05, 0.13)
	var col := _color(d.get("color", Tipos.LIMON))
	for q in d.puntos:
		_punto(q[0].x * 0.88, -q[0].y * 0.88, tam, col if q[1] == Vector3.ZERO else _color(q[1]))


func _draw() -> void:
	_c = size * 0.5
	_s = minf(size.x, size.y) * 0.5
	var que := nombre
	var ficha: Dictionary = Tipos.TIPOS.get(nombre, {})
	if ficha.has("icono") or ficha.has("efecto"):
		_dibujo_puntos({puntos = ficha.get("icono", [[Vector2.ZERO, Vector3.ZERO], [Vector2(0.6, 0.6), Vector3.ZERO], [Vector2(-0.6, 0.6), Vector3.ZERO], [Vector2(0.6, -0.6), Vector3.ZERO], [Vector2(-0.6, -0.6), Vector3.ZERO]]), color = ficha.color})
		return
	if ficha.has("puntos"):
		_dibujo_puntos(ficha)
		return
	if ficha.has("base"):
		que = ficha.base               # los que llegan de Firestore usan el icono de su base y una muestra de color
		if ficha.has("muestra") and ficha.base != nombre:
			_punto(0.78, 0.78, 0.2, _color(ficha.color))
	match que:
		"Al azar":
			var r := Rect2(_p(-0.66, -0.66), Vector2(1.32, 1.32) * _s)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(GRIS, 0.16)
			sb.border_color = GRIS
			sb.set_border_width_all(maxi(1, int(0.1 * _s)))
			sb.set_corner_radius_all(int(0.3 * _s))
			draw_style_box(sb, r)
			for q in [[-0.3, -0.3, ROJO], [0.3, -0.3, ORO], [0.0, 0.0, PLATA], [-0.3, 0.3, CIAN], [0.3, 0.3, VERDE]]:
				_punto(q[0], q[1], 0.12, q[2])
		"Peonía":
			_aro(14, 0.86, 0.085, AZUL)
			_aro(10, 0.58, 0.085, AZUL, 0.3)
			_aro(6, 0.26, 0.085, ORO)
		"Crisantemo":
			_rayos(14, 0.12, 0.84, 0.075, CIAN, 0.0, 0.08)
		"Dalia":
			_rayos(8, 0.2, 0.72, 0.13, ROSA, 0.0, 0.17)
			_punto(0, 0, 0.14, LIMON)
		"Fantasma":
			for ry in [0.88, 0.5]:
				for i in 14 if ry > 0.6 else 8:
					var a := TAU * i / (14 if ry > 0.6 else 8)
					_punto(cos(a) * ry, sin(a) * ry, 0.09, VERDE.lerp(VIOLETA, smoothstep(-0.3, 0.3, cos(a) * ry)))
			_punto(0, 0, 0.09, VERDE.lerp(VIOLETA, 0.5))
		"Saturno":
			_punto(0, 0, 0.42, Color(ORO, 0.95))
			draw_set_transform(_c, -0.35, Vector2(1, 0.34))
			draw_arc(Vector2.ZERO, 0.88 * _s, 0, TAU, 40, CIAN, 0.13 * _s, true)
			draw_set_transform(Vector2.ZERO)
			_linea([Vector2(-0.3, -0.24), Vector2(0.02, -0.36), Vector2(0.3, -0.24)], 0.16, ORO)
		"Sauce":
			for x in [-0.86, -0.56, -0.24, 0.24, 0.56, 0.86]:
				var pts := []
				for k in 10:
					var u := k / 9.0
					pts.append(Vector2(x * (1.0 - pow(1.0 - u, 2.4)), -0.5 - 0.7 * u * (1 - u) + 1.35 * u * u * u * (1.15 - absf(x) * 0.35)))
				_linea(pts, 0.085, ORO, true)
		"Palmera":
			_linea([Vector2(0.06, 0.92), Vector2(0.0, 0.4), Vector2(0, -0.12)], 0.09, Color(ORO, 0.55))
			_rayos(7, 0.06, 0.8, 0.15, ORO, 0.42, 0.1, PI * 0.98, TAU + 0.06, -0.14)
		"Kamuro":
			_rayos(13, 0.05, 0.72, 0.07, ORO, 0.24, 0.0, 0.0, TAU, -0.1)
			_aro(13, 0.82, 0.075, PLATA, 0.0)
		"Cola de caballo":
			for x in [-0.42, -0.2, 0.0, 0.2, 0.42]:
				_linea([Vector2(x * 0.1, -0.7), Vector2(x * 0.75, -0.72 + absf(x) * 0.25), Vector2(x, -0.2), Vector2(x * 1.12, 0.35), Vector2(x * 1.18, 0.88 - absf(x) * 0.5)], 0.09, ORO, true)
			_punto(0, -0.72, 0.13, PLATA)
		"Araña":
			_rayos(8, 0.0, 0.92, 0.065, PLATA, 0.0, 0.0, 0.2, TAU + 0.2)
			_punto(0, 0, 0.15, ORO)
		"Corazón":
			_curva(func(u: float) -> Vector2:
				var a := u * TAU
				return Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) - 1.5) / 19.0, 20, 0.095, ROSA)
		"Estrella":
			_curva(func(u: float) -> Vector2:
				var i := floorf(u * 10)
				var a := Vector2.from_angle(i * TAU / 10 - PI / 2) * (0.92 if int(i) % 2 == 0 else 0.4)
				var b := Vector2.from_angle((i + 1) * TAU / 10 - PI / 2) * (0.4 if int(i) % 2 == 0 else 0.92)
				return a.lerp(b, u * 10 - i) + Vector2(0, 0.05), 20, 0.095, LIMON)
		"Carita feliz":
			_aro(18, 0.86, 0.08, LIMON)
			_punto(-0.3, -0.24, 0.13, LIMON)
			_punto(0.3, -0.24, 0.13, LIMON)
			draw_arc(_c, 0.48 * _s, 0.35, PI - 0.35, 16, LIMON, 0.13 * _s, true)
		"Mariposa":
			for m in [-1.0, 1.0]:
				_linea([Vector2(0.06 * m, 0.0), Vector2(0.3 * m, -0.62), Vector2(0.78 * m, -0.76), Vector2(0.86 * m, -0.3), Vector2(0.5 * m, 0.02), Vector2(0.06 * m, 0.04)], 0.12, VIOLETA)
				_linea([Vector2(0.06 * m, 0.08), Vector2(0.52 * m, 0.14), Vector2(0.64 * m, 0.52), Vector2(0.34 * m, 0.72), Vector2(0.06 * m, 0.2)], 0.12, ROSA)
			_linea([Vector2(0, -0.32), Vector2(0, 0.42)], 0.12, PLATA)
		"Anillo":
			_aro(16, 0.88, 0.085, ROJO, 0.0, 0.5)
			_aro(5, 0.2, 0.08, CIAN)
		"Espiral":
			_curva(func(u: float) -> Vector2:
				var q := sqrt(u + 0.01)
				return Vector2.from_angle(q * TAU * 2.0) * q * 0.9, 24, 0.08, CIAN)
		"Crepitante":
			_rayos(8, 0.1, 0.5, 0.07, ORO)
			for i in 8:
				var a := TAU * i / 8
				var q := Vector2.from_angle(a) * 0.74
				for d in [Vector2(0.15, 0), Vector2(0, 0.15)]:
					_linea([q - d, q + d], 0.07, PLATA)
		"Crucetas":
			for q in [Vector2(-0.48, -0.42), Vector2(0.5, -0.3), Vector2(0.0, 0.5)]:
				for d in [Vector2(0.24, 0.24), Vector2(0.24, -0.24)]:
					_linea([q - d, q + d], 0.1, VERDE)
				_linea([Vector2(0, 0), q * 0.7], 0.06, Color(VERDE, 0.5))
		"Abejas":
			for q in [[-0.5, -0.4, 0.0], [0.45, -0.5, 1.2], [-0.35, 0.45, 2.2], [0.5, 0.35, 4.0], [0.0, -0.05, 3.0]]:
				var pts := []
				for k in 9:
					var u := k / 8.0
					pts.append(Vector2(q[0] - 0.3 + u * 0.55, q[1] + sin(u * 7.0 + q[2]) * 0.13))
				_linea(pts, 0.08, LIMON, true)
				_punto(pts[8].x, pts[8].y, 0.1, LIMON)
		"Estrobo":
			for q in [[-0.45, -0.45, 0.3], [0.4, -0.6, 0.2], [0.55, 0.15, 0.32], [-0.1, 0.1, 0.22], [-0.6, 0.4, 0.2], [0.05, 0.68, 0.26]]:
				var v := Vector2(q[0], q[1])
				var k: float = q[2]
				draw_colored_polygon(PackedVector2Array([_p(v.x, v.y - k), _p(v.x + k * 0.22, v.y - k * 0.22), _p(v.x + k, v.y), _p(v.x + k * 0.22, v.y + k * 0.22), _p(v.x, v.y + k), _p(v.x - k * 0.22, v.y + k * 0.22), _p(v.x - k, v.y), _p(v.x - k * 0.22, v.y - k * 0.22)]), PLATA)
		"Medusa":
			draw_arc(_p(0, -0.1), 0.7 * _s, PI, TAU, 24, VIOLETA, 0.12 * _s, true)
			_curva(func(u: float) -> Vector2: return Vector2(-0.6 + u * 1.44, -0.08), 5, 0.09, VIOLETA)
			for x in [-0.36, 0.0, 0.36]:
				_linea([Vector2(x, 0.1), Vector2(x + 0.1, 0.35), Vector2(x - 0.08, 0.6), Vector2(x + 0.06, 0.88)], 0.08, CIAN)
		"Volcán":
			draw_colored_polygon(PackedVector2Array([_p(-0.3, 0.9), _p(-0.12, 0.46), _p(0.12, 0.46), _p(0.3, 0.9)]), GRIS)
			for x in [-0.62, -0.32, 0.0, 0.32, 0.62]:
				_linea([Vector2(0, 0.4), Vector2(x * 0.45, -0.35), Vector2(x * 0.8, -0.72 + absf(x) * 0.3), Vector2(x * 1.15, -0.35 + absf(x) * 0.6 if x != 0.0 else -0.9)], 0.085, ORO, true)
		"Vela romana":
			for q in [[-0.2, 0.75, -0.5, -0.05, ROJO], [0.0, 0.3, 0.04, -0.7, VERDE], [0.2, 0.92, 0.46, 0.28, CIAN]]:
				_linea([Vector2(q[0], q[1]), Vector2((q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5), Vector2(q[2], q[3])], 0.09, ORO, true)
				_punto(q[2], q[3], 0.17, q[4])
				if ficha.has("explota"):
					for i in 8:
						var v := Vector2.from_angle(i * TAU / 8)
						_linea([Vector2(q[2], q[3]) + v * 0.24, Vector2(q[2], q[3]) + v * 0.4], 0.08, q[4])
		"Cielo estrellado":
			for q in [[-0.6, -0.5, 0.1], [0.1, -0.7, 0.07], [0.62, -0.25, 0.12], [-0.2, 0.0, 0.08], [-0.65, 0.5, 0.07], [0.3, 0.45, 0.11], [0.72, 0.7, 0.06], [-0.1, 0.78, 0.06]]:
				_punto(q[0], q[1], q[2], PLATA)
		"Lago":
			draw_colored_polygon(PackedVector2Array([_p(-0.9, 0.12), _p(-0.35, -0.55), _p(0.05, -0.05), _p(0.35, -0.35), _p(0.9, 0.12)]), GRIS)
			for y in [0.34, 0.58, 0.82]:
				_linea([Vector2(-0.8 + y * 0.3, y), Vector2(0.8 - y * 0.3, y)], 0.1, CIAN)
		"Ciudad":
			for q in [[-0.85, 0.0, 0.42], [-0.35, -0.75, 0.4], [0.12, -0.3, 0.32], [0.5, -0.5, 0.36]]:
				draw_rect(Rect2(_p(q[0], q[1]), Vector2(q[2], 0.85 - q[1]) * _s), GRIS)
			for q in [[-0.24, -0.5], [-0.24, -0.1], [-0.72, 0.25], [0.6, -0.2], [0.22, 0.05], [-0.05, 0.3]]:
				_punto(q[0] + 0.05, q[1], 0.075, Color(0.75, 0.45, 0.1))
		"Mi imagen":
			var sb := StyleBoxFlat.new()
			sb.draw_center = false
			sb.border_color = GRIS
			sb.set_border_width_all(maxi(1, int(0.11 * _s)))
			sb.set_corner_radius_all(int(0.18 * _s))
			draw_style_box(sb, Rect2(_p(-0.86, -0.68), Vector2(1.72, 1.36) * _s))
			_punto(-0.42, -0.26, 0.14, ORO)
			draw_colored_polygon(PackedVector2Array([_p(-0.62, 0.46), _p(-0.15, -0.02), _p(0.08, 0.2), _p(0.32, -0.08), _p(0.64, 0.46)]), VERDE)
		"Cámara":
			var sb := StyleBoxFlat.new()
			sb.bg_color = GRIS
			sb.set_corner_radius_all(int(0.2 * _s))
			draw_style_box(sb, Rect2(_p(-0.36, -0.72), Vector2(0.72, 0.5) * _s))
			draw_style_box(sb, Rect2(_p(-0.88, -0.48), Vector2(1.76, 1.16) * _s))
			_punto(0, 0.1, 0.4, Color(0.09, 0.1, 0.17))
			_punto(0, 0.1, 0.24, CIAN)
		"estrella", "estrella_llena":
			var pts := PackedVector2Array()
			for i in 11:
				pts.append(_c + Vector2.from_angle(i * TAU / 10 - PI / 2) * _s * (0.86 if i % 2 == 0 else 0.38))
			if nombre == "estrella_llena":
				draw_colored_polygon(pts.slice(0, 10), ORO)
			draw_polyline(pts, ORO if nombre == "estrella_llena" else Color(GRIS, 0.75), 0.14 * _s, true)
		"Al azar de favoritos":
			for q in [[-0.42, -0.3, 0.44, ORO], [0.46, -0.42, 0.36, ROSA], [0.12, 0.44, 0.5, CIAN]]:
				var pts := PackedVector2Array()
				for i in 10:
					pts.append(_p(q[0], q[1]) + Vector2.from_angle(i * TAU / 10 - PI / 2) * _s * q[2] * (1.0 if i % 2 == 0 else 0.45))
				draw_colored_polygon(pts, q[3])
				pts.append(pts[0])
				draw_polyline(pts, q[3], 0.06 * _s, true)
		"menu":
			for y in [-0.42, 0.0, 0.42]:
				_linea([Vector2(-0.6, y), Vector2(0.6, y)], 0.14, Color.WHITE)
		"cerrar":
			_linea([Vector2(-0.45, -0.45), Vector2(0.45, 0.45)], 0.14, Color.WHITE)
			_linea([Vector2(-0.45, 0.45), Vector2(0.45, -0.45)], 0.14, Color.WHITE)
		"pausa":
			for x in [-0.24, 0.24]:
				_linea([Vector2(x, -0.45), Vector2(x, 0.45)], 0.22, Color.WHITE)
		"play":
			draw_colored_polygon(PackedVector2Array([_p(-0.34, -0.52), _p(0.55, 0.0), _p(-0.34, 0.52)]), Color.WHITE)
