extends Node2D
## Simulador de fuegos artificiales.
## Clic o toque: lanza. M: menú. Espacio: espectáculo. B: fondo. H: ocultar controles.

const Tipos := preload("res://tipos.gd")
const Menu := preload("res://menu.gd")
const Camara := preload("res://camara.gd")
const Remoto := preload("res://remoto.gd")
const Efectos := preload("res://efectos.gd")
const Idioma := preload("res://idioma.gd")
const DIST := 450.0
const FOCAL := 1.05
const HORIZONTE := 0.80
const SONIDO := 343.0        # m/s: el estallido se oye después de verse
const ESTELA_SEG := 14
const CALIDAD := [
	{nombre = "Baja", escala = 0.6, chispas = 0.55, sueltas = 0.45, humo = 5, hilos = 14},
	{nombre = "Media", escala = 0.85, chispas = 1.0, sueltas = 0.8, humo = 9, hilos = 30},
	{nombre = "Alta", escala = 1.0, chispas = 1.5, sueltas = 1.0, humo = 14, hilos = 48},
]

## Cómo se ve la imagen. «real» añade además humo de las estrellas e imperfecciones en los fuegos.
const ESTILOS := [
	{nombre = "Natural", tonos = 0.0, satura = 1.0, blanco = 0.0, halacion = 0.0, grano = 0.0, vineta = 0.35, real = false},
	{nombre = "Cine", tonos = 1.2, satura = 0.9, blanco = 0.5, halacion = 1.0, grano = 0.035, vineta = 0.95, real = false},
	{nombre = "Realista", tonos = 0.25, satura = 0.84, blanco = 0.85, halacion = 0.35, grano = 0.045, vineta = 0.4, real = true},
]
const ESTALLIDOS := 8

const FONDOS := ["Cielo estrellado", "Lago", "Ciudad", "Mi imagen", "Cámara"]
const AYUDA := "Toca el cielo para lanzar. En el menú eliges el tipo de fuego y el fondo."
const AJUSTES := "user://ajustes.cfg"
const COPIA := "user://fondo.img"   # copia de tu imagen, para recordarla

var calidad := 1
var tipo_fondo := 0
var hay_imagen := false
var listo := false
var dedos := {}
var con_tres := 0.0
var brillo := 0.7
var fijar_cielo := true
var calidad_auto := true
var lentitud := 0.0
var ver_fps := false
var estilo := 0
var ultimo_golpe := 0
var con_cohetes := true       # false: estallan de una vez, sin subir
var idioma := "auto"
var pan := Vector2.ZERO
var tipo := ""               # "" = al azar, "*" = al azar de favoritos
var favoritos: Array[String] = []
var favoritos_fuera: Array[String] = []  # marcados que ahora no existen (temporada, ocultos): se conservan
var remoto: Remoto
var aviso_visto := ""
var espectaculo := true
var lenta := false
var sonido := true

var tiempo := 0.0
var viento := 3.0
var cohetes: Array[Dictionary] = []
var estallidos: Array[Dictionary] = []
var humos: Array[Dictionary] = []
var pendientes: Array[Dictionary] = []   # sonidos que aún viajan
var guion: Array[Dictionary] = []        # lanzamientos programados
var acto := 0
var programados: Array[Dictionary] = []  # explosiones de las velas que explotan
var en_mano := {}                        # efecto que sigue al dedo
var agarrada := false
var pausa := 0.0                         # respiro extra antes del siguiente acto

var escena: SubViewport
var niveles: Array[SubViewport] = []
var capa_humo: Node2D
var capa_fuego: Node2D
var fondo: ShaderMaterial
var final_mat: ShaderMaterial
var final_rect: ColorRect
var ruido: ImageTexture
var mallas := {}
var sh := {}
var voces: Array[AudioStreamPlayer2D] = []
var audio := {}
var menu: Menu
var camara: Camara
var dialogo: FileDialog


func _ready() -> void:
	randomize()
	for s in ["chispas", "cohete", "cola", "humo", "hilos", "destello", "vela", "fondo", "reducir", "final"]:
		sh[s] = load("res://shaders/%s.gdshader" % s)
	var sonidos := ["salida", "crepitar", "siseo", "eco1", "eco2"]
	for i in ESTALLIDOS:
		sonidos.append("estallido%d" % (i + 1))
	for a in sonidos:
		audio[a] = load("res://audio/%s.res" % a)
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	fn.seed = 7
	ruido = ImageTexture.create_from_image(fn.get_seamless_image(256, 256))
	_crear_render()
	_crear_audio()
	camara = Camara.new()
	camara.material = fondo
	add_child(camara)
	_crear_dialogo()
	var c := ConfigFile.new()
	c.load(AJUSTES)
	idioma = str(c.get_value("general", "idioma", "auto"))
	estilo = clampi(int(c.get_value("general", "estilo", 0)), 0, ESTILOS.size() - 1)
	con_cohetes = bool(c.get_value("general", "cohetes", true))
	if not idioma in Idioma.OPCIONES:
		idioma = "auto"
	Idioma.iniciar(idioma)
	remoto = Remoto.new()
	add_child(remoto)
	remoto.cargar_copia()
	aviso_visto = str(c.get_value("remoto", "aviso", ""))
	calidad = clampi(int(c.get_value("render", "calidad", 1)), 0, 2)
	calidad_auto = bool(c.get_value("render", "auto", true))
	for n in c.get_value("fuegos", "favoritos", []):
		(favoritos if Tipos.TIPOS.has(n) else favoritos_fuera).append(str(n))
	tipo = str(c.get_value("fuegos", "tipo", ""))
	if not Tipos.TIPOS.has(tipo) and not (tipo == "*" and not favoritos.is_empty()):
		tipo = ""
	brillo = clampf(float(c.get_value("fondo", "brillo", 0.7)), 0.15, 1.0)
	camara.giro_extra = int(c.get_value("fondo", "giro", 0))
	var capa := CanvasLayer.new()
	add_child(capa)
	menu = Menu.new()
	capa.add_child(menu)
	menu.crear(self)
	menu.marcar_calidad(calidad)
	menu.marcar_idioma(idioma)
	menu.marcar_estilo(estilo)
	menu.marcar_espectaculo(espectaculo)
	menu.avisar(AYUDA, 5.0)       # solo al abrir la app
	camara.estado.connect(menu.avisar)
	poner_brillo(brillo)
	_cargar_fondo(c)
	_preparar_mallas()
	remoto.estado.connect(func(t: String) -> void: menu.marcar_remoto(t, remoto.version_nueva()))
	remoto.cambio.connect(_fuegos_nuevos)
	menu.marcar_remoto(remoto.resumen, remoto.version_nueva())
	remoto.actualizar()
	get_window().files_dropped.connect(func(f: PackedStringArray) -> void: usar_imagen(f[0]))
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


# --- Imagen ---------------------------------------------------------------

