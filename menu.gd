extends Control
## Menú lateral: Fuegos (con buscador), Fondo y Ajustes.

const Tipos := preload("res://tipos.gd")
const Icono := preload("res://icono.gd")
const Camara := preload("res://camara.gd")
const Idioma := preload("res://idioma.gd")
const ACENTO := Color(1.0, 0.76, 0.42)
const TEXTO := Color(0.93, 0.94, 0.98)
const TENUE := Color(0.66, 0.7, 0.82)
const FAV := "*"                  # clave de «Al azar de favoritos»

var app: Node                     # main.gd
var abierto := false
var limpio := false               # modo limpio: sin ningún control a la vista
var _guardado := ""               # aviso que llegó en modo limpio, para mostrarlo al salir
var margen := Vector4.ZERO        # izquierda, arriba, derecha, abajo (muescas del móvil)

var barra: Control
var btn_menu: Button
var chip: Button
var chip_icono: Control
var chip_texto: Label
var btn_show: Button
var show_icono: Control
var fps: Label
var aviso: Label
var panel: PanelContainer
var paginas: Array[Control] = []
var pestanas: Array[Button] = []
var buscador: LineEdit
var vacio: Label
var lista: ScrollContainer
var secciones: Array[Dictionary] = []
var fichas := {}
var fichas_fav := {}              # copias en la sección Favoritos
var estrellas := {}
var titulo_fav: Label
var _columna: VBoxContainer
var nota_remoto: Label
var btn_version: Button
var rejilla_fav: GridContainer
var fondos: Array[Button] = []
var fila_brillo: Control
var fila_camara: Control
var btn_otra: Button
var btn_calidad: Array[Button] = []
var btn_estilo: Array[Button] = []
var btn_idioma: Array[Button] = []
var _toque_estrella := -1
var quieto := 0.0
var aviso_t := 0.0                # segundos que le quedan al texto en pantalla
var _x := 0.0                     # 0 cerrado, 1 abierto
var _anim: Tween


func crear(p_app: Node) -> void:
	app = p_app
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _tema()
	_crear_barra()
	_crear_panel()
	move_child(aviso, -1)          # los avisos de cámara o imagen se leen sobre el panel
	elegir(app.tipo, false)
	mostrar_pagina(0)


# --- Barra siempre visible --------------------------------------------------

func _crear_barra() -> void:
	barra = Control.new()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(barra)
	btn_menu = _boton_icono("menu")
	btn_menu.pressed.connect(func() -> void: abrir(not abierto))
	barra.add_child(btn_menu)
	chip = Button.new()
	chip.focus_mode = Control.FOCUS_NONE
	chip.pressed.connect(func() -> void:
		mostrar_pagina(0)
		abrir(true))
	var h := _dentro(chip, 6, 14)
	chip_icono = _icono("", 34)
	chip_texto = Label.new()
	h.add_child(chip_icono)
	h.add_child(chip_texto)
	barra.add_child(chip)
	btn_show = _boton_icono("pausa")
	show_icono = btn_show.get_child(0)
	btn_show.pressed.connect(func() -> void: app.poner_espectaculo(not app.espectaculo))
	barra.add_child(btn_show)
	fps = Label.new()
	fps.add_theme_color_override("font_color", TENUE)
	barra.add_child(fps)
	aviso = Label.new()
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.add_theme_constant_override("outline_size", 6)
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.8)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(12)
	aviso.add_theme_stylebox_override("normal", sb)
	add_child(aviso)


