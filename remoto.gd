extends Node
## Fuegos, espectáculos y avisos desde Firestore, sin actualizar la app.
## Solo lee datos públicos. Todo se revisa y se limita: un texto mal escrito se ignora y se anota en Ajustes.
##
## Colección «publico»:
##   fuegos        un campo de texto por fuego:  Rosa gigante = "base: Peonía; color: rosa; tamaño: 130"
##   espectaculos  un campo de texto por acto:   Navidad = "1, Estrella, 0, 200, 1.2; 3, Sauce, -0.5, 190, 1"
##   efectos       un campo de texto por fuego con comportamiento propio: ver efectos.gd
##   config        aviso, version y enlace

signal cambio(recientes: Array)    # hay fuegos distintos: rehacer el menú
signal estado(texto: String)

const Tipos := preload("res://tipos.gd")
const Efectos := preload("res://efectos.gd")
const Idioma := preload("res://idioma.gd")
const PROYECTO := "fireworks-5b694"
const COPIA := "user://remoto.json"

var direccion := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/publico?pageSize=50" % PROYECTO
var errores: PackedStringArray = []
var nuevos := 0
var actos: Array = []
var config := {}
var resumen := "Aún no se han buscado fuegos en línea."
var _http: HTTPRequest
var _ultimo := ""
var _compilados := {}

# nombre en el texto -> [clave interna, mínimo, máximo]
const NUMEROS := {
	"tamano": ["r", 20.0, 170.0], "chispas": ["n", 4.0, 700.0], "duracion": ["life", 0.5, 7.0],
	"estela": ["trail", 0.05, 2.5], "grosor": ["width", 0.2, 3.0], "brillo": ["power", 1.0, 20.0],
	"polvo": ["glitter", 0.0, 1.0], "brillo estela": ["trail_power", 0.2, 5.0], "caida": ["grav", 0.0, 60.0],
	"freno": ["drag", 0.4, 5.0], "parpadeo": ["strobe", 0.0, 1.0], "desorden": ["spread", 0.0, 0.6],
	"bolas": ["bolas", 1.0, 30.0], "ritmo": ["ritmo", 0.15, 3.0], "cola": ["cola", 0.3, 5.0],
	"centro": ["core", 0.0, 0.8], "remolino": ["remolino", 0.0, 40.0], "barrido": ["barrido", -0.6, 0.6],
	"volumen": ["volumen", 0.0, 2.0], "tono": ["tono", 0.5, 2.0],
}
const COLORES := {
	"rojo": Tipos.ROJO, "verde": Tipos.VERDE, "azul": Tipos.AZUL, "violeta": Tipos.VIOLETA, "morado": Tipos.VIOLETA,
	"oro": Tipos.ORO, "dorado": Tipos.ORO, "plata": Tipos.PLATA, "blanco": Tipos.PLATA, "cian": Tipos.CIAN,
	"celeste": Tipos.CIAN, "rosa": Tipos.ROSA, "amarillo": Tipos.LIMON, "naranja": Vector3(1.0, 0.32, 0.04),
}
# letras del dibujo que fijan color; cualquier otra marca usa el color del fuego
const LETRAS := {"R": Tipos.ROJO, "V": Tipos.VERDE, "A": Tipos.AZUL, "M": Tipos.VIOLETA, "O": Tipos.ORO,
	"P": Tipos.PLATA, "C": Tipos.CIAN, "S": Tipos.ROSA, "L": Tipos.LIMON, "N": Vector3(1.0, 0.32, 0.04)}


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	_http.body_size_limit = 1500000
	add_child(_http)
	_http.request_completed.connect(_llego)


## Lo último descargado, para que funcione sin conexión. Se llama antes de crear el menú.
func cargar_copia() -> void:
	if FileAccess.file_exists(COPIA):
		var t := FileAccess.get_file_as_string(COPIA)
		if _aplicar(t):
			_ultimo = t