func _crear_render() -> void:
	# Los niveles de resplandor se anidan para que cada uno se dibuje antes del que lo usa.
	final_rect = ColorRect.new()
	final_mat = _mat("final")
	final_mat.set_shader_parameter("noise_tex", ruido)
	final_rect.material = final_mat
	final_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(final_rect)
	var padre: Node = self
	for i in range(5, 0, -1):
		var v := _viewport()
		padre.add_child(v)
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.material = _mat("reducir")
		v.add_child(r)
		niveles.push_front(v)
		padre = v
	escena = _viewport()
	padre.add_child(escena)
	for i in 5:
		var origen: SubViewport = escena if i == 0 else niveles[i - 1]
		(niveles[i].get_child(0) as ColorRect).material.set_shader_parameter("src", origen.get_texture())
		final_mat.set_shader_parameter("b%d" % (i + 1), niveles[i].get_texture())
	final_mat.set_shader_parameter("scene", escena.get_texture())

	var f := ColorRect.new()
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo = _mat("fondo")
	fondo.set_shader_parameter("noise_tex", ruido)
	f.material = fondo
	escena.add_child(f)
	capa_humo = Node2D.new()
	capa_fuego = Node2D.new()
	escena.add_child(capa_humo)
	escena.add_child(capa_fuego)


func _viewport() -> SubViewport:
	var v := SubViewport.new()
	v.disable_3d = true
	v.use_hdr_2d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return v


