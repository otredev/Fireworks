extends RefCounted
## Idiomas de la app. Los textos se escriben en español en el código y aquí está su traducción.
## Godot traduce solo los textos de botones y etiquetas; los que llevan datos dentro usan tr().
## Para añadir otro idioma: copia EN, tradúcelo y regístralo en iniciar().

const OPCIONES := ["auto", "es", "en"]
const NOMBRES := ["Automático", "Español", "English"]

const EN := {
	# Menú
	"Fuegos": "Fireworks", "Fondo": "Background", "Ajustes": "Settings", "Idioma": "Language", "Automático": "Automatic",
	"Buscar: corazón, oro, lluvia…": "Search: heart, gold, rain…",
	"Al azar": "Random", "Al azar de favoritos": "Random favorites", "Favoritos": "Favorites",
	"Al azar de favoritos: marca alguno con la estrella": "Random favorites: mark some with the star",
	"Quitar de favoritos": "Remove from favorites", "Añadir a favoritos": "Add to favorites",
	"Ningún fuego coincide con «%s». Prueba con una forma o un color, como «oro» o «esfera».": "No fireworks match “%s”. Try a shape or a color, like “gold” or “sphere”.",
	"Pausar el espectáculo": "Pause the show", "Iniciar el espectáculo": "Start the show",
	"Fuego nuevo: ": "New firework: ", "Fuegos nuevos: ": "New fireworks: ",
	"Toca el cielo para lanzar. En el menú eliges el tipo de fuego y el fondo.": "Tap the sky to launch. Choose the firework and the background in the menu.",
	# Fondos
	"Cielo estrellado": "Starry sky", "Lago": "Lake", "Ciudad": "City", "Mi imagen": "My image", "Cámara": "Camera",
	"Cámara (solo en el móvil)": "Camera (mobile only)", "Brillo del fondo": "Background brightness", "Cambiar imagen": "Change image",
	"Fijar los fuegos al cielo": "Keep fireworks fixed in the sky", "Girar imagen 90°": "Rotate image 90°",
	"Elige una imagen de fondo": "Choose a background image", "Imágenes": "Images",
	"No se pudo abrir esa imagen. Usa un archivo PNG, JPG o WebP.": "That image could not be opened. Use a PNG, JPG or WebP file.",
	# Ajustes
	"Hay una versión nueva: descargar": "New version available: download",
	"Ocultar controles para grabar": "Hide controls for recording",
	"Vuelven con el botón Atrás o dejando tres dedos en la pantalla un segundo.": "Bring them back with the Back button, or hold three fingers on the screen for a second.",
	"Vuelven con la tecla H.": "Press H to bring them back.",
	"Controles ocultos. Vuelven con Atrás o con tres dedos un segundo.": "Controls hidden. Press Back or hold three fingers for a second to show them.",
	"Controles ocultos. Vuelven con la tecla H.": "Controls hidden. Press H to show them.",
	"Sonido": "Sound", "Lanzar con cohetes": "Launch with rockets", "Cámara lenta": "Slow motion", "Mostrar FPS": "Show FPS",
	"Estilo de imagen": "Image style", "Natural": "Natural", "Cine": "Cinema", "Realista": "Realistic",
	"Calidad": "Quality", "Baja": "Low", "Media": "Medium", "Alta": "High",
	# Cámara
	"Permite el uso de la cámara para ver los fuegos sobre el cielo real.": "Allow camera access to see the fireworks over the real sky.",
	"Sin permiso de cámara. Actívalo en los ajustes del teléfono, en los permisos de esta app.": "No camera permission. Turn it on in your phone settings, under this app's permissions.",
	"No se pudo abrir la cámara. Cierra otras apps que la estén usando y vuelve a elegirla.": "The camera could not be opened. Close other apps that are using it and select it again.",
	"No se encontró ninguna cámara.": "No camera was found.",
	# En línea
	"Fuegos en línea": "Online fireworks", "Buscar fuegos nuevos": "Check for new fireworks",
	"Aún no se han buscado fuegos en línea.": "Online fireworks have not been checked yet.",
	"Buscando fuegos nuevos…": "Checking for new fireworks…",
	"No se pudo conectar. Se usan los últimos fuegos guardados.": "Could not connect. Using the last saved fireworks.",
	"Sin conexión. Se usan los últimos fuegos guardados.": "No connection. Using the last saved fireworks.",
	"Firestore no permite leer: revisa que las reglas estén publicadas.": "Firestore denied access: check that the rules are published.",
	"Firestore aún no tiene la base de datos creada.": "The Firestore database has not been created yet.",
	"Firestore respondió con el error %d. Se usan los últimos fuegos guardados.": "Firestore returned error %d. Using the last saved fireworks.",
	"La respuesta de Firestore no se entiende. Se usan los últimos fuegos guardados.": "The Firestore response could not be read. Using the last saved fireworks.",
	"No hay fuegos en línea todavía.": "No online fireworks yet.", "1 fuego en línea.": "1 online firework.", "%d fuegos en línea.": "%d online fireworks.",
	"Por corregir:": "To fix:",
	"Hay más de 80 fuegos: se ignoran los últimos": "There are more than 80 fireworks: the last ones are ignored",
	"«%s»: el nombre debe tener entre 1 y 24 letras": "“%s”: the name must have 1 to 24 characters",
	"%s: está vacío": "%s: is empty", "%s: no existe la base «%s»": "%s: there is no base “%s”",
	"«%s» debe ser un número": "“%s” must be a number", "color «%s» desconocido": "unknown color “%s”",
	"«explota» solo sirve con base: Vela romana": "“explota” only works with base: Vela romana",
	"«explota» necesita un fuego que estalle en el aire, no «%s»": "“explota” needs a firework that bursts in the air, not “%s”",
	"el dibujo necesita entre 3 y 500 puntos": "the drawing needs 3 to 500 dots", "no conozco «%s»": "unknown option “%s”",
	"%s: al efecto le falta una parte. Copia el texto completo": "%s: part of the effect is missing. Copy the full text",
	"%s: actualiza la app a la versión %s para verlo": "%s: update the app to version %s to see it",
	"%s: el código del efecto no funciona. Cópialo de nuevo completo": "%s: the effect code does not work. Copy the full text again",
	"Espectáculo %s: revisa «%s»": "Show %s: check “%s”",
	# Secciones
	"Flores": "Flowers", "Dorados": "Golden", "Figuras": "Shapes", "Efectos": "Effects", "Desde el suelo": "From the ground",
	"Nuevos": "New", "De mano": "Handheld", "Navidad": "Christmas",
	# Fuegos
	"Peonía": "Peony", "Crisantemo": "Chrysan\u00ADthemum", "Dalia": "Dahlia", "Fantasma": "Ghost", "Saturno": "Saturn",
	"Sauce": "Willow", "Palmera": "Palm", "Kamuro": "Kamuro", "Cola de caballo": "Horsetail", "Araña": "Spider",
	"Corazón": "Heart", "Estrella": "Star", "Carita feliz": "Smiley", "Mariposa": "Butterfly", "Anillo": "Ring", "Espiral": "Spiral",
	"Crepitante": "Crackle", "Crucetas": "Crossette", "Abejas": "Bees", "Estrobo": "Strobe", "Medusa": "Jellyfish",
	"Volcán": "Volcano", "Vela romana": "Roman candle", "Vela explosiva": "Exploding candle", "Chispita de mano": "Sparkler",
	"Árbol": "Tree", "Rosa gigante": "Giant pink", "Vela dorada": "Golden candle",
	# Palabras del buscador (la clave es el texto «busca» de cada fuego en tipos.gd)
	"esfera bola clasico": "sphere ball classic", "esfera estela rayos": "sphere trail rays", "petalos grande esfera": "petals big sphere",
	"cambia color barrido ola": "color change sweep wave", "planeta anillo esfera": "planet ring sphere",
	"oro lluvia cae willow": "gold rain falling", "oro ramas arbol": "gold branches tree", "oro corona brocado parpadeo": "gold crown brocade twinkle",
	"oro cae lluvia": "gold falling rain", "patas rapido lineas": "legs fast lines", "amor san valentin": "love valentine",
	"cinco puntas navidad": "five points christmas", "sonrisa cara emoji": "smile face happy emoji", "alas insecto animal": "wings insect animal",
	"circulo aro": "circle hoop", "galaxia remolino caracol": "galaxy swirl snail", "chispas crackle truenos": "sparks popping thunder",
	"cruz divide crossette": "cross split", "enjambre peces nadan zumban": "swarm fish swimming buzz", "parpadeo destellos blanco": "blink flash white",
	"mar tentaculos animal": "sea tentacles animal", "fuente chorro": "fountain jet", "bolas disparos candela": "balls shots",
	"bengala estrellita luces dedo": "hand light finger",
}

static var _en: Translation


static func iniciar(opcion: String) -> void:
	if _en == null:
		_en = Translation.new()
		_en.locale = "en"
		for k in EN:
			_en.add_message(k, EN[k])
		TranslationServer.add_translation(_en)
	poner(opcion)


static func poner(opcion: String) -> void:
	var cual := opcion
	if not cual in ["es", "en"]:
		cual = "es" if OS.get_locale_language() in ["es", "ca", "gl", "eu"] else "en"
	TranslationServer.set_locale(cual)


## Nombre en inglés de algo que llega de Firestore.
static func anotar(texto: String, en_ingles: String) -> void:
	if _en != null and en_ingles.strip_edges() != "":
		_en.add_message(texto, en_ingles.strip_edges())