func actualizar() -> void:
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_decir("Buscando fuegos nuevos…")
	if _http.request(direccion) != OK:
		_decir("No se pudo conectar. Se usan los últimos fuegos guardados.")


func _llego(resultado: int, codigo: int, _cab: PackedStringArray, cuerpo: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_decir("Sin conexión. Se usan los últimos fuegos guardados.")
		return
	if codigo == 403:
		_decir("Firestore no permite leer: revisa que las reglas estén publicadas.")
		return
	if codigo == 404:
		_decir("Firestore aún no tiene la base de datos creada.")
		return
	if codigo != 200:
		_decir(tr("Firestore respondió con el error %d. Se usan los últimos fuegos guardados.") % codigo)
		return
	var t := cuerpo.get_string_from_utf8()
	if t == _ultimo:
		_decir(_contar())
		return
	var antes: Array = Tipos.TIPOS.keys()
	if not _aplicar(t):
		_decir("La respuesta de Firestore no se entiende. Se usan los últimos fuegos guardados.")
		return
	_ultimo = t
	var f := FileAccess.open(COPIA, FileAccess.WRITE)
	if f != null:
		f.store_string(t)
	_decir(_contar())
	cambio.emit(Tipos.TIPOS.keys().filter(func(n: String) -> bool: return not n in antes and not Tipos.BASE.has(n)))


func _decir(t: String) -> void:
	resumen = t
	if OS.is_debug_build():
		print("[en línea] ", t)
	estado.emit(t)


## Al cambiar de idioma, rehace los mensajes sin volver a descargar.
func traducir() -> void:
	if _ultimo != "" and _aplicar(_ultimo):
		resumen = _contar()


func _contar() -> String:
	var s := tr("No hay fuegos en línea todavía.") if nuevos == 0 else (tr("1 fuego en línea.") if nuevos == 1 else tr("%d fuegos en línea.") % nuevos)
	if not errores.is_empty():
		s += "\n" + tr("Por corregir:") + "\n· " + "\n· ".join(errores)
	return s


# --- Lectura -----------------------------------------------------------------

func _aplicar(texto: String) -> bool:
	var j: Variant = JSON.parse_string(texto)
	if not j is Dictionary:
		return false
	var docs := {}
	var lista: Variant = j.get("documents", [])
	if lista is Array:
		for d in lista:
			if d is Dictionary and d.get("fields") is Dictionary:
				docs[str(d.get("name", "")).get_file()] = d.fields
	errores.clear()
	nuevos = 0
	actos.clear()
	config = {}
	var tipos: Dictionary = Tipos.BASE.duplicate(true)
	var pendientes: Dictionary = docs.get("fuegos", {})
	# Se añaden en orden alfabético: Firestore no conserva el orden en que se escriben.
	var nombres := pendientes.keys()
	nombres.sort()
	for n: String in nombres:
		if nuevos >= 80:
			errores.append(tr("Hay más de 80 fuegos: se ignoran los últimos"))
			break
		_fuego(tipos, n.strip_edges(), _pares(pendientes[n]))
	var ef: Dictionary = docs.get("efectos", {})
	var orden := ef.keys()
	orden.sort()
	for n: String in orden:
		_efecto(tipos, n.strip_edges(), _texto(ef[n]))
	Tipos.TIPOS = tipos
	Tipos.CATEGORIAS = Tipos.CATEGORIAS_BASE.duplicate()
	for n in tipos:
		if not tipos[n].cat in Tipos.CATEGORIAS:
			Tipos.CATEGORIAS.push_front(tipos[n].cat)
	var esp: Dictionary = docs.get("espectaculos", {})
	for n in esp:
		_acto(str(n), _texto(esp[n]))
	for k in docs.get("config", {}):
		config[simple(k)] = _texto(docs.config[k])
	return true


## Valor de Firestore -> texto.
func _texto(v: Variant) -> String:
	if v is Dictionary:
		for k in ["stringValue", "integerValue", "doubleValue", "booleanValue"]:
			if v.has(k):
				return str(v[k])
	return ""


## Admite un texto «clave: valor; clave: valor» o un mapa de Firestore con esas claves.
func _pares(v: Variant) -> Dictionary:
	var r := {}
	if v is Dictionary and v.get("mapValue") is Dictionary:
		var m: Variant = v.mapValue.get("fields", {})
		if m is Dictionary:
			for k in m:
				r[simple(k)] = _texto(m[k]).strip_edges()
		return r
	for trozo in _texto(v).replace("\\n", "\n").replace("\n", ";").split(";", false):
		var p := trozo.find(":")
		if p < 0:
			p = trozo.find("=")
		if p < 0:
			r[simple(trozo)] = "si"
		else:
			r[simple(trozo.left(p))] = trozo.substr(p + 1).strip_edges()
	return r


static func simple(s: String) -> String:
	s = s.to_lower().strip_edges().replace("_", " ")
	for p in ["áa", "ée", "íi", "óo", "úu", "üu", "ñn"]:
		s = s.replace(p[0], p[1])
	return s


static func _buscar(tipos: Dictionary, nombre: String) -> String:
	for n in tipos:
		if simple(n) == simple(nombre):
			return n
	return ""


func _fuego(tipos: Dictionary, nombre: String, p: Dictionary) -> void:
	if nombre == "" or nombre.length() > 24:
		errores.append(tr("«%s»: el nombre debe tener entre 1 y 24 letras") % nombre.left(24))
		return
	if p.is_empty():
		errores.append(tr("%s: está vacío") % nombre)
		return
	var ya := _buscar(tipos, nombre)
	if p.has("oculto"):
		if simple(p.oculto) in ["si", "true", "1"] and ya != "":
			tipos.erase(ya)
			return
		p.erase("oculto")
	if not _en_temporada(p.get("desde", ""), p.get("hasta", "")):
		if ya != "" and (p.has("desde") or p.has("hasta")):
			tipos.erase(ya)
		return
	p.erase("desde")
	p.erase("hasta")
	var base := ya
	if p.has("base"):
		base = _buscar(Tipos.BASE, p.base)
		if base == "":
			errores.append(tr("%s: no existe la base «%s»") % [nombre, p.base])
			return
	elif base == "":
		base = "Estrella" if p.has("dibujo") else "Peonía"
	p.erase("base")
	var d: Dictionary = Tipos.BASE.get(base, tipos.get(base, {})).duplicate(true)
	d.base = base
	if ya == "":
		d.cat = "Nuevos"
	var mal: PackedStringArray = []
	for k: String in p:
		var v: String = p[k]
		if NUMEROS.has(k):
			var num := v.replace(",", ".").replace("%", "")
			if not num.is_valid_float():
				mal.append(tr("«%s» debe ser un número") % k)
				continue
			var x := float(num)
			if is_nan(x) or is_inf(x):
				mal.append(tr("«%s» debe ser un número") % k)
				continue
			var regla: Array = NUMEROS[k]
			d[regla[0]] = clampf(x, regla[1], regla[2])
			continue
		match k:
			"color", "color2":
				var c := _color(v)
				if c == Vector3.ZERO:
					mal.append(tr("color «%s» desconocido") % v)
				else:
					d[k] = c
					if k == "color":
						d.muestra = true
						d.dos_colores = false
						d.erase("contraste")
			"explota":
				var otro := "Peonía" if simple(v) in ["si", "true", "1"] else _buscar(Tipos.BASE, v)
				if not d.has("bolas"):
					mal.append(tr("«explota» solo sirve con base: Vela romana"))
				elif otro == "" or Tipos.BASE[otro].get("directo", false):
					mal.append(tr("«explota» necesita un fuego que estalle en el aire, no «%s»") % v)
				else:
					d.explota = otro
			"crepita":
				d.crepita = simple(v) in ["si", "true", "1"]
			"categoria":
				d.cat = v.left(24) if v != "" else "Nuevos"
			"en":
				Idioma.anotar(nombre, v.left(24))
			"busca":
				d.busca = v.left(120)
			"dibujo":
				var q := _dibujo(v)
				if q.is_empty():
					mal.append(tr("el dibujo necesita entre 3 y 500 puntos"))
				else:
					d.puntos = q
					d.kind = 14
					d.n = q.size()
					if not p.has("grosor"):
						d.width = clampf(17.0 / sqrt(q.size()), 1.0, 2.4)   # pocos puntos, más gruesos
					d.erase("crepita")
			_:
				mal.append(tr("no conozco «%s»") % k)
	if not mal.is_empty():
		errores.append("%s: %s" % [nombre, ", ".join(mal)])
	if (p.has("dibujo") and not d.has("puntos")):
		return
	if d.has("n"):
		d.n = int(d.n)
	var clave := ya if ya != "" else nombre
	tipos[clave] = d
	nuevos += 1


func _efecto(tipos: Dictionary, nombre: String, t: String) -> void:
	var corte := t.find("###")
	if nombre == "" or nombre.length() > 24 or corte < 0:
		errores.append(tr("%s: al efecto le falta una parte. Copia el texto completo") % nombre.left(24))
		return
	var p := _pares({"stringValue": t.left(corte)})
	if p.has("requiere") and _comparar(p.requiere, mi_version()) > 0:
		errores.append(tr("%s: actualiza la app a la versión %s para verlo") % [nombre, p.requiere])
		return
	var codigo := t.substr(corte + 3).replace("\\n", "\n")
	# Compilar cuesta: si el texto no ha cambiado, se reutiliza.
	var clave := codigo.hash()
	if not _compilados.has(clave):
		_compilados[clave] = Efectos.compilar(codigo)
	if _compilados[clave].is_empty():
		errores.append(tr("%s: el código del efecto no funciona. Cópialo de nuevo completo") % nombre)
		return
	var num := func(k: String, por: float, a: float, b: float) -> float:
		return clampf(float(p[k]), a, b) if p.has(k) and str(p[k]).is_valid_float() else por
	var sigue := simple(p.get("sigue", "no")) in ["si", "true", "1"]
	var d := {cat = "Nuevos", busca = str(p.get("busca", "")).left(120), directo = true, efecto = _compilados[clave][0],
		n = int(num.call("n", 200.0, 1.0, 5000.0)), dura = num.call("duracion", 5.0, 0.5, 40.0), sigue = sigue,
		azar = not sigue and not simple(p.get("azar", "si")) in ["no", "false", "0"]}
	d.directo = sigue or not simple(p.get("cohete", "no")) in ["si", "true", "1"]     # con cohete, sube antes de estallar
	Idioma.anotar(nombre, str(p.get("en", "")).left(24))
	if str(p.get("categoria", "")) != "":
		d.cat = str(p.categoria).left(24)
	var c := _color(p.get("color", "oro"))
	d.color = c if c != Vector3.ZERO else Tipos.ORO
	if p.get("sonido", "") in Efectos.SONIDOS:
		d.sonido = p.sonido
	if _compilados[clave].size() > 1:
		d.efecto_cintas = _compilados[clave][1]
		d.cintas = int(num.call("cintas", 200.0, 1.0, 600.0))
	d.volumen = num.call("volumen", 1.0, 0.0, 2.0)
	d.tono = num.call("tono", 1.0, 0.5, 2.0)
	# «crepitar 1.9, estallido1 1.1 0.2»: más sonidos, con el segundo en que suenan y su tamaño (1 = normal).
	d.sonidos2 = []
	for trozo in str(p.get("sonido2", "")).split(",", false):
		var s := trozo.strip_edges().split(" ", false)
		if s.size() >= 2 and s[0] in Efectos.SONIDOS and s[1].is_valid_float() and d.sonidos2.size() < 12:
			d.sonidos2.append([s[0], clampf(s[1].to_float(), 0.0, d.dura), clampf(s[2].to_float(), 0.02, 2.0) if s.size() > 2 else 1.0])
	var dib := _dibujo(p.get("icono", ""))
	if not dib.is_empty():
		d.icono = dib
	tipos[nombre] = d
	nuevos += 1


static func mi_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


static func _comparar(uno: String, otro: String) -> int:
	var a := uno.split(".")
	var b := otro.split(".")
	for i in maxi(a.size(), b.size()):
		var x := int(a[i]) if i < a.size() else 0
		var y := int(b[i]) if i < b.size() else 0
		if x != y:
			return 1 if x > y else -1
	return 0


func _color(t: String) -> Vector3:
	var s := simple(t)
	if COLORES.has(s):
		return COLORES[s]
	var hexa := s.trim_prefix("#")
	if hexa.length() == 6 and hexa.is_valid_hex_number():
		var c := Color.html(hexa).srgb_to_linear()
		var mayor := maxf(c.r, maxf(c.g, c.b))
		if mayor > 0.01:
			return Vector3(c.r, c.g, c.b) / mayor      # el brillo lo pone el fuego
	return Vector3.ZERO


## «..X..|.XXX.|XXXXX»: filas separadas por | ; punto o espacio = vacío.
func _dibujo(t: String) -> Array:
	var filas := t.split("|", false)
	var ancho := 0
	for f in filas:
		ancho = maxi(ancho, f.strip_edges().length())
	var lado := maxf(ancho, filas.size())
	var r := []
	if lado < 2.0:
		return r
	for y in filas.size():
		var f := filas[y].strip_edges()
		for x in f.length():
			if f[x] in [".", " ", "-", "_"]:
				continue
			var c: Vector3 = LETRAS.get(f[x], Vector3.ZERO)
			r.append([Vector2(x - (ancho - 1) * 0.5, (filas.size() - 1) * 0.5 - y) / (lado * 0.5), c])
	return r if r.size() >= 3 and r.size() <= 500 else []


## Fechas «12-20» (cada año) o «2026-12-20».
func _en_temporada(desde: String, hasta: String) -> bool:
	if desde == "" and hasta == "":
		return true
	var hoy := Time.get_date_string_from_system()
	var anual := desde.length() <= 5 and hasta.length() <= 5
	var h := hoy.substr(5) if anual else hoy
	var a := desde if desde != "" else ("01-01" if anual else "0000-01-01")
	var b := hasta if hasta != "" else ("12-31" if anual else "9999-12-31")
	return (h >= a and h <= b) if a <= b else (h >= a or h <= b)


func _acto(nombre: String, t: String) -> void:
	var pasos := []
	for trozo in t.replace("\n", ";").split(";", false):
		var c := trozo.split(",")
		if c.size() < 2:
			continue
		var que := _buscar(Tipos.TIPOS, c[1])
		if que == "" or not c[0].strip_edges().is_valid_float():
			errores.append(tr("Espectáculo %s: revisa «%s»") % [nombre, trozo.strip_edges()])
			continue
		var num := func(i: int, por: float, a: float, b: float) -> float:
			return clampf(float(c[i]), a, b) if c.size() > i and c[i].strip_edges().is_valid_float() else por
		pasos.append([num.call(0, 0.0, 0.0, 60.0), que, num.call(2, 0.0, -1.2, 1.2), num.call(3, 200.0, 60.0, 260.0), num.call(4, 1.0, 0.3, 1.5)])
		if pasos.size() >= 40:
			break
	if not pasos.is_empty() and actos.size() < 30:
		actos.append(pasos)


## Enlace de descarga si en Firestore hay una versión mayor que la instalada.
func version_nueva() -> String:
	var enlace := str(config.get("enlace", ""))
	if not enlace.begins_with("https://"):
		return ""
	return enlace if _comparar(str(config.get("version", "")), mi_version()) > 0 else ""