func _mat(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh[nombre]
	return m


## Tamaño de la interfaz: en el móvil 1 unidad = 1 dp, para que los botones midan lo mismo en cualquier pantalla.
func _escala_ui() -> float:
	var ppp := float(DisplayServer.screen_get_dpi())
	var corto := float(mini(get_window().size.x, get_window().size.y))
	if OS.has_feature("mobile"):
		return clampf(ppp / 160.0, 1.0, maxf(1.0, corto / 320.0))
	return clampf(ppp / 96.0, 1.0, maxf(1.0, corto / 600.0))


func _ajustar() -> void:
	var ventana := get_window()
	var k := _escala_ui()
	if not is_equal_approx(ventana.content_scale_factor, k):
		ventana.content_scale_factor = k
	var logico := get_viewport_rect().size
	final_rect.size = logico
	menu.size = logico
	if OS.has_feature("mobile"):
		var seguro := DisplayServer.get_display_safe_area()
		var total := Vector2(ventana.size)
		menu.margen = Vector4(maxf(0, seguro.position.x), maxf(0, seguro.position.y),
			maxf(0, total.x - seguro.end.x), maxf(0, total.y - seguro.end.y)) / k
	menu.colocar()
	var real := Vector2(get_window().size) * float(CALIDAD[calidad].escala)
	real *= minf(1.0, 1440.0 / maxf(1.0, real.y))
	escena.size = Vector2i(real).max(Vector2i(64, 64))
	for i in 5:
		niveles[i].size = (escena.size / int(pow(2, i + 1))).max(Vector2i(4, 4))
	final_mat.set_shader_parameter("aspect", logico.x / logico.y)


## Malla compartida: por cada chispa un punto luminoso y, si procede, una cinta para la estela.
## Con «sueltas» añade además las chispas desprendidas de cada estrella.
func _malla(n: int, estela: bool, sueltas := 0) -> ArrayMesh:
	var clave := "%d_%s_%d" % [n, estela, sueltas]
	if mallas.has(clave):
		return mallas[clave]
	var cinta := (ESTELA_SEG + 1) * 2 if estela else 0
	var por_v := cinta + 4 * (1 + sueltas)
	var por_i := (ESTELA_SEG * 6 if estela else 0) + 6 * (1 + sueltas)
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	v.resize(n * por_v)
	uv.resize(n * por_v)
	ix.resize(n * por_i)
	var a := 0
	var b := 0
	for i in n:
		if estela:
			for s in ESTELA_SEG + 1:
				var u := float(s) / ESTELA_SEG
				v[a] = Vector2(i, u)
				v[a + 1] = Vector2(i, u)
				uv[a] = Vector2(u, -1)
				uv[a + 1] = Vector2(u, 1)
				if s < ESTELA_SEG:
					ix[b] = a
					ix[b + 1] = a + 1
					ix[b + 2] = a + 2
					ix[b + 3] = a + 1
					ix[b + 4] = a + 3
					ix[b + 5] = a + 2
					b += 6
				a += 2
		for k in 1 + sueltas:
			var y := -1.0 - k      # -1 es la estrella; -2, -3... sus chispas
			v[a] = Vector2(i, y)
			v[a + 1] = Vector2(i, y)
			v[a + 2] = Vector2(i, y)
			v[a + 3] = Vector2(i, y)
			uv[a] = Vector2(-1, -1)
			uv[a + 1] = Vector2(1, -1)
			uv[a + 2] = Vector2(1, 1)
			uv[a + 3] = Vector2(-1, 1)
			ix[b] = a
			ix[b + 1] = a + 1
			ix[b + 2] = a + 2
			ix[b + 3] = a
			ix[b + 4] = a + 2
			ix[b + 5] = a + 3
			a += 4
			b += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mallas[clave] = m
	return m


## Solo estelas, con más tramos: para los efectos en línea que las dibujan con detalle.
func _malla_cintas(n: int) -> ArrayMesh:
	var clave := "cintas_%d" % n
	if mallas.has(clave):
		return mallas[clave]
	const TRAMOS := 22
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in n:
		for s in TRAMOS + 1:
			var a := v.size()
			var u := float(s) / TRAMOS
			v.append(Vector2(i, u))
			v.append(Vector2(i, u))
			uv.append(Vector2(u, -1))
			uv.append(Vector2(u, 1))
			if s < TRAMOS:
				ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mallas[clave] = m
	return m


func _estrellas(d: Dictionary, densidad := 1.0) -> int:
	if d.has("puntos"):
		return d.puntos.size()     # un dibujo usa justo sus puntos
	var n := maxi(8, int(d.n * densidad * float(CALIDAD[calidad].chispas)))
	return n - n % 4               # las crucetas van de cuatro en cuatro


## Chispas desprendidas por estrella: muchas en los dorados, pocas en los demás, ninguna sin estela.
func _sueltas(d: Dictionary) -> int:
	if d.has("puntos"):
		return 0
	if d.get("trail", 0.0) < 0.4 and d.get("glitter", 0.0) < 0.3:
		return 0
	var total: float = lerpf(900.0, 2600.0, d.get("glitter", 0.0))     # el resto del polvo lo dibuja la estela
	return clampi(roundi(total / d.n * float(CALIDAD[calidad].sueltas)), 2, 44)


## Deja hechas las mallas al abrir o al cambiar de calidad, para que no haya tirones al lanzar.
func _preparar_mallas() -> void:
	mallas.clear()
	_malla(200, false)             # cohete y su cola
	_malla_cintas(4)
	for q in Tipos.TIPOS:
		var d: Dictionary = Tipos.TIPOS[q]
		if d.has("efecto"):
			_malla(_chispas_efecto(d), false)
			if d.has("cintas"):
				_malla_cintas(_cintas_efecto(d))
		elif d.has("n"):
			_malla(_estrellas(d), true, _sueltas(d))


func _dibujo(malla: Mesh, mat: ShaderMaterial, capa: Node, origen: Vector3) -> MeshInstance2D:
	var mi := MeshInstance2D.new()
	mi.mesh = malla
	mi.material = mat
	mat.set_shader_parameter("origin", origen)
	mat.set_shader_parameter("seed", float(randi() % 9000))
	mat.set_shader_parameter("vp", Vector2(escena.size))
	mat.set_shader_parameter("t", 0.0)
	capa.add_child(mi)
	# La posición real se calcula en la GPU, así que se evita el descarte por recuadro.
	RenderingServer.canvas_item_set_custom_rect(mi.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
	return mi


# --- Fondos ---------------------------------------------------------------

func con_agua() -> bool:
	return tipo_fondo == 1 or tipo_fondo == 2


func poner_fondo(i: int) -> void:
	if tipo_fondo == 4 and i != 4:
		camara.apagar()
		pan = Vector2.ZERO
	tipo_fondo = i
	fondo.set_shader_parameter("modo", i)
	final_mat.set_shader_parameter("agua", con_agua())
	final_mat.set_shader_parameter("halo", 0.25 if i == 0 else (0.6 if i == 4 else 1.0))
	_aplicar_estilo()
	menu.marcar_fondo(i)
	if i == 4:
		camara.encender()
	guardar()


func poner_brillo(v: float) -> void:
	brillo = v
	fondo.set_shader_parameter("brillo", v)
	guardar()


func girar_camara() -> void:
	camara.giro_extra = (camara.giro_extra + 90) % 360
	guardar()


func elegir_fondo(i: int) -> void:
	if i == 3 and not hay_imagen:
		abrir_dialogo()          # no cambia hasta que se elige un archivo
	else:
		poner_fondo(i)


func _crear_dialogo() -> void:
	dialogo = FileDialog.new()
	dialogo.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialogo.access = FileDialog.ACCESS_FILESYSTEM
	dialogo.use_native_dialog = true
	dialogo.file_selected.connect(usar_imagen)
	add_child(dialogo)


func abrir_dialogo() -> void:
	dialogo.title = tr("Elige una imagen de fondo")
	dialogo.filters = ["*.png,*.jpg,*.jpeg,*.webp;%s;image/png,image/jpeg,image/webp" % tr("Imágenes")]
	dialogo.popup_centered_ratio(0.7)


func usar_imagen(ruta: String) -> bool:
	if not _leer_imagen(FileAccess.get_file_as_bytes(ruta)):
		menu.avisar("No se pudo abrir esa imagen. Usa un archivo PNG, JPG o WebP.")
		return false
	menu.avisar("")
	poner_fondo(3)
	return true


## Reconoce el formato por el contenido: en Android la ruta no trae extensión.
func _leer_imagen(datos: PackedByteArray, copiar := true) -> bool:
	if datos.size() < 16:
		return false
	var im := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if datos[0] == 0x89 and datos[1] == 0x50:
		err = im.load_png_from_buffer(datos)
	elif datos[0] == 0xFF and datos[1] == 0xD8:
		err = im.load_jpg_from_buffer(datos)
	elif datos.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = im.load_webp_from_buffer(datos)
	if err != OK or im.is_empty():
		return false
	var escala := 2560.0 / maxi(im.get_width(), im.get_height())
	if escala < 1.0:
		im.resize(maxi(1, int(im.get_width() * escala)), maxi(1, int(im.get_height() * escala)), Image.INTERPOLATE_BILINEAR)
	im.generate_mipmaps()
	fondo.set_shader_parameter("foto", ImageTexture.create_from_image(im))
	hay_imagen = true
	if copiar:
		var f := FileAccess.open(COPIA, FileAccess.WRITE)
		if f != null:
			f.store_buffer(datos)
	return true


func guardar() -> void:
	if not listo:
		return
	var c := ConfigFile.new()
	c.set_value("fuegos", "favoritos", favoritos + favoritos_fuera)
	c.set_value("remoto", "aviso", aviso_visto)
	c.set_value("fuegos", "tipo", tipo)
	c.set_value("fondo", "tipo", tipo_fondo)
	c.set_value("fondo", "brillo", brillo)
	c.set_value("fondo", "giro", camara.giro_extra)
	c.set_value("general", "idioma", idioma)
	c.set_value("general", "cohetes", con_cohetes)
	c.set_value("general", "estilo", estilo)
	c.set_value("render", "calidad", calidad)
	c.set_value("render", "auto", calidad_auto)
	c.save(AJUSTES)


func _cargar_fondo(c: ConfigFile) -> void:
	var i := clampi(int(c.get_value("fondo", "tipo", 0)), 0, FONDOS.size() - 1)
	if FileAccess.file_exists(COPIA):
		_leer_imagen(FileAccess.get_file_as_bytes(COPIA), false)
	else:
		var vieja := str(c.get_value("fondo", "imagen", ""))   # ajustes de la versión anterior
		if vieja != "" and FileAccess.file_exists(vieja):
			_leer_imagen(FileAccess.get_file_as_bytes(vieja))
	if (i == 3 and not hay_imagen) or (i == 4 and not Camara.disponible()):
		i = 0
	poner_fondo(i)
	listo = true


# --- En línea --------------------------------------------------------------

func buscar_en_linea() -> void:
	remoto.actualizar()


func abrir_version() -> void:
	OS.shell_open(remoto.version_nueva())


func _fuegos_nuevos(recientes: Array) -> void:
	var todos := favoritos + favoritos_fuera
	favoritos.clear()
	favoritos_fuera.clear()
	for n in todos:
		(favoritos if Tipos.TIPOS.has(n) else favoritos_fuera).append(n)
	if not Tipos.TIPOS.has(tipo) and not (tipo == "*" and not favoritos.is_empty()):
		tipo = ""
	reiniciar_espectaculo()
	_preparar_mallas()
	menu.rehacer_lista(recientes)
	var t := str(remoto.config.get("aviso", "")).left(200)
	Idioma.anotar(t, str(remoto.config.get("aviso en", "")).left(200))
	if t != "" and t != aviso_visto:
		aviso_visto = t
		menu.avisar(t, 10.0)
	guardar()


# --- Simulación -----------------------------------------------------------

func pantalla_a_mundo(p: Vector2) -> Vector3:
	var s := get_viewport_rect().size
	var k := DIST / (FOCAL * s.y)
	p -= pan * s.y
	return Vector3((p.x - s.x * 0.5) * k, maxf(70.0 if con_agua() else -4000.0, (s.y * HORIZONTE - p.y) * k), 0.0)


func ancho_mundo() -> float:
	var s := get_viewport_rect().size
	return s.x / s.y * DIST / FOCAL


## Altura desde la que salen los cohetes. Sin suelo a la vista, es justo debajo de la pantalla.
func suelo() -> float:
	return 2.0 if con_agua() else -95.0 + pan.y * DIST / FOCAL


func lanzar(destino: Vector3, que := "", color := Vector3.ZERO, escala := 1.0) -> void:
	if cohetes.size() + estallidos.size() > 40:
		return
	if que == "*" and not favoritos.is_empty():
		que = favoritos.pick_random()
	elif not Tipos.TIPOS.has(que):
		que = Tipos.TIPOS.keys().filter(func(k: String) -> bool: return Tipos.TIPOS[k].get("azar", true)).pick_random()
	# En vertical el cielo es más estrecho: los fuegos se reducen para que quepan.
	escala *= clampf(ancho_mundo() / 420.0, 0.6, 1.0)
	var ficha: Dictionary = Tipos.TIPOS[que]
	if ficha.has("efecto") and ficha.directo:
		_lanzar_efecto(ficha, destino)
		return
	if ficha.get("directo", false):
		var p := destino
		if ficha.get("suelo", false):
			p.y = suelo()
			escala = clampf((destino.y - p.y) / 190.0, 0.35, 1.25)
			if ficha.has("bolas"):
				_vela_romana(ficha, p, maxf(60.0, destino.y - p.y))
				return
		estallar(p, que, color, escala)
		return
	if not con_cohetes:
		estallar(destino, que, color, escala)
		return
	var desde := Vector3(lerpf(-pan.x * DIST / FOCAL, destino.x, 0.82) + randf_range(-8, 8), suelo(), destino.z)
	var sube := sqrt(2.0 * maxf(20.0, destino.y - desde.y) / 9.8) * 0.36 + 0.35
	var m := _mat("cohete")
	m.set_shader_parameter("target", destino)
	m.set_shader_parameter("rise", sube)
	m.set_shader_parameter("n", 200.0)
	m.set_shader_parameter("power", randf_range(0.5, 1.1))
	if ESTILOS[estilo].real:       # la mayoría sube casi recta; alguno se tuerce de verdad
		m.set_shader_parameter("desvio", Vector2(randfn(0.0, 6.0) + (randf_range(-20, 20) if randf() < 0.15 else 0.0), randf_range(3.0, 9.0)))
	var nodo := _dibujo(_malla(200, false), m, capa_fuego, desde)
	var cola := m.duplicate() as ShaderMaterial
	cola.shader = sh.cola
	cola.set_shader_parameter("ruido", ruido)
	var nodo_cola := _dibujo(_malla_cintas(4), cola, capa_fuego, desde)
	cola.set_shader_parameter("seed", m.get_shader_parameter("seed"))
	cohetes.append({nodo = nodo, mat = m, nodo_cola = nodo_cola, cola = cola, t = 0.0, sube = sube, destino = destino, tipo = que, color = color, escala = escala, hecho = false})
	_sonar_luego("salida", desde, -13.0, randf_range(0.85, 1.15))


## Los dorados son dorados dos de cada tres veces; si no, de un color, de dos o multicolores.
## Devuelve los tonos elegidos, o una lista vacía si se queda dorado.
func _tonos(d: Dictionary) -> Array:
	if d.has("muestra") or not (d.get("tintes", false) or (d.has("efecto") and d.cat == "Dorados")):
		return []
	var azar := randf()
	if azar < 0.66:
		return []
	var t := Tipos.TINTES.duplicate()
	t.shuffle()
	if azar < 0.82 and t[0] == Tipos.TINTES[-1]:
		t.reverse()                # el amarillo solo apenas se distingue del oro
	return t.slice(0, 1 if azar < 0.82 else (2 if azar < 0.88 else 5))


func _entintar(m: ShaderMaterial, tonos: Array) -> void:
	if not tonos.is_empty():
		m.set_shader_parameter("app_tonos", float(tonos.size()))
		var t := PackedVector3Array(tonos)
		t.resize(5)
		m.set_shader_parameter("app_tono", t)


func estallar(pos: Vector3, que: String, color: Vector3, escala: float, densidad := 1.0) -> void:
	if not Tipos.TIPOS.has(que):
		return                     # se retiró mientras subía el cohete
	var d: Dictionary = Tipos.TIPOS[que]
	if d.has("efecto"):
		_lanzar_efecto(d, pos, escala)
		return
	var tonos: Array = _tonos(d) if color == Vector3.ZERO else []
	if color == Vector3.ZERO:
		color = d.get("color", Tipos.COLORES.pick_random())
	var otro: Vector3 = Tipos.COLORES.pick_random() if d.get("dos_colores", false) and (randf() < 0.6 or d.has("contraste")) else color
	if d.has("contraste") and otro == color:
		otro = Tipos.COLORES[(Tipos.COLORES.find(color) + 2) % Tipos.COLORES.size()]
	if d.has("color2"):
		otro = d.color2
	var n := _estrellas(d, densidad)
	var emite: float = d.get("emite", 0.0)
	var directo: bool = d.get("directo", false)
	var radio: float = d.r * escala * randf_range(0.92, 1.08)
	var m := _mat("chispas")
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("n", float(n))
	# Del suelo: velocidad para llegar a la altura pedida. En el aire: radio por resistencia.
	m.set_shader_parameter("speed", 1.32 * sqrt(2.0 * float(d.grav) * 190.0 * escala) if d.get("suelo", false) else radio * float(d.drag))
	for k in Tipos.NUMERICOS:
		if d.has(k):
			m.set_shader_parameter(k, d[k])
	m.set_shader_parameter("col_a", color)
	m.set_shader_parameter("col_b", otro)
	_entintar(m, tonos)
	if not tonos.is_empty():       # la luz y el humo también cambian
		color = tonos[0]
		otro = tonos[-1]
	m.set_shader_parameter("col_core", Tipos.COLORES.pick_random())
	m.set_shader_parameter("wind", viento)
	m.set_shader_parameter("turbio", 0.1 if float(d.get("spread", 0.06)) < 0.02 else 1.0)
	var giro := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	var forma: String = d.get("base", que)
	if forma == "Anillo":
		giro = Basis.from_euler(Vector3(randf_range(0.5, 1.15), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)))
	elif forma == "Espiral":
		giro = Basis.from_euler(Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf() * TAU))
	m.set_shader_parameter("rot", giro)
	var real: bool = ESTILOS[estilo].real
	if real:
		var figura: bool = forma in ["Corazón", "Estrella", "Carita feliz", "Mariposa", "Medusa"] or d.has("puntos")
		m.set_shader_parameter("sesgo", Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).limit_length(2.0) * (0.03 if figura else 0.065))
		m.set_shader_parameter("fallo", 0.04 if figura else 0.09)
		if figura:                 # la bomba gira al subir: la figura casi nunca queda derecha ni de frente
			m.set_shader_parameter("incl", Basis.from_euler(Vector3(randfn(0, 0.22), randfn(0, 0.32), randfn(0, 0.2)).limit_length(0.85)))
			m.set_shader_parameter("turbio", 0.4)
	if d.has("puntos"):
		if not d.has("textura"):
			var im := Image.create(d.puntos.size(), 2, false, Image.FORMAT_RGBAF)
			for i in d.puntos.size():
				var q: Array = d.puntos[i]
				im.set_pixel(i, 0, Color(q[0].x, q[0].y, 0.0))
				im.set_pixel(i, 1, Color(q[1].x, q[1].y, q[1].z))
			d.textura = ImageTexture.create_from_image(im)
		m.set_shader_parameter("puntos", d.textura)
	var e := {mats = [m], nodos = [_dibujo(_malla(n, true, _sueltas(d)), m, capa_fuego, pos)], t = 0.0,
		fin = emite + float(d.life) * 1.15 + float(d.trail) * 1.3 + 0.2, vida = emite + float(d.life), pos = pos, color = color, escala = escala, otro = otro}
	if d.get("crepita", false):
		var c := m.duplicate() as ShaderMaterial
		c.set_shader_parameter("kind", 4)
		var nc := _dibujo(_malla(n * 7, false), c, capa_fuego, pos)
		c.set_shader_parameter("seed", m.get_shader_parameter("seed"))
		e.mats.append(c)
		e.nodos.append(nc)
		e.fin = maxf(e.fin, float(d.life) * 1.15 + 1.4)
		_sonar_luego("crepitar", pos, -9.0, randf_range(0.92, 1.1), float(d.life) * 0.85)
	if real and not directo:
		_hilos(m, n, d, pos)
	if directo:
		_sonar_luego("siseo", pos, -14.0, randf_range(0.9, 1.1))
	var f := _mat("destello")
	f.set_shader_parameter("color", color.lerp(Vector3(1.0, 0.9, 0.78), 0.65))
	f.set_shader_parameter("size", 130.0 * escala)
	e.destello = f
	e.fuerza = 0.0 if directo else 1.0
	e.mats.append(f)
	e.nodos.append(_dibujo(_malla(1, false), f, capa_fuego, pos))
	estallidos.append(e)
	_nube(pos, radio, 0.3 if d.has("puntos") else 0.8)
	if directo:
		return
	_estallido(d, pos, escala)