func _boton_icono(nombre: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(48, 48)
	var i := _icono(nombre, 24)
	i.position = Vector2(12, 12)
	i.size = Vector2(24, 24)
	b.add_child(i)
	return b


func _icono(nombre: String, lado: float) -> Control:
	var i := Icono.new()
	i.nombre = nombre
	i.custom_minimum_size = Vector2(lado, lado)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return i


func _dentro(b: Button, izq: int, der: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = izq
	h.offset_right = -der
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	b.add_child(h)
	return h


# --- Panel -------------------------------------------------------------------

func _crear_panel() -> void:
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = false
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 4)
	col.add_child(cab)
	for i in 3:
		var b := Button.new()
		b.text = ["Fuegos", "Fondo", "Ajustes"][i]
		b.theme_type_variation = "Pestana"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		b.pressed.connect(mostrar_pagina.bind(i))
		cab.add_child(b)
		pestanas.append(b)
	var x := _boton_icono("cerrar")
	x.theme_type_variation = "Pestana"
	x.custom_minimum_size = Vector2(48, 44)
	x.pressed.connect(abrir.bind(false))
	cab.add_child(x)

	for f: Callable in [_pagina_fuegos, _pagina_fondo, _pagina_ajustes]:
		var p: Control = f.call()
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(p)
		paginas.append(p)


func _pagina_fuegos() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	buscador = LineEdit.new()
	buscador.placeholder_text = "Buscar: corazón, oro, lluvia…"
	buscador.clear_button_enabled = true
	buscador.custom_minimum_size.y = 46
	buscador.text_changed.connect(filtrar)
	buscador.text_submitted.connect(func(_t: String) -> void:
		for n in fichas:
			if fichas[n].is_visible_in_tree() and (Tipos.TIPOS.has(n) or buscador.text == ""):
				elegir(n)
				return)
	v.add_child(buscador)
	lista = ScrollContainer.new()
	lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(lista)
	_columna = VBoxContainer.new()
	_columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columna.add_theme_constant_override("separation", 6)
	lista.add_child(_columna)
	_llenar_lista()
	return v


func _llenar_lista() -> void:
	for x in _columna.get_children():
		_columna.remove_child(x)
		x.queue_free()
	fichas.clear()
	fichas_fav.clear()
	estrellas.clear()
	secciones.clear()
	vacio = Label.new()
	vacio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vacio.add_theme_color_override("font_color", TENUE)
	vacio.visible = false
	_columna.add_child(vacio)
	fichas[""] = _ficha("Al azar", "")
	_columna.add_child(fichas[""])
	fichas[FAV] = _ficha("Al azar de favoritos", FAV)
	_columna.add_child(fichas[FAV])
	titulo_fav = _titulo("Favoritos")
	_columna.add_child(titulo_fav)
	rejilla_fav = _rejilla()
	_columna.add_child(rejilla_fav)
	for cat in Tipos.CATEGORIAS:
		var nombres := []
		for n in Tipos.TIPOS:
			if Tipos.TIPOS[n].cat == cat:
				nombres.append(n)
		if nombres.is_empty():
			continue
		var t := _titulo(cat)
		_columna.add_child(t)
		var g := _rejilla()
		_columna.add_child(g)
		for n in nombres:
			fichas[n] = _ficha(n, n)
			g.add_child(fichas[n])
		secciones.append({titulo = t, rejilla = g, nombres = nombres})
	refrescar_favoritos()


## Han llegado fuegos distintos: se rehace la lista sin perder lo elegido ni la búsqueda.
## Si hay nombres nuevos, abre la lista por arriba, que es donde salen.
func rehacer_lista(recientes: Array = []) -> void:
	var donde := lista.scroll_vertical
	if not recientes.is_empty():
		donde = 0
		buscador.text = ""
		mostrar_pagina(0)
		avisar(tr("Fuego nuevo: " if recientes.size() == 1 else "Fuegos nuevos: ") + ", ".join(recientes.slice(0, 4).map(func(n: String) -> String: return tr(n))) + ("…" if recientes.size() > 4 else ""))
	_llenar_lista()
	elegir(app.tipo, false)
	filtrar(buscador.text)
	await get_tree().process_frame
	lista.scroll_vertical = donde


func marcar_remoto(texto: String, enlace: String) -> void:
	nota_remoto.text = texto
	btn_version.visible = enlace != ""


func _titulo(texto: String) -> Label:
	var t := Label.new()
	t.text = texto
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", ACENTO)
	t.custom_minimum_size.y = 30
	t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return t


func _rejilla() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	return g


# --- Favoritos ---------------------------------------------------------------

func alternar_favorito(n: String) -> void:
	if n in app.favoritos:
		app.favoritos.erase(n)
	else:
		app.favoritos.append(n)
	if app.favoritos.is_empty() and app.tipo == FAV:
		elegir("", false)
	if app.tipo == FAV:
		app.reiniciar_espectaculo()
	refrescar_favoritos.call_deferred()
	app.guardar()


func refrescar_favoritos() -> void:
	var antes := rejilla_fav.get_combined_minimum_size().y if titulo_fav.visible else -1.0
	for n in fichas_fav:
		rejilla_fav.remove_child(fichas_fav[n])
		fichas_fav[n].queue_free()
	fichas_fav.clear()
	for n in app.favoritos:
		fichas_fav[n] = _ficha(n, n)
		fichas_fav[n].set_pressed_no_signal(n == app.tipo)
		rejilla_fav.add_child(fichas_fav[n])
	for n in estrellas:
		_pintar_estrella(estrellas[n], n)
	var hay: bool = not app.favoritos.is_empty()
	var b: Button = fichas[FAV]
	b.disabled = not hay
	b.modulate.a = 1.0 if hay else 0.55
	(b.get_child(0).get_child(1) as Label).text = "Al azar de favoritos" if hay else "Al azar de favoritos: marca alguno con la estrella"
	_ver_favoritos()
	# La lista no debe saltar bajo el dedo cuando la sección crece o encoge.
	var ahora := rejilla_fav.get_combined_minimum_size().y if titulo_fav.visible else -1.0
	if lista.scroll_vertical > 0 and buscador.text == "" and antes != ahora:
		var cambio := ahora - antes
		if antes < 0.0 or ahora < 0.0:
			cambio += signf(cambio) * (titulo_fav.get_combined_minimum_size().y + 11.0)
		await get_tree().process_frame
		lista.scroll_vertical += int(cambio)


func _ver_favoritos() -> void:
	var si: bool = buscador.text.strip_edges() == "" and not app.favoritos.is_empty()
	titulo_fav.visible = si
	rejilla_fav.visible = si


func _pintar_estrella(b: Button, n: String) -> void:
	var si: bool = n in app.favoritos
	b.get_child(0).nombre = "estrella_llena" if si else "estrella"
	b.tooltip_text = "Quitar de favoritos" if si else "Añadir a favoritos"


func _ficha(texto: String, clave: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Ficha"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = texto
	var h := _dentro(b, 8, 6)
	h.add_child(_icono(texto, 42))
	var l := Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 15)
	h.add_child(l)
	if not Tipos.TIPOS.has(clave):
		b.pressed.connect(elegir.bind(clave))
	else:
		h.offset_left = 6
		h.offset_right = -33
		h.add_theme_constant_override("separation", 5)
		h.get_child(0).custom_minimum_size = Vector2(36, 36)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_font_size_override("font_size", 14)
		var e := Button.new()
		e.flat = true
		e.focus_mode = Control.FOCUS_NONE
		e.mouse_filter = Control.MOUSE_FILTER_PASS
		e.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		e.offset_left = -38
		var i := _icono("estrella", 20)
		i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		i.offset_left = -10
		i.offset_right = 10
		i.offset_top = -10
		i.offset_bottom = 10
		e.add_child(i)
		_pintar_estrella(e, clave)
		e.pressed.connect(func() -> void:
			_toque_estrella = Engine.get_process_frames()
			alternar_favorito(clave))
		b.add_child(e)
		# La estrella deja pasar el toque para poder deslizar la lista: aquí se distingue quién lo recibe.
		b.pressed.connect(func() -> void:
			if _toque_estrella == Engine.get_process_frames():
				b.set_pressed_no_signal(clave == app.tipo)
			else:
				elegir(clave))
		if not estrellas.has(clave):
			estrellas[clave] = e
	return b


func _pagina_fondo() -> Control:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	s.add_child(v)
	for i in app.FONDOS.size():
		var b := _ficha(app.FONDOS[i], "")
		b.pressed.disconnect(elegir)
		b.pressed.connect(func() -> void:
			marcar_fondo(app.tipo_fondo)   # la marca cambia cuando el fondo se aplica
			app.elegir_fondo(i))
		if i == 4 and not Camara.disponible():
			b.disabled = true
			(b.get_child(0).get_child(1) as Label).text = "Cámara (solo en el móvil)"
			b.modulate.a = 0.5
		v.add_child(b)
		fondos.append(b)
	fila_brillo = VBoxContainer.new()
	var l := Label.new()
	l.text = "Brillo del fondo"
	l.custom_minimum_size.y = 34
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	fila_brillo.add_child(l)
	var d := HSlider.new()
	d.min_value = 0.15
	d.max_value = 1.0
	d.step = 0.01
	d.value = app.brillo
	d.custom_minimum_size.y = 40
	d.focus_mode = Control.FOCUS_NONE
	d.value_changed.connect(app.poner_brillo)
	fila_brillo.add_child(d)
	v.add_child(fila_brillo)
	btn_otra = _accion("Cambiar imagen", app.abrir_dialogo)
	v.add_child(btn_otra)
	fila_camara = VBoxContainer.new()
	fila_camara.add_child(_interruptor("Fijar los fuegos al cielo", app.fijar_cielo, func(x: bool) -> void: app.fijar_cielo = x))
	fila_camara.add_child(_accion("Girar imagen 90°", app.girar_camara))
	v.add_child(fila_camara)
	return s


func _pagina_ajustes() -> Control:
	var caja := ScrollContainer.new()
	caja.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	caja.add_child(v)
	btn_version = _accion("Hay una versión nueva: descargar", app.abrir_version)
	btn_version.visible = false
	v.add_child(btn_version)
	v.add_child(_accion("Ocultar controles para grabar", poner_limpio.bind(true)))
	var nota := Label.new()
	nota.text = "Vuelven con el botón Atrás o dejando tres dedos en la pantalla un segundo." if OS.has_feature("mobile") else "Vuelven con la tecla H."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD
	nota.add_theme_font_size_override("font_size", 14)
	nota.add_theme_color_override("font_color", TENUE)
	v.add_child(nota)
	v.add_child(_interruptor("Sonido", app.sonido, app.poner_sonido))
	v.add_child(_interruptor("Lanzar con cohetes", app.con_cohetes, app.poner_cohetes))
	v.add_child(_interruptor("Cámara lenta", app.lenta, func(x: bool) -> void: app.lenta = x))
	v.add_child(_interruptor("Mostrar FPS", app.ver_fps, func(x: bool) -> void: app.ver_fps = x))
	var le := Label.new()
	le.text = "Estilo de imagen"
	le.custom_minimum_size.y = 34
	le.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(le)
	var he := HBoxContainer.new()
	he.add_theme_constant_override("separation", 6)
	v.add_child(he)
	for i in app.ESTILOS.size():
		var b := Button.new()
		b.theme_type_variation = "Ficha"
		b.text = app.ESTILOS[i].nombre
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(app.poner_estilo.bind(i))
		he.add_child(b)
		btn_estilo.append(b)
	var l := Label.new()
	l.text = "Calidad"
	l.custom_minimum_size.y = 34
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	for i in 3:
		var b := Button.new()
		b.theme_type_variation = "Ficha"
		b.text = app.CALIDAD[i].nombre
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(app.poner_calidad.bind(i, true))
		h.add_child(b)
		btn_calidad.append(b)
	var li := Label.new()
	li.text = "Idioma"
	li.custom_minimum_size.y = 40
	li.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(li)
	var hi := HBoxContainer.new()
	hi.add_theme_constant_override("separation", 6)
	v.add_child(hi)
	for i in Idioma.OPCIONES.size():
		var b := Button.new()
		b.theme_type_variation = "Ficha"
		b.text = Idioma.NOMBRES[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(app.poner_idioma.bind(Idioma.OPCIONES[i]))
		hi.add_child(b)
		btn_idioma.append(b)
	var t := Label.new()
	t.text = "Fuegos en línea"
	t.custom_minimum_size.y = 40
	t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(t)
	v.add_child(_accion("Buscar fuegos nuevos", app.buscar_en_linea))
	nota_remoto = Label.new()
	nota_remoto.autowrap_mode = TextServer.AUTOWRAP_WORD
	nota_remoto.add_theme_font_size_override("font_size", 14)
	nota_remoto.add_theme_color_override("font_color", TENUE)
	v.add_child(nota_remoto)
	return caja


func _accion(texto: String, f: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Ficha"
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	b.pressed.connect(f)
	return b


func _interruptor(texto: String, valor: bool, f: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = texto
	c.button_pressed = valor
	c.focus_mode = Control.FOCUS_NONE
	c.custom_minimum_size.y = 48
	c.toggled.connect(f)
	return c


# --- Acciones ----------------------------------------------------------------

func mostrar_pagina(i: int) -> void:
	for k in 3:
		paginas[k].visible = k == i
		pestanas[k].set_pressed_no_signal(k == i)
	if i != 0:
		buscador.release_focus()


func abrir(si: bool) -> void:
	abierto = si
	despertar()
	if si:
		panel.visible = true
		aviso_t = 0.0
	else:
		buscador.release_focus()
	if _anim:
		_anim.kill()
	_anim = create_tween()
	_anim.tween_method(func(x: float) -> void:
		_x = x
		colocar(), _x, 1.0 if si else 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not si:
		_anim.tween_callback(func() -> void: panel.visible = false)


func poner_limpio(si: bool, con_nota := true) -> void:
	if si == limpio:
		return
	if si:
		abrir(false)
		_anim.kill()
		_x = 0.0
		panel.visible = false
		colocar()
		if con_nota:
			avisar("Controles ocultos. Vuelven con Atrás o con tres dedos un segundo." if OS.has_feature("mobile") else "Controles ocultos. Vuelven con la tecla H.", 3.0)
		else:
			avisar("")
	limpio = si
	barra.visible = not si
	if not si:
		despertar()
		avisar(_guardado)
		_guardado = ""


func elegir(clave: String, cierra := true) -> void:
	if clave != app.tipo:
		app.reiniciar_espectaculo()
	app.tipo = clave
	for n in fichas:
		fichas[n].set_pressed_no_signal(n == clave)
	for n in fichas_fav:
		fichas_fav[n].set_pressed_no_signal(n == clave)
	chip_icono.nombre = {"": "Al azar", FAV: "Al azar de favoritos"}.get(clave, clave)
	app.guardar()
	chip_texto.text = chip_icono.nombre
	colocar()
	# En pantallas estrechas el panel tapa el cielo: se cierra al elegir.
	if cierra and size.x < 620.0:
		abrir(false)
	elif cierra:
		buscador.release_focus()


static func simple(s: String) -> String:
	s = s.to_lower().strip_edges().replace("\u00AD", "")   # guion opcional de palabras largas
	for p in ["áa", "ée", "íi", "óo", "úu", "üu", "ñn"]:
		s = s.replace(p[0], p[1])
	return s


func filtrar(texto: String) -> void:
	var partes := simple(texto).split(" ", false)
	var total := 0
	for s in secciones:
		var hay := 0
		for n in s.nombres:
			var d: Dictionary = Tipos.TIPOS[n]
			var marca := "favoritos favorites" if n in app.favoritos else ""
			var donde := simple("%s %s %s %s %s %s %s" % [n, tr(n), d.busca, tr(d.busca) if d.busca != "" else "", d.cat, tr(d.cat), marca])
			var ok := true
			for p in partes:
				ok = ok and p in donde
			fichas[n].visible = ok
			hay += int(ok)
		s.titulo.visible = hay > 0
		s.rejilla.visible = hay > 0
		total += hay
	fichas[""].visible = partes.is_empty()
	fichas[FAV].visible = partes.is_empty()
	_ver_favoritos()
	vacio.visible = total == 0
	vacio.text = tr("Ningún fuego coincide con «%s». Prueba con una forma o un color, como «oro» o «esfera».") % texto.strip_edges()
	lista.scroll_vertical = 0


func marcar_fondo(i: int) -> void:
	for k in fondos.size():
		fondos[k].set_pressed_no_signal(k == i)
	fila_brillo.visible = i >= 3
	btn_otra.visible = i == 3
	fila_camara.visible = i == 4


func marcar_calidad(i: int) -> void:
	for k in 3:
		btn_calidad[k].set_pressed_no_signal(k == i)


func marcar_estilo(i: int) -> void:
	for k in btn_estilo.size():
		btn_estilo[k].set_pressed_no_signal(k == i)


func marcar_idioma(cual: String) -> void:
	for i in btn_idioma.size():
		btn_idioma[i].set_pressed_no_signal(Idioma.OPCIONES[i] == cual)
	if buscador.text != "":
		filtrar(buscador.text)
	colocar.call_deferred()


func marcar_espectaculo(si: bool) -> void:
	show_icono.nombre = "pausa" if si else "play"
	btn_show.tooltip_text = "Pausar el espectáculo" if si else "Iniciar el espectáculo"


## Texto pasajero: se desvanece solo y no vuelve al tocar la pantalla.
func avisar(texto: String, segundos := 8.0) -> void:
	if limpio:                    # nada debe aparecer en la grabación
		_guardado = texto
		return
	aviso.text = texto
	aviso_t = segundos if texto != "" else 0.0
	colocar()
	colocar.call_deferred()        # la altura final se conoce tras repartir las líneas


func despertar() -> void:
	quieto = 0.0
	barra.modulate.a = 1.0


func _process(delta: float) -> void:
	quieto += delta
	var a := 1.0 if abierto else lerpf(1.0, 0.35, smoothstep(5.0, 6.0, quieto))
	barra.modulate.a = a
	aviso_t = maxf(0.0, aviso_t - delta)
	aviso.modulate.a = minf(1.0, aviso_t)
	aviso.visible = aviso_t > 0.0
	fps.visible = app.ver_fps
	fps.text = "%d FPS" % Engine.get_frames_per_second()


func colocar() -> void:
	if panel == null:
		return
	var izq := margen.x + 12.0
	var arr := margen.y + 12.0
	var ancho := minf(372.0, size.x - margen.x - 32.0)
	panel.size = Vector2(ancho + margen.x, size.y)
	panel.position = Vector2(-panel.size.x * (1.0 - _x), 0)
	var sb: StyleBoxFlat = panel.get_theme_stylebox("panel")
	sb.content_margin_left = margen.x + 14
	sb.content_margin_top = arr
	var teclado := 0.0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		teclado = DisplayServer.virtual_keyboard_get_height() / get_window().content_scale_factor
	sb.content_margin_bottom = maxf(margen.w + 10, teclado + 8)
	btn_menu.position = Vector2(izq, arr)
	chip.position = Vector2(izq + 56, arr)
	chip.size = Vector2(62 + chip_texto.get_minimum_size().x, 48)
	btn_show.position = Vector2(size.x - margen.z - 60, arr)
	fps.position = Vector2(size.x - margen.z - 128, arr + 12)
	btn_menu.visible = _x < 0.5
	chip.visible = _x < 0.5
	var desde := panel.size.x * _x if size.x >= 620.0 else 0.0
	aviso.size = Vector2(minf(520.0, size.x - desde - 32.0), 0)
	aviso.position = Vector2(desde + (size.x - desde - aviso.size.x) * 0.5, size.y - margen.w - 24 - aviso.get_minimum_size().y)


func _tema() -> Theme:
	var th := Theme.new()
	th.default_font_size = 16
	var caja := func(c: Color, r := 12, borde := Color.TRANSPARENT) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(r)
		s.content_margin_left = 12
		s.content_margin_right = 12
		if borde.a > 0.0:
			s.border_color = borde
			s.set_border_width_all(2)
		return s
	var estilos := {
		Button = [Color(0.06, 0.07, 0.12, 0.72), Color(0.13, 0.15, 0.24, 0.85), Color(0.2, 0.22, 0.33, 0.9)],
		Ficha = [Color(1, 1, 1, 0.055), Color(1, 1, 1, 0.1), Color(1.0, 0.76, 0.42, 0.16)],
		Pestana = [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.12)],
	}
	for t in estilos:
		if t != "Button":
			th.set_type_variation(t, "Button")
		var e: Array = estilos[t]
		th.set_stylebox("normal", t, caja.call(e[0]))
		th.set_stylebox("disabled", t, caja.call(e[0]))
		th.set_stylebox("hover", t, caja.call(e[1]))
		var pres: StyleBoxFlat = caja.call(e[2], 12, ACENTO if t == "Ficha" else Color.TRANSPARENT)
		th.set_stylebox("pressed", t, pres)
		th.set_stylebox("hover_pressed", t, pres)
	for e in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		var est: StyleBoxFlat = th.get_stylebox(e, "Pestana")
		est.content_margin_left = 6
		est.content_margin_right = 6
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "Button", TEXTO)
		th.set_color(c, "CheckButton", TEXTO)
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		var v := StyleBoxEmpty.new()
		v.content_margin_left = 4
		th.set_stylebox(e, "CheckButton", v)
	th.set_color("button_checked_color", "CheckButton", ACENTO)
	th.set_color("button_unchecked_color", "CheckButton", TENUE)
	th.set_color("font_color", "Label", TEXTO)
	var p: StyleBoxFlat = caja.call(Color(0.035, 0.04, 0.075, 0.94), 0)
	p.content_margin_right = 14
	th.set_stylebox("panel", "PanelContainer", p)
	th.set_stylebox("normal", "LineEdit", caja.call(Color(1, 1, 1, 0.08)))
	var foco: StyleBoxFlat = caja.call(Color(1, 1, 1, 0.0), 12, ACENTO)
	th.set_stylebox("focus", "LineEdit", foco)
	th.set_color("font_color", "LineEdit", TEXTO)
	th.set_color("font_placeholder_color", "LineEdit", TENUE)
	return th
