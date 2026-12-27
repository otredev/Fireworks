extends Node
## Cámara del teléfono como fondo: permisos, formato, orientación y giroscopio.

signal estado(texto: String)   # "" cuando todo va bien

const PERMISO := "android.permission.CAMERA"

var material: ShaderMaterial
var giro_extra := 0            # corrección manual, en grados
var activa := false
var feed: CameraFeed
var _tex_y: CameraTexture
var _tex_uv: CameraTexture
var _espera := 0.0


static func disponible() -> bool:
	return OS.get_name() in ["Android", "iOS", "macOS", "Linux"]


func _ready() -> void:
	get_tree().on_request_permissions_result.connect(_permiso)


func encender() -> void:
	activa = true
	material.set_shader_parameter("cam_tipo", 0)
	if OS.get_name() == "Android" and not PERMISO in OS.get_granted_permissions():
		estado.emit("Permite el uso de la cámara para ver los fuegos sobre el cielo real.")
		OS.request_permission(PERMISO)
		return
	_abrir()


func apagar() -> void:
	activa = false
	if feed != null:
		feed.feed_is_active = false
		feed = null
	if OS.get_name() == "Android" and CameraServer.monitoring_feeds:
		CameraServer.monitoring_feeds = false


func _permiso(permiso: String, dado: bool) -> void:
	if not activa or not permiso.ends_with("CAMERA"):
		return
	if dado:
		_abrir()
	else:
		estado.emit("Sin permiso de cámara. Actívalo en los ajustes del teléfono, en los permisos de esta app.")


func _abrir() -> void:
	if feed != null:
		return
	CameraServer.monitoring_feeds = true
	for f in CameraServer.feeds():
		if feed == null or (f.get_position() == CameraFeed.FEED_BACK and feed.get_position() != CameraFeed.FEED_BACK):
			feed = f
	if feed == null:
		if _espera <= 0.0:
			_espera = 3.0          # algunos sistemas tardan en enumerar las cámaras
		return
	_espera = 0.0
	# 1280x720 da buena imagen sin calentar el teléfono.
	var mejor := -1
	var nota := INF
	var formatos := feed.formats
	for i in formatos.size():
		var w: float = formatos[i].width
		var h: float = formatos[i].height
		var x := absf(w * h - 1280.0 * 720.0) / 1e6 + absf(w / h - 16.0 / 9.0) * 0.6
		if not "420" in str(formatos[i].format) and OS.get_name() == "Android":
			x += 10.0
		if x < nota:
			nota = x
			mejor = i
	if mejor >= 0:
		feed.set_format(mejor, {})
	feed.feed_is_active = true
	if not feed.feed_is_active:
		feed = null
		estado.emit("No se pudo abrir la cámara. Cierra otras apps que la estén usando y vuelve a elegirla.")
		return
	_tex_y = CameraTexture.new()
	_tex_y.camera_feed_id = feed.get_id()
	_tex_y.which_feed = CameraServer.FEED_Y_IMAGE
	_tex_uv = CameraTexture.new()
	_tex_uv.camera_feed_id = feed.get_id()
	_tex_uv.which_feed = CameraServer.FEED_CBCR_IMAGE
	material.set_shader_parameter("cam_y", _tex_y)
	material.set_shader_parameter("cam_uv", _tex_uv)
	estado.emit("")


func _process(delta: float) -> void:
	if not activa:
		return
	if feed == null:
		if _espera > 0.0:
			_espera -= delta
			if CameraServer.get_feed_count() > 0:
				_abrir()
			elif _espera <= 0.0:
				estado.emit("No se encontró ninguna cámara.")
		return
	var tipo := 0
	match feed.get_datatype():
		CameraFeed.FEED_RGB: tipo = 1
		CameraFeed.FEED_YCBCR_SEP: tipo = 2
	var tam := _tex_y.get_size()
	material.set_shader_parameter("cam_tipo", tipo if tam.y > 0.0 else 0)
	if tam.y > 0.0:
		material.set_shader_parameter("cam_aspecto", tam.x / tam.y)
	var giro := rad_to_deg(feed.feed_transform.get_rotation()) if OS.get_name() == "Android" else 0.0
	material.set_shader_parameter("cam_giro", giro + giro_extra)


## Cuánto se desplaza el cielo en pantalla (en alturas) al girar el teléfono.
func desplazamiento(delta: float) -> Vector2:
	var g := Input.get_gyroscope()
	return Vector2(g.y, g.x) * delta * 1.07