## Nube de humo. En estilo realista dura más y se acumula, pero con menos piezas: cuesta lo mismo.
func _nube(pos: Vector3, radio: float, densidad: float) -> void:
	if humos.size() >= 26:
		return
	var real: bool = ESTILOS[estilo].real
	var h := _mat("humo")
	var vida := 13.0 if real else 9.0
	h.set_shader_parameter("noise_tex", ruido)
	h.set_shader_parameter("radius", radio * 0.8)
	h.set_shader_parameter("wind", viento)
	h.set_shader_parameter("life", vida)
	h.set_shader_parameter("density", densidad * (0.8 if real else 1.0))
	h.set_shader_parameter("reparto", 1.0 if real else 0.0)
	var piezas: int = CALIDAD[calidad].humo
	if real:
		piezas = maxi(4, piezas * 2 / 3)
	humos.append({nodo = _dibujo(_malla(piezas, false), h, capa_humo, pos), mat = h, t = 0.0, pos = pos, vida = vida, brillo = 0.24 if real else 0.16})


## Hilos de humo: siguen la misma trayectoria que algunas de las estrellas.
func _hilos(chispas: ShaderMaterial, n: int, d: Dictionary, pos: Vector3) -> void:
	if humos.size() >= 26:
		return
	var cuantos := mini(n, int(CALIDAD[calidad].hilos))
	var vida := minf(7.0, float(d.life) + 2.6)
	var h := chispas.duplicate() as ShaderMaterial
	h.shader = sh.hilos
	h.set_shader_parameter("noise_tex", ruido)
	h.set_shader_parameter("hilos", float(cuantos))
	h.set_shader_parameter("dura", vida)
	h.set_shader_parameter("density", 0.19)
	var nodo := _dibujo(_malla(cuantos, true), h, capa_humo, pos)
	h.set_shader_parameter("seed", chispas.get_shader_parameter("seed"))
	humos.append({nodo = nodo, mat = h, t = 0.0, pos = pos, vida = vida, brillo = 0.3})


## Vela romana: velocidad justa para que cada bola se apague al llegar a la altura pedida.
func _vela_romana(d: Dictionary, pos: Vector3, altura: float) -> void:
	var k: float = d.drag
	var g: float = d.grav
	var a := 0.0
	var b := 1500.0
	for i in 30:
		var v := (a + b) * 0.5
		if v / k - g / (k * k) * log(1.0 + v * k / g) < altura:
			a = v
		else:
			b = v
	var vida := log(1.0 + b * k / g) / k
	var m := _mat("vela")
	m.set_shader_parameter("ruido", ruido)
	var ajustes := {bolas = float(d.bolas), ritmo = d.ritmo, speed = b, drag = k, grav = g, life = vida, wind = viento,
		cola = d.get("cola", 1.0), explota = d.has("explota"), color_fijo = d.color if d.has("base") and not d.get("dos_colores", true) else Vector3.ZERO}
	for p in ajustes:
		m.set_shader_parameter(p, ajustes[p])
	var n := int(d.bolas) * (2 + int(420 * float(CALIDAD[calidad].chispas)))
	var nodo := _dibujo(_malla(n, false), m, capa_fuego, pos)
	var semilla: float = m.get_shader_parameter("seed")
	var total: float = d.bolas * float(d.ritmo) + vida
	var f := _mat("destello")      # sin destello: solo aporta luz suave a la escena
	estallidos.append({mats = [m], nodos = [nodo], t = 0.0, fin = total + 1.4, vida = total, pos = pos + Vector3(0, altura * 0.6, 0),
		color = Tipos.ORO, otro = Tipos.ORO, escala = 0.6, destello = f, fuerza = 0.0})
	if d.has("explota"):
		for i in int(d.bolas):
			# Mismas cuentas que vel0() y lugar() en vela.gdshader, para que explote justo donde está la bola.
			var h := _azar3(i, int(semilla))
			var ang := (h.x - 0.5) * 0.24
			var v := Vector3(sin(ang), cos(ang), (h.y - 0.5) * 0.1) * b * (0.93 + 0.1 * h.z)
			var s := vida * (0.9 + 0.12 * h.y) * 0.93
			var fr := (1.0 - exp(-k * s)) / k
			var tinte: Vector3 = [Tipos.ROJO, Tipos.VERDE, Tipos.ORO, Tipos.AZUL, Tipos.PLATA, Tipos.ROSA][int(fmod(i * 5.0 + semilla, 6.0))]
			if ajustes.color_fijo != Vector3.ZERO:
				tinte = ajustes.color_fijo
			programados.append({en = i * float(d.ritmo) + 0.16 * sin(i * 12.9898 + semilla) + s, tipo = d.explota, color = tinte,
				pos = pos + v * fr + Vector3(viento, -g / k, 0.0) * (s - fr), escala = float(d.get("r", 38.0)) / 90.0})
	for i in int(d.bolas):         # misma cuenta que nace() en vela.gdshader
		_sonar_luego("salida", pos, -7.0, randf_range(1.15, 1.4), i * float(d.ritmo) + 0.16 * sin(i * 12.9898 + semilla))


func _chispas_efecto(d: Dictionary) -> int:
	return maxi(1, int(d.n * minf(1.0, float(CALIDAD[calidad].chispas) * 0.8)))


func _cintas_efecto(d: Dictionary) -> int:
	return maxi(1, int(d.cintas * [0.5, 0.8, 1.0][calidad]))


## Efecto con código propio, llegado de Firestore.
func _lanzar_efecto(d: Dictionary, pos: Vector3, escala := 1.0) -> Dictionary:
	var m := ShaderMaterial.new()
	m.shader = d.efecto
	var n := _chispas_efecto(d)
	var ajustes := {n = float(n), dura = d.dura, viento = viento, suelo = suelo(), color = d.color, resto = 0.0}
	for p in ajustes:
		m.set_shader_parameter(p, ajustes[p])
	var rastro := PackedVector3Array()
	rastro.resize(Efectos.RASTRO)
	rastro.fill(pos)
	m.set_shader_parameter("rastro", rastro)
	m.set_shader_parameter("ruido", ruido)
	var tonos := _tonos(d)
	_entintar(m, tonos)
	var luz: Vector3 = d.color if tonos.is_empty() else tonos[0]
	var nodo := _dibujo(_malla(n, false), m, capa_fuego, pos)
	var mats := [m]
	var nodos := [nodo]
	if d.has("cintas"):
		var c := m.duplicate() as ShaderMaterial
		c.shader = d.efecto_cintas
		c.set_shader_parameter("n", float(_cintas_efecto(d)))
		nodos.append(_dibujo(_malla_cintas(_cintas_efecto(d)), c, capa_fuego, pos))
		c.set_shader_parameter("seed", m.get_shader_parameter("seed"))
		mats.append(c)
	var e := {mats = mats, nodos = nodos, t = 0.0, fin = d.dura + 1.5, vida = d.dura, pos = pos, color = luz, otro = luz, escala = 0.6,
		destello = _mat("destello"), fuerza = 0.0, rastro = rastro, resto = 0.0, meta = pos, sigue = d.sigue, quieta = 0.0}
	estallidos.append(e)
	if not d.directo and ESTILOS[estilo].real:
		_nube(pos, 90.0 * escala, 0.7)
	if not d.directo:              # los que suben con cohete suenan como los demás: tras el viaje del sonido
		if d.has("sonido"):
			_estallido(d, pos, escala)
		_otros_sonidos(d, pos, escala, Vector3(pos.x, pos.y, pos.z + DIST).length() / SONIDO)
		return e
	_otros_sonidos(d, pos, escala, 0.0)
	if d.has("sonido"):
		var largo: float = audio[d.sonido].get_length()
		var cada := largo - 0.9
		for i in (int(d.dura / cada) + 1 if d.sonido == "siseo" else 1):
			if d.dura - i * cada > 1.0 or i == 0:
				pendientes.append({que = d.sonido, pos = pos, db = -10.0 + linear_to_db(maxf(0.001, d.volumen)), tono = randf_range(0.97, 1.03), en = i * cada})
	return e


## Mueve lo que se lleva en la mano y recuerda por dónde pasó.
func _mover_mano(e: Dictionary, dt: float) -> void:
	e.quieta = 0.0 if agarrada and is_same(e, en_mano) else e.quieta + dt
	if e.sigue and espectaculo and e.quieta > 1.5:
		# Sin nadie que la lleve, en el espectáculo dibuja sola un ocho.
		var s: float = e.t * 2.4
		e.meta = _a_mundo(get_viewport_rect().size * 0.5) + Vector3(sin(s) * minf(120.0, ancho_mundo() * 0.3), sin(s * 2.0) * 45.0 - 30.0, 0.0)
	e.pos = e.pos.lerp(e.meta, 1.0 - exp(-dt * (30.0 if agarrada else 6.0)))
	e.resto += dt
	var r: PackedVector3Array = e.rastro
	while e.resto >= Efectos.PASO:
		e.resto -= Efectos.PASO
		for i in range(r.size() - 1, 1, -1):
			r[i] = r[i - 1]
		r[1] = r[0]
	r[0] = e.pos
	e.rastro = r
	e.mats[0].set_shader_parameter("rastro", r)
	e.mats[0].set_shader_parameter("resto", e.resto)


func _a_mundo(p: Vector2) -> Vector3:
	var s := get_viewport_rect().size
	var k := DIST / (FOCAL * s.y)
	p -= pan * s.y
	return Vector3((p.x - s.x * 0.5) * k, (s.y * HORIZONTE - p.y) * k, 0.0)


## El mismo azar que hash3() en comun.gdshaderinc.
func _azar3(a: int, b: int) -> Vector3:
	const M := 0xFFFFFFFF
	var x := ((a + 4096) * 1664525 + 1013904223) & M
	var y := ((b + 977) * 1664525 + 1013904223) & M
	var z := (1597334677 * 1664525 + 1013904223) & M
	for vuelta in 2:
		x = (x + y * z) & M
		y = (y + z * x) & M
		z = (z + x * y) & M
		if vuelta == 0:
			x ^= x >> 16
			y ^= y >> 16
			z ^= z >> 16
	return Vector3(x & 65535, y & 65535, z & 65535) / 65535.0


func _process(delta: float) -> void:
	if OS.has_feature("mobile") and menu.abierto:
		menu.colocar()             # sigue al teclado
	var dt := minf(delta, 0.05) * (0.3 if lenta else 1.0)
	tiempo += dt
	viento = 3.0 + 1.6 * sin(tiempo * 0.07)
	var vp := Vector2(escena.size)

	if espectaculo:
		_dirigir(dt)
	for i in range(guion.size() - 1, -1, -1):
		guion[i].en -= dt
		if guion[i].en <= 0.0:
			var g: Dictionary = guion.pop_at(i)
			lanzar(g.destino, g.tipo, g.color, g.escala)

	for i in range(programados.size() - 1, -1, -1):
		programados[i].en -= dt
		if programados[i].en <= 0.0:
			var x: Dictionary = programados.pop_at(i)
			estallar(x.pos, x.tipo, x.color, x.escala, 0.4)

	for i in range(cohetes.size() - 1, -1, -1):
		var c := cohetes[i]
		c.t += dt
		for x in [c.mat, c.cola]:
			x.set_shader_parameter("t", c.t)
			x.set_shader_parameter("vp", vp)
		if not c.hecho and c.t >= c.sube:
			c.hecho = true
			estallar(c.destino, c.tipo, c.color, c.escala)
		if c.t > c.sube + 1.0:
			c.nodo.queue_free()
			c.nodo_cola.queue_free()
			cohetes.remove_at(i)

	var luz := Vector3.ZERO
	var luz_x := 0.0
	var peso := 0.0001
	for i in range(estallidos.size() - 1, -1, -1):
		var e := estallidos[i]
		e.t += dt
		if e.t > e.fin:
			for x in e.nodos:
				x.queue_free()
			estallidos.remove_at(i)
			continue
		if e.has("rastro"):
			_mover_mano(e, dt)
		for m in e.mats:
			m.set_shader_parameter("t", e.t)
			m.set_shader_parameter("vp", vp)
		var golpe: float = exp(-e.t / 0.07) * e.fuerza
		e.destello.set_shader_parameter("amount", golpe * 0.8)
		var cuerpo: float = lerpf(0.3, 0.75, e.fuerza) * (1.0 - smoothstep(0.3, 1.0, e.t / e.vida))
		var tono: Vector3 = e.color.lerp(e.otro, smoothstep(0.4, 0.6, e.t / e.vida))
		e.luz = (Vector3(1.0, 0.85, 0.7) * golpe * 1.5 + tono * cuerpo) * e.escala
		luz += e.luz
		# El humo es gris y casi no se ve: solo destaca, con un reflejo de color, justo cuando algo estalla.
		var color_humo := Vector3(0.56, 0.58, 0.63).lerp(tono, 0.10 + 0.62 * exp(-e.t / 0.7) * e.fuerza)
		e.luz_humo = (Vector3(1.0, 0.92, 0.84) * golpe * 1.5 + color_humo * cuerpo * (0.10 + 1.0 * exp(-e.t / 0.75) * e.fuerza)) * e.escala
		var w: float = e.luz.length()
		luz_x += e.pos.x * w
		peso += w
	fondo.set_shader_parameter("t", tiempo)
	fondo.set_shader_parameter("vp", vp)
	fondo.set_shader_parameter("light", luz)
	fondo.set_shader_parameter("light_x", 0.5 + luz_x / peso / ancho_mundo())
	final_mat.set_shader_parameter("t", tiempo)

	for i in range(humos.size() - 1, -1, -1):
		var h := humos[i]
		h.t += dt
		if h.t > h.vida:
			h.nodo.queue_free()
			humos.remove_at(i)
			continue
		h.mat.set_shader_parameter("light", _luz_humo(h.pos + Vector3(viento * 1.3 * h.t, 0, 0)) * h.brillo)
		h.mat.set_shader_parameter("t", h.t)
		h.mat.set_shader_parameter("vp", vp)

	for e in estallidos:           # el humo propio de los fuegos en línea refleja a los demás
		if e.has("rastro"):
			e.mats[0].set_shader_parameter("app_luz", _luz_humo(e.pos, e))

	for i in range(pendientes.size() - 1, -1, -1):
		pendientes[i].en -= dt
		if pendientes[i].en <= 0.0:
			_sonar(pendientes.pop_at(i))
	_vigilar(delta)
	if menu.limpio and dedos.size() >= 3:
		con_tres += delta
		if con_tres >= 1.0:
			menu.poner_limpio(false)
	if tipo_fondo == 4 and fijar_cielo:
		pan += camara.desplazamiento(delta)
		if cohetes.is_empty() and estallidos.is_empty():
			pan = Vector2.ZERO     # sin fuegos a la vista no hace falta acumular giro
	RenderingServer.global_shader_parameter_set("pan", pan)
	if OS.is_debug_build() and Engine.get_process_frames() % 300 == 299:
		print("%d FPS, %d estallidos, calidad %s" % [Engine.get_frames_per_second(), estallidos.size(), CALIDAD[calidad].nombre])


## Luz que llega a una nube de humo desde lo que está estallando ahora.
func _luz_humo(pos: Vector3, menos := {}) -> Vector3:
	var l := Vector3.ZERO
	for e in estallidos:
		if not is_same(e, menos):
			l += e.luz_humo / (1.0 + (e.pos - pos).length_squared() / 8000.0)
	return l


## Espectáculo automático: solos, parejas, abanicos y una traca final.
func _dirigir(_dt: float) -> void:
	if not guion.is_empty():
		return
	if tipo != "":
		_dirigir_elegidos()
		return
	var w := ancho_mundo() * 0.36
	var prog := func(en: float, x: float, y: float, q := "", c := Vector3.ZERO, s := 1.0) -> void:
		guion.append({en = en, destino = Vector3(x * w, y, randf_range(-30, 30)) - Vector3(pan.x, -pan.y, 0) * DIST / FOCAL, tipo = q, color = c, escala = s})
	var a: Vector3 = Tipos.COLORES.pick_random()
	var b: Vector3 = Tipos.COLORES.pick_random()
	# Los espectáculos de Firestore se intercalan con los de fábrica.
	if not remoto.actos.is_empty() and acto % 3 == 2:
		for p in remoto.actos[(acto / 3) % remoto.actos.size()]:
			prog.call(1.5 + p[0], p[2], p[3], p[1], Vector3.ZERO, p[4])
		acto += 1
		return
	match acto % 11:
		0:
			prog.call(0.3, 0.0, 200.0, "Crisantemo", a, 1.1)
			prog.call(2.6, 0.0, 205.0, "Sauce")
		1:
			prog.call(2.2, -0.6, 200.0, "Peonía", a)
			prog.call(2.5, 0.6, 205.0, "Peonía", a)
			prog.call(4.0, 0.0, 205.0, "Anillo", b)
		2:
			for i in 5:
				prog.call(2.0 + i * 0.28, -0.9 + i * 0.45, 150.0 + 45.0 * sin(i / 4.0 * PI), "Palmera", Vector3.ZERO, 0.75)
		3:
			prog.call(2.6, -0.35, 205.0, "Corazón")
			prog.call(3.0, 0.4, 215.0, "Corazón", Tipos.ROJO)
		4:
			prog.call(2.0, -0.7, 190.0, "Crepitante")
			prog.call(2.5, 0.1, 205.0, "Crepitante")
			prog.call(3.0, 0.75, 195.0, "Crepitante")
		5:
			for i in 6:
				prog.call(2.2 + i * 0.4, randf_range(-1, 1), randf_range(150, 215), "", Vector3.ZERO, randf_range(0.6, 1.0))
		6:
			prog.call(0.5, -0.8, 170.0, "Volcán")
			prog.call(0.5, 0.8, 170.0, "Volcán")
			prog.call(2.6, 0.0, 205.0, "Kamuro")
		7:
			prog.call(2.0, -0.55, 200.0, "Estrella")
			prog.call(2.8, 0.5, 205.0, "Mariposa", b)
			prog.call(4.4, 0.0, 205.0, "Carita feliz")
		8:
			for i in 5:
				prog.call(0.4 + i * 0.12, -0.9 + i * 0.45, 165.0, "Vela romana")
			prog.call(4.0, 0.0, 205.0, "Saturno", a)
			prog.call(5.0, -0.5, 200.0, "Crucetas", b)
		9:
			prog.call(1.8, 0.45, 205.0, "Medusa", Tipos.VIOLETA)
			prog.call(2.6, -0.45, 200.0, "Abejas", Tipos.ORO)
			prog.call(4.6, 0.0, 200.0, "Espiral", b)
		10:
			for i in 14:
				prog.call(2.4 + i * 0.24, randf_range(-1, 1), randf_range(130, 215), ["Peonía", "Crisantemo", "Crepitante"].pick_random(), Vector3.ZERO, randf_range(0.6, 0.95))
			for i in 3:
				prog.call(6.3, -0.75 + i * 0.75, 205.0, "Sauce", Vector3.ZERO, 1.1)
			prog.call(12.0, 0.0, 210.0, "Peonía", a)
	acto += 1


## Con un tipo o «Al azar de favoritos» elegido, el espectáculo usa solo esos fuegos.
func _dirigir_elegidos() -> void:
	if tipo != "*" and not Tipos.TIPOS.has(tipo):
		menu.elegir("", false)      # lo elegido ya no existe
		return
	if Tipos.TIPOS.get(tipo, {}).get("sigue", false):
		if en_mano.is_empty() or en_mano.t > en_mano.vida:
			en_mano = _lanzar_efecto(Tipos.TIPOS[tipo], _a_mundo(get_viewport_rect().size * 0.5))
		return
	var w := ancho_mundo() * 0.36
	var usar: Array = favoritos.duplicate() if tipo == "*" else [tipo]
	usar.shuffle()                 # reparte: no repite un favorito hasta pasar por todos
	# [segundo, posición de -1 a 1, altura, tamaño]
	var figura: Array = [
		[[0.4, 0.0, 200.0, 1.1]],
		[[1.8, -0.55, 190.0, 0.95], [2.3, 0.55, 200.0, 0.95]],
		[[1.8, -0.8, 170.0, 0.8], [2.2, 0.0, 210.0, 0.9], [2.6, 0.8, 170.0, 0.8]],
		[[2.0, 0.0, 205.0, 1.15]],
		[[1.6, -0.9, 150.0, 0.7], [1.9, -0.45, 185.0, 0.7], [2.2, 0.0, 205.0, 0.75], [2.5, 0.45, 185.0, 0.7], [2.8, 0.9, 150.0, 0.7]],
		[[2.0, 0.7, 200.0, 0.95], [3.0, -0.7, 185.0, 0.95], [4.0, 0.1, 210.0, 1.0]],
	][acto % 7] if acto % 7 < 6 else []
	if figura.is_empty():          # traca
		for i in 10:
			figura.append([2.0 + i * 0.3, randf_range(-1, 1), randf_range(140, 215), randf_range(0.6, 0.95)])
	var espera := 0.0
	var del_suelo := 0
	for i in figura.size():
		var f: Array = figura[i]
		var que: String = usar[(i + acto) % usar.size()] if tipo == "*" else tipo
		var d: Dictionary = Tipos.TIPOS[que]
		if d.get("directo", false):
			# Los del suelo duran varios segundos: pocos a la vez y con respiro después.
			del_suelo += 1
			if del_suelo > 3:
				continue
			espera = 6.5
		guion.append({en = float(f[0]) + pausa, destino = Vector3(f[1] * w, f[2], randf_range(-30, 30)) - Vector3(pan.x, -pan.y, 0) * DIST / FOCAL,
			tipo = que, color = Vector3.ZERO, escala = f[3]})
	pausa = espera
	acto += 1


## Al cambiar de tipo o de favoritos, el espectáculo arranca de nuevo con lo elegido.
func reiniciar_espectaculo() -> void:
	if not en_mano.is_empty():
		en_mano.fin = minf(en_mano.fin, en_mano.t + 0.6)   # al cambiar de fuego, la chispita se apaga
		en_mano = {}
	agarrada = false
	guion.clear()
	acto = 0
	pausa = 0.0


# --- Sonido ---------------------------------------------------------------

func _crear_audio() -> void:
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in 40:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 100000.0
		p.attenuation = 0.0001
		p.panning_strength = 0.8
		add_child(p)
		voces.append(p)


## Cada tipo golpea distinto (volumen y tono en tipos.gd) y no hay dos iguales; más grande, más fuerte y grave.
func _estallido(d: Dictionary, pos: Vector3, escala: float) -> void:
	var fuerza: float = d.get("volumen", 1.0) * escala
	ultimo_golpe = (ultimo_golpe + randi_range(1, ESTALLIDOS - 1)) % ESTALLIDOS     # nunca dos seguidos iguales
	var que := "estallido%d" % (ultimo_golpe + 1)
	if d.has("sonido") and not str(d.sonido).begins_with("estallido"):
		que = d.sonido
	if fuerza <= 0.0:
		return
	var tono := float(d.get("tono", 1.0)) / sqrt(escala)
	_sonar_luego(que, pos, -3.0 + linear_to_db(fuerza) + randf_range(-1.8, 1.2), randf_range(0.9, 1.1) * tono)
	if fuerza > 0.35:              # el eco vuelve del otro lado, más grave y tarde
		_sonar_luego("eco%d" % randi_range(1, 2), Vector3(-pos.x * 0.8 + randf_range(-60, 60), pos.y, pos.z), -13.0 + linear_to_db(fuerza), randf_range(0.88, 1.08) * lerpf(1.0, tono, 0.5), randf_range(0.45, 0.95))


## Sonidos que un efecto en línea suelta después del primero.
func _otros_sonidos(d: Dictionary, pos: Vector3, escala: float, viaje: float) -> void:
	for s: Array in d.get("sonidos2", []):
		var fuerza: float = s[2] * d.get("volumen", 1.0) * escala
		if fuerza <= 0.0:
			continue
		var golpe: bool = s[0].begins_with("estallido")
		pendientes.append({que = s[0], pos = pos + Vector3(randf_range(-60, 60), 0, 0), db = (-3.0 if golpe else -8.0) + linear_to_db(fuerza) + randf_range(-1.5, 1.5),
			tono = randf_range(0.92, 1.1) * (minf(2.2, 1.0 / sqrt(s[2])) if golpe else 1.0), en = viaje + s[1] + randf_range(-0.02, 0.02)})


func _sonar_luego(que: String, pos: Vector3, db: float, tono: float, extra := 0.0) -> void:
	var dist := Vector3(pos.x, pos.y, pos.z + DIST).length()
	pendientes.append({que = que, pos = pos, db = db, tono = tono, en = dist / SONIDO + extra})


func _sonar(s: Dictionary) -> void:
	if not sonido:
		return
	if s.que.begins_with("eco") and voces.filter(func(v: AudioStreamPlayer2D) -> bool: return v.playing).size() > 24:
		return                     # en una traca, las explosiones tienen preferencia sobre los ecos
	for p in voces:
		if not p.playing:
			var v := get_viewport_rect().size
			p.position = Vector2(v.x * (0.5 + s.pos.x / ancho_mundo()), v.y * 0.5)
			p.stream = audio[s.que]
			p.volume_db = s.db
			p.pitch_scale = s.tono * (0.6 if lenta else 1.0)
			p.play()
			return


# --- Controles ------------------------------------------------------------

## Tres dedos quietos un segundo devuelven los controles en modo limpio.
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			dedos[ev.index] = true
		else:
			dedos.erase(ev.index)
		con_tres = 0.0


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		tocar(ev.position)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		agarrada = false
	elif ev is InputEventMouseMotion and agarrada and not en_mano.is_empty():
		en_mano.meta = _a_mundo(ev.position)
	elif ev is InputEventScreenTouch and ev.pressed and ev.index > 0 and not agarrada:
		tocar(ev.position)      # segundo dedo y siguientes; el primero llega como clic
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_SPACE: poner_espectaculo(not espectaculo)
			KEY_H: menu.poner_limpio(not menu.limpio, false)
			KEY_M:
				menu.poner_limpio(false)
				menu.abrir(not menu.abierto)
			KEY_ESCAPE:
				menu.poner_limpio(false)
				menu.abrir(false)
			KEY_B: poner_fondo((tipo_fondo + 1) % (4 if hay_imagen else 3))
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func tocar(p: Vector2) -> void:
	menu.buscador.release_focus()
	menu.despertar()
	var d: Dictionary = Tipos.TIPOS.get(tipo, {})
	if d.get("sigue", false):
		var donde := _a_mundo(p)
		if en_mano.is_empty() or en_mano.t > en_mano.vida:
			en_mano = _lanzar_efecto(d, donde)
		agarrada = true
		en_mano.meta = donde
		return
	lanzar(pantalla_a_mundo(p), tipo)


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:   # botón Atrás de Android
		if menu.limpio:
			menu.poner_limpio(false)
		elif menu.abierto:
			menu.abrir(false)
		else:
			get_tree().quit()


func poner_espectaculo(si: bool) -> void:
	espectaculo = si
	reiniciar_espectaculo()
	menu.marcar_espectaculo(si)


func poner_idioma(cual: String) -> void:
	idioma = cual
	Idioma.poner(cual)
	remoto.traducir()
	menu.marcar_remoto(remoto.resumen, remoto.version_nueva())
	menu.marcar_idioma(cual)
	guardar()


func poner_estilo(i: int) -> void:
	estilo = i
	_aplicar_estilo()
	_preparar_mallas()
	menu.marcar_estilo(i)
	guardar()


func _aplicar_estilo() -> void:
	# Sobre la cámara, a media fuerza: el filtro también cambiaría lo que se ve de verdad.
	var f := 0.5 if tipo_fondo == 4 else 1.0
	for k in ["tonos", "satura", "blanco", "halacion", "grano", "vineta"]:
		final_mat.set_shader_parameter(k, lerpf(ESTILOS[0][k], ESTILOS[estilo][k], f))


func poner_cohetes(si: bool) -> void:
	con_cohetes = si
	guardar()


func poner_sonido(si: bool) -> void:
	sonido = si
	if not si:
		for p in voces:
			p.stop()


func poner_calidad(i: int, a_mano := false) -> void:
	calidad = i
	_preparar_mallas()
	calidad_auto = calidad_auto and not a_mano
	menu.marcar_calidad(i)
	_ajustar()
	guardar()


## Si el equipo no llega, baja la calidad sola (hasta que la elijas a mano).
func _vigilar(delta: float) -> void:
	if not calidad_auto or calidad == 0 or tiempo < 4.0:
		return
	lentitud = lentitud + delta if Engine.get_frames_per_second() < 40.0 else 0.0
	if lentitud > 3.0:
		lentitud = -3.0
		poner_calidad(calidad - 1)
