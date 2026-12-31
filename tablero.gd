extends Node2D
var btn_vista: Button
var mostrando_vista = false
var tween_vista: Tween
var icono_sonido: Control

const NIVELES_POR_PAGINA = 8
var grid_size = 3
var pagina_actual = 0
const BOARD_PX_MAX = 480.0
var BOARD_PX = BOARD_PX_MAX
const MARCO_PADDING = 9.0
const TITULO_NIVEL_ALTO = 44.0
const TITULO_NIVEL_GAP = 10.0
const BOTON_SIG_ALTO = 52.0
const BOTON_SIG_GAP = 12.0
const BOTON_SIG_EXTRA = 10.0
const MARGEN_VERTICAL_MIN = 20.0
const RUTA_GUARDADO = "user://progreso.cfg"
const NOMBRE_JUEGO = "PUZZLE COSMOPOP"
const RUTA_CURSOR = "res://img/cursor-48.png"
const CURSOR_HOTSPOT = Vector2(3, 2)

# Encuadre de miniaturas en la galería por número de imagen (1..16).
# Niveles 1-16 (3x3) y 17-32 (4x4) comparten el mismo encuadre.
const ENFOQUE_TARJETA_DEFAULT = {"zoom": 1.6, "centro": Vector2(0.5, 0.45)}
const ENFOQUE_TARJETAS = {
	1: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	2: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	3: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	4: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	5: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	6: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	7: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	8: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	9: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	10: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	11: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	12: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	13: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	14: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	15: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
	16: {"zoom": 1.6, "centro": Vector2(0.5, 0.45)},
}

var niveles = []
var nivel_actual = 0
var completados = {}
var idioma = "es"

const TEXTOS = {
	"es": {
		"jugar": "Jugar",
		"niveles": "Niveles",
		"elige_nivel": "Elige un nivel",
		"menu": "← Menú",
		"volver_niveles": "← Niveles",
		"revolver": "⇄ Revolver",
		"vista": "Vista previa",
		"deshacer": "↩ Deshacer",
		"movs": "Movs: %d",
		"record": "Récord: %d",
		"siguiente": "Siguiente  ➜",
		"nivel": "Nivel %d %s",
		"pagina": "Página %d / %d",
		"salir": "Salir",
	},
	"en": {
		"jugar": "Play",
		"niveles": "Levels",
		"elige_nivel": "Choose a level",
		"menu": "← Menu",
		"volver_niveles": "← Levels",
		"revolver": "⇄ Shuffle",
		"vista": "Preview",
		"deshacer": "↩ Undo",
		"movs": "Moves: %d",
		"record": "Best: %d",
		"siguiente": "Next  ➜",
		"nivel": "Level %d %s",
		"pagina": "Page %d / %d",
		"salir": "Quit",
	}
}

var estado = "MENU" # MENU, NIVELES, JUEGO
var pantalla = Vector2.ZERO
var board_offset = Vector2.ZERO
var tile_px = BOARD_PX / 3.0

var grid = {}
var empty_pos = Vector2i(2, 2)
var last_tile: Sprite2D
var imagen_completa: Sprite2D
var sonido_activo = true
var won = false
var mejores_movs = {}
var movimientos = 0
var historial_movs: Array[Vector2i] = []
var arrastrando_mouse = false

var fuente_principal: Font
var tiempo_anim = 0.0
var titulo_base_y = 0.0
var burbujas = []
var estrellitas = []
var estrellitas_galeria_base = []
var estrellitas_niveles = []

var capa_menu: Control
var capa_niveles: Control
var capa_juego: Node2D
var fondo_juego: TextureRect

var contenedor_titulo: Control
var decoracion_titulo: Control
var letras_titulo = []
var titulo_nivel: Label
var btn_jugar: Button
var btn_niveles_menu: Button
var btn_es: Button
var btn_en: Button
var btn_salir: Button
var btn_volver_niveles: Button
var btn_revolver: Button
var btn_deshacer: Button
var lbl_movimientos: Label
var boton_siguiente: Button
var boton_sonido: Button

func t(clave: String) -> String:
	return TEXTOS[idioma][clave]

func _ready():
	configurar_cursor()
	cargar_progreso()
	construir_niveles()
	preparar_fuente()
	pantalla = get_viewport_rect().size
	var bloque_fijo = TITULO_NIVEL_ALTO + TITULO_NIVEL_GAP + MARCO_PADDING * 2.0 + BOTON_SIG_GAP + BOTON_SIG_ALTO + BOTON_SIG_EXTRA
	BOARD_PX = min(BOARD_PX_MAX, floor(pantalla.y - MARGEN_VERTICAL_MIN * 2.0 - bloque_fijo))
	tile_px = BOARD_PX / float(grid_size)
	var alto_total = bloque_fijo + BOARD_PX
	var inicio_y = (pantalla.y - alto_total) / 2.0
	board_offset = Vector2(
		(pantalla.x - BOARD_PX) / 2.0,
		inicio_y + TITULO_NIVEL_ALTO + TITULO_NIVEL_GAP + MARCO_PADDING
	)
	crear_menu()
	crear_selector_niveles()
	crear_capa_juego()
	crear_boton_sonido()
	actualizar_textos()
	mostrar_menu()

func configurar_cursor():
	if not ResourceLoader.exists(RUTA_CURSOR):
		return
	var tex = load(RUTA_CURSOR)
	if tex == null:
		return
	for shape in [
		Input.CURSOR_ARROW,
		Input.CURSOR_POINTING_HAND,
		Input.CURSOR_MOVE,
		Input.CURSOR_DRAG,
		Input.CURSOR_CAN_DROP,
	]:
		Input.set_custom_mouse_cursor(tex, shape, CURSOR_HOTSPOT)

func buscar_imagen(num: int) -> String:
	for ext in ["jpeg", "jpg", "png"]:
		var ruta = "res://img/img%d.%s" % [num, ext]
		if ResourceLoader.exists(ruta):
			return ruta
	return "res://img/img%d.jpeg" % num

func construir_niveles():
	niveles.clear()
	# Niveles 1 al 16: modo 3x3
	for i in range(1, 17):
		niveles.append({"img": buscar_imagen(i), "img_num": i, "grid": 3})
	# Niveles 17 al 32: mismas 16 imágenes en modo 4x4
	for i in range(1, 17):
		niveles.append({"img": buscar_imagen(i), "img_num": i, "grid": 4})

func animar_estrellitas(lista: Array):
	for s in lista:
		var nodo: Node2D = s["nodo"]
		if not is_instance_valid(nodo):
			continue
		nodo.modulate.a = 1.0
		if s["tipo"] == "punto":
			var esc_fija: float = s["escala"]
			nodo.scale = Vector2(esc_fija, esc_fija)
		else:
			var esc = s["escala"] * (1.0 + 0.14 * sin(tiempo_anim * s["vel"] + s["fase"]))
			nodo.scale = Vector2(esc, esc)

func _process(delta):
	tiempo_anim += delta
	if capa_menu != null and capa_menu.visible:
		# Título flotando suavemente con ola por letra
		if contenedor_titulo != null:
			contenedor_titulo.position.y = titulo_base_y + sin(tiempo_anim * 1.4) * 3.0
		for l in letras_titulo:
			var nodo: Control = l["nodo"]
			nodo.position.y = l["base_y"] + sin(tiempo_anim * 2.4 + l["fase"]) * 5.0
		if decoracion_titulo != null:
			decoracion_titulo.queue_redraw()

		# Burbujas subiendo y balanceándose
		for b in burbujas:
			var nodo: Panel = b["nodo"]
			nodo.position.y -= b["vel"] * delta
			nodo.position.x = b["base_x"] + sin(tiempo_anim * b["sway"] + b["fase"]) * b["amp"]
			if nodo.position.y < -nodo.size.y - 12.0:
				nodo.position.y = pantalla.y + randf_range(10.0, 60.0)
				b["base_x"] = randf_range(20.0, pantalla.x - nodo.size.x - 20.0)

		# Estrellitas titilando
		animar_estrellitas(estrellitas)
	elif capa_niveles != null and capa_niveles.visible:
		animar_estrellitas(estrellitas_niveles)

# --- FUENTE ---
func preparar_fuente():
	if ResourceLoader.exists("res://fuente.ttf"):
		var f = load("res://fuente.ttf") as FontFile
		if f != null:
			var fv = FontVariation.new()
			fv.base_font = f
			fv.fallbacks = [ThemeDB.fallback_font]
			fuente_principal = fv
			return

	var sf = SystemFont.new()
	sf.font_names = PackedStringArray([
		"Fredoka", "Nunito", "Quicksand", "Comfortaa",
		"Arial Rounded MT Bold", "Trebuchet MS", "Segoe UI"
	])
	sf.font_weight = 700
	sf.fallbacks = [ThemeDB.fallback_font]

	var fv_sys = FontVariation.new()
	fv_sys.base_font = sf
	fv_sys.variation_embolden = 0.16
	fv_sys.fallbacks = [ThemeDB.fallback_font]
	fuente_principal = fv_sys

# --- FONDOS Y ESTILO BURBUJA ---
func crear_fondo_degradado(padre: Control):
	var fondo = ColorRect.new()
	fondo.size = pantalla
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader = Shader.new()
	shader.code = """
	shader_type canvas_item;
	void fragment() {
		vec2 uv = UV;
		vec3 top_col = vec3(0.18, 0.11, 0.34);
		vec3 mid_col = vec3(0.36, 0.20, 0.52);
		vec3 bot_col = vec3(0.58, 0.33, 0.60);
		vec3 col = mix(top_col, mid_col, smoothstep(0.0, 0.55, uv.y));
		col = mix(col, bot_col, smoothstep(0.45, 1.0, uv.y));
		float d = distance(uv, vec2(0.5, 0.36));
		col += vec3(0.18, 0.10, 0.22) * smoothstep(0.65, 0.0, d);
		COLOR = vec4(col, 1.0);
	}
	"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	fondo.material = mat
	padre.add_child(fondo)

func cerrar_poligono(pts: PackedVector2Array) -> PackedVector2Array:
	var cerrado = PackedVector2Array(pts)
	if pts.size() > 0:
		cerrado.append(pts[0])
	return cerrado

func crear_poligono_estrella5(radio_ext: float, radio_int: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(10):
		var ang = -PI / 2.0 + float(i) * PI / 5.0
		var r = radio_ext if i % 2 == 0 else radio_int
		pts.append(Vector2(cos(ang) * r, sin(ang) * r))
	return pts

func _dibujar_estrellita_vector(nodo: Node2D, tipo: String, radio: float, col: Color):
	if tipo == "estrella4":
		var pts = crear_poligono_estrella(radio, radio * 0.34)
		nodo.draw_colored_polygon(pts, col)
		nodo.draw_polyline(cerrar_poligono(pts), col, 1.0, true)
	elif tipo == "destello4":
		var pts = crear_poligono_estrella(radio, radio * 0.32)
		nodo.draw_polyline(cerrar_poligono(pts), col, 1.6, true)
	elif tipo == "estrella5":
		var pts = crear_poligono_estrella5(radio, radio * 0.44)
		nodo.draw_colored_polygon(pts, col)
		nodo.draw_polyline(cerrar_poligono(pts), col, 1.0, true)
	else:
		var r_pto = maxf(2.2, radio * 0.34)
		var pts = PackedVector2Array()
		for i in range(20):
			var ang = TAU * float(i) / 20.0
			pts.append(Vector2(cos(ang) * r_pto, sin(ang) * r_pto))
		nodo.draw_colored_polygon(pts, col)
		nodo.draw_polyline(cerrar_poligono(pts), col, 1.0, true)

func crear_nodo_estrellita(padre: Node, tipo: String, pos: Vector2, radio: float, col: Color) -> Node2D:
	var nodo = Node2D.new()
	nodo.position = pos
	nodo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	nodo.draw.connect(_dibujar_estrellita_vector.bind(nodo, tipo, radio, col))
	padre.add_child(nodo)
	return nodo

func crear_decoracion_menu(padre: Control):
	var colores_burbuja = [
		Color(1.0, 0.78, 0.90, 0.18),
		Color(0.65, 0.95, 1.0, 0.16),
		Color(0.84, 0.70, 1.0, 0.18),
		Color(1.0, 0.94, 0.65, 0.15)
	]

	# Burbujas flotantes con brillo
	burbujas.clear()
	for i in range(16):
		var tam = randf_range(26.0, 74.0)
		var burbuja = Panel.new()
		burbuja.size = Vector2(tam, tam)
		burbuja.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bx = randf_range(10.0, pantalla.x - tam - 10.0)
		burbuja.position = Vector2(bx, randf_range(0.0, pantalla.y))

		var st = StyleBoxFlat.new()
		st.bg_color = colores_burbuja[i % colores_burbuja.size()]
		st.set_corner_radius_all(int(tam / 2.0))
		st.border_width_left = 2
		st.border_width_right = 2
		st.border_width_top = 2
		st.border_width_bottom = 2
		st.border_color = Color(1.0, 1.0, 1.0, 0.32)
		burbuja.add_theme_stylebox_override("panel", st)

		# Reflejo brillante dentro de cada burbuja
		var brillo = Panel.new()
		brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bt = max(6.0, tam * 0.24)
		brillo.size = Vector2(bt, bt * 0.65)
		brillo.position = Vector2(tam * 0.22, tam * 0.18)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 1.0, 1.0, 0.55)
		sb.set_corner_radius_all(int(bt))
		brillo.add_theme_stylebox_override("panel", sb)
		burbuja.add_child(brillo)

		padre.add_child(burbuja)
		burbujas.append({
			"nodo": burbuja,
			"base_x": bx,
			"vel": randf_range(16.0, 38.0),
			"sway": randf_range(0.8, 1.8),
			"amp": randf_range(8.0, 22.0),
			"fase": randf_range(0.0, TAU)
		})

	# Estrellitas base independientes para la galería de niveles (sin alterar Niveles)
	var tipos = ["estrella4", "destello4", "estrella5", "punto"]
	var colores_estrella = [
		Color("#fff0a6"), Color("#ffb4d8"), Color("#a6f3fe"), Color("#ffffff"), Color("#e0c4ff")
	]
	estrellitas_galeria_base.clear()
	for i in range(26):
		estrellitas_galeria_base.append({
			"tipo": tipos[i % tipos.size()],
			"pos": Vector2(
				randf_range(36.0, pantalla.x - 36.0),
				randf_range(36.0, pantalla.y - 36.0)
			),
			"radio": randf_range(7.5, 13.5),
			"color": colores_estrella[i % colores_estrella.size()],
			"vel": randf_range(1.2, 2.0),
			"fase": randf_range(0.0, TAU),
			"escala": randf_range(0.85, 1.15)
		})

	# Estrellitas y destellos vectoriales del menú repartidos en grilla pareja (7x4)
	estrellitas.clear()
	var cx = pantalla.x / 2.0
	var tit_y = pantalla.y * 0.075
	var margen_ui = 22.0
	var zonas_excluidas_menu = [
		# Pastilla PUZZLE y estrellas superiores del logo
		Rect2(cx - 280.0, tit_y + 12.0, 560.0, 56.0).grow(margen_ui),
		# COSMOPOP + anillo orbital + estrellas laterales del logo
		Rect2(cx - 356.0, tit_y + 62.0, 712.0, 128.0).grow(margen_ui),
		# Botones Jugar, Niveles y selector de idioma
		Rect2((pantalla.x - 240.0) / 2.0, pantalla.y * 0.44, 240.0, 62.0).grow(margen_ui),
		Rect2((pantalla.x - 240.0) / 2.0, pantalla.y * 0.56, 240.0, 62.0).grow(margen_ui),
		Rect2((pantalla.x - 240.0) / 2.0, pantalla.y * 0.70, 240.0, 46.0).grow(margen_ui),
		# Botón Salir (esquina inferior derecha)
		Rect2(pantalla.x - 114.0 - 24.0, pantalla.y - 46.0 - 24.0, 114.0, 46.0).grow(margen_ui),
		# Botón de sonido (esquina superior derecha)
		Rect2(pantalla.x - 74.0, 20.0, 54.0, 50.0).grow(margen_ui),
	]

	var rng = RandomNumberGenerator.new()
	rng.seed = 20260401
	var cols = 7
	var filas = 4
	var borde = 32.0
	var celda_w = (pantalla.x - borde * 2.0) / float(cols)
	var celda_h = (pantalla.y - borde * 2.0) / float(filas)
	var pad_celda = 16.0
	var dist_min = 100.0
	var posiciones_menu: Array[Vector2] = []

	for fila in range(filas):
		for col in range(cols):
			var x0 = borde + float(col) * celda_w + pad_celda
			var x1 = borde + float(col + 1) * celda_w - pad_celda
			var y0 = borde + float(fila) * celda_h + pad_celda
			var y1 = borde + float(fila + 1) * celda_h - pad_celda
			var tipo = tipos[(col + fila * 2) % tipos.size()]
			var col_est = colores_estrella[(col * 2 + fila * 3) % colores_estrella.size()]
			var radio = rng.randf_range(8.0, 13.0)
			var tam_est = Vector2(radio * 2.4, radio * 2.4)

			var elegida = Vector2(-1.0, -1.0)
			for intento in range(14):
				var cand: Vector2
				if intento < 4:
					# Primeros intentos cerca del centro de la celda con ligero desplazamiento
					var mid_x = (x0 + x1) * 0.5
					var mid_y = (y0 + y1) * 0.5
					cand = Vector2(
						mid_x + rng.randf_range(-(x1 - x0) * 0.3, (x1 - x0) * 0.3),
						mid_y + rng.randf_range(-(y1 - y0) * 0.3, (y1 - y0) * 0.3)
					)
				else:
					# Si la celda roza el logo o un botón, busca en su espacio libre
					cand = Vector2(rng.randf_range(x0, x1), rng.randf_range(y0, y1))

				if punto_en_zonas_excluidas(cand, tam_est, zonas_excluidas_menu):
					continue
				var cerca = false
				for p in posiciones_menu:
					if p.distance_to(cand) < dist_min:
						cerca = true
						break
				if not cerca:
					elegida = cand
					break

			if elegida.x >= 0.0:
				var nodo = crear_nodo_estrellita(padre, tipo, elegida, radio, col_est)
				posiciones_menu.append(elegida)
				estrellitas.append({
					"nodo": nodo,
					"tipo": tipo,
					"pos": elegida,
					"radio": radio,
					"color": col_est,
					"vel": rng.randf_range(1.2, 2.0),
					"fase": rng.randf_range(0.0, TAU),
					"escala": rng.randf_range(0.88, 1.14)
				})

func aplicar_estilo_pastel(btn: Button, color_normal: String, color_hover: String, color_borde: String, radio: int = 24):
	btn.add_theme_font_override("font", fuente_principal)
	btn.add_theme_color_override("font_color", Color("#4a224d"))
	btn.add_theme_color_override("font_hover_color", Color("#4a224d"))
	btn.add_theme_color_override("font_pressed_color", Color("#4a224d"))
	btn.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.55))
	btn.add_theme_constant_override("outline_size", 2)

	var col_norm = Color(color_normal)

	var normal = StyleBoxFlat.new()
	normal.bg_color = col_norm
	normal.set_corner_radius_all(radio)
	normal.border_width_left = 3
	normal.border_width_right = 3
	normal.border_width_top = 3
	normal.border_width_bottom = 6
	normal.border_color = Color(color_borde)
	normal.shadow_color = Color(0.14, 0.06, 0.24, 0.32)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 4)
	normal.content_margin_top = 0
	normal.content_margin_bottom = 2

	var hover = normal.duplicate()
	hover.bg_color = Color(color_hover)
	hover.shadow_size = 10
	hover.shadow_offset = Vector2(0, 5)

	var pressed = normal.duplicate()
	pressed.bg_color = col_norm.darkened(0.06)
	pressed.border_width_top = 5
	pressed.border_width_bottom = 3
	pressed.content_margin_top = 2
	pressed.content_margin_bottom = 0
	pressed.shadow_size = 4
	pressed.shadow_offset = Vector2(0, 2)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	# Borde interior superior sutil siguiendo la curva del botón (sin barra rígida)
	var brillo = btn.get_node_or_null("brillo_sutil") as Panel
	if brillo == null:
		brillo = Panel.new()
		brillo.name = "brillo_sutil"
		brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(brillo)
	brillo.position = Vector2(3, 3)
	brillo.size = Vector2(maxf(0.0, btn.size.x - 6.0), maxf(0.0, btn.size.y - 9.0))
	var st_brillo = StyleBoxFlat.new()
	st_brillo.bg_color = Color(0, 0, 0, 0)
	st_brillo.border_width_top = 2
	var radio_int = maxi(0, radio - 3)
	st_brillo.corner_radius_top_left = radio_int
	st_brillo.corner_radius_top_right = radio_int
	var alpha_brillo = 0.30 if col_norm.get_luminance() > 0.45 else 0.06
	st_brillo.border_color = Color(1.0, 1.0, 1.0, alpha_brillo)
	brillo.add_theme_stylebox_override("panel", st_brillo)

func agregar_brillo_burbuja(_btn: Button):
	pass

func agregar_efecto_pop(btn: Button):
	btn.pivot_offset = btn.size / 2.0
	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size / 2.0
		create_tween().tween_property(btn, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		create_tween().tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(tocar_sonido_clic)

# --- IDIOMA ---
func cambiar_idioma(nuevo: String):
	idioma = nuevo
	guardar_progreso()
	actualizar_textos()

func actualizar_textos():
	btn_jugar.text = t("jugar")
	btn_niveles_menu.text = t("niveles")
	btn_volver_niveles.text = t("volver_niveles")
	btn_revolver.text = t("revolver")
	btn_vista.text = t("vista")
	btn_deshacer.text = t("deshacer")
	boton_siguiente.text = t("siguiente")
	btn_salir.text = t("salir")
	actualizar_titulo_nivel()
	actualizar_ui_movimientos()

	if idioma == "es":
		aplicar_estilo_pastel(btn_es, "#fff0a6", "#fff7cc", "#e0cf7a", 22)
		aplicar_estilo_pastel(btn_en, "#534173", "#645089", "#3a2b56", 22)
		btn_en.add_theme_color_override("font_color", Color("#f2eaff"))
		btn_en.add_theme_color_override("font_hover_color", Color("#ffffff"))
		btn_en.add_theme_color_override("font_pressed_color", Color("#e6d8ff"))
		btn_en.add_theme_constant_override("outline_size", 0)
	else:
		aplicar_estilo_pastel(btn_en, "#fff0a6", "#fff7cc", "#e0cf7a", 22)
		aplicar_estilo_pastel(btn_es, "#534173", "#645089", "#3a2b56", 22)
		btn_es.add_theme_color_override("font_color", Color("#f2eaff"))
		btn_es.add_theme_color_override("font_hover_color", Color("#ffffff"))
		btn_es.add_theme_color_override("font_pressed_color", Color("#e6d8ff"))
		btn_es.add_theme_constant_override("outline_size", 0)

func _dibujar_decoracion_titulo():
	var cx = pantalla.x / 2.0
	var cy = 124.0
	var rx = 345.0
	var ry = 48.0
	var inclinacion = -0.105
	var cos_a = cos(inclinacion)
	var sin_a = sin(inclinacion)

	# Anillo orbital pastel inclinado pasando por detrás de COSMOPOP
	var puntos = PackedVector2Array()
	var segs = 72
	for i in range(segs + 1):
		var ang = TAU * float(i) / float(segs)
		var lx = cos(ang) * rx
		var ly = sin(ang) * ry
		puntos.append(Vector2(
			cx + lx * cos_a - ly * sin_a,
			cy + lx * sin_a + ly * cos_a
		))
	decoracion_titulo.draw_polyline(puntos, Color(1.0, 0.96, 0.985, 0.14), 7.5, true)
	decoracion_titulo.draw_polyline(puntos, Color(0.92, 0.80, 1.0, 0.30), 2.8, true)

	# 5 estrellitas de 4 puntas alrededor con respiración suave
	var estrellas_cfg = [
		{"pos": Vector2(cx - 338.0, 96.0), "r": 12.0, "col": Color("#fff0a6"), "vel": 1.4, "fase": 0.2},
		{"pos": Vector2(cx - 260.0, 42.0), "r": 8.5, "col": Color("#a6f3fe"), "vel": 1.8, "fase": 1.6},
		{"pos": Vector2(cx + 268.0, 46.0), "r": 11.0, "col": Color("#fff0a6"), "vel": 1.55, "fase": 3.0},
		{"pos": Vector2(cx + 344.0, 140.0), "r": 12.5, "col": Color("#a6f3fe"), "vel": 1.3, "fase": 4.4},
		{"pos": Vector2(cx - 190.0, 178.0), "r": 9.0, "col": Color("#fff0a6"), "vel": 1.9, "fase": 5.3},
	]
	for e in estrellas_cfg:
		var pulso = 0.5 + 0.5 * sin(tiempo_anim * e["vel"] + e["fase"])
		var radio = e["r"] * lerp(0.86, 1.14, pulso)
		var col: Color = e["col"]
		col.a = 0.9
		var pts_base = crear_poligono_estrella(radio, radio * 0.34)
		var pts = PackedVector2Array()
		for p in pts_base:
			pts.append(p + e["pos"])
		decoracion_titulo.draw_colored_polygon(pts, col)
		decoracion_titulo.draw_polyline(cerrar_poligono(pts), col, 1.0, true)

func crear_titulo_menu():
	contenedor_titulo = Control.new()
	contenedor_titulo.size = Vector2(pantalla.x, 198.0)
	contenedor_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titulo_base_y = pantalla.y * 0.075
	contenedor_titulo.position = Vector2(0, titulo_base_y)
	capa_menu.add_child(contenedor_titulo)

	# Capa de decoración dibujada por código detrás del título
	decoracion_titulo = Control.new()
	decoracion_titulo.size = contenedor_titulo.size
	decoracion_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decoracion_titulo.draw.connect(_dibujar_decoracion_titulo)
	contenedor_titulo.add_child(decoracion_titulo)

	# Nivel 1 (arriba): pastilla lavanda con "PUZZLE"
	var pill = Panel.new()
	var pill_w = 186.0
	var pill_h = 38.0
	pill.size = Vector2(pill_w, pill_h)
	pill.position = Vector2((pantalla.x - pill_w) / 2.0, 14.0)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_pill = StyleBoxFlat.new()
	st_pill.bg_color = Color(0.69, 0.47, 0.82, 0.88)
	st_pill.set_corner_radius_all(19)
	st_pill.border_width_left = 2
	st_pill.border_width_right = 2
	st_pill.border_width_top = 2
	st_pill.border_width_bottom = 4
	st_pill.border_color = Color("#e5c7ff")
	st_pill.shadow_color = Color(0.23, 0.09, 0.26, 0.35)
	st_pill.shadow_size = 6
	st_pill.shadow_offset = Vector2(0, 3)
	pill.add_theme_stylebox_override("panel", st_pill)
	contenedor_titulo.add_child(pill)

	var fuente_sub: Font = fuente_principal
	if fuente_principal is FontVariation:
		var fv_sub = fuente_principal.duplicate() as FontVariation
		fv_sub.spacing_glyph = 6
		fuente_sub = fv_sub

	var lbl_puzzle = Label.new()
	lbl_puzzle.text = "PUZZLE"
	lbl_puzzle.size = pill.size
	lbl_puzzle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_puzzle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_puzzle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_puzzle.add_theme_font_override("font", fuente_sub)
	lbl_puzzle.add_theme_font_size_override("font_size", 24)
	lbl_puzzle.add_theme_color_override("font_color", Color("#fff0a6"))
	lbl_puzzle.add_theme_color_override("font_outline_color", Color("#4a224d"))
	lbl_puzzle.add_theme_constant_override("outline_size", 6)
	pill.add_child(lbl_puzzle)

	# Nivel 2 (abajo): "COSMOPOP" letra por letra estilo sticker pastel
	var palabra = "COSMOPOP"
	var tam_fuente = 88
	var colores = [Color("#ffb4d8"), Color("#fff0a6"), Color("#a6f3fe"), Color("#e5c7ff")]
	var angulos = [-3.2, 2.8, -2.4, 3.4, -2.8, 3.0, -3.4, 2.6]
	var separacion = 5.0
	var pad_x = 18.0
	var alto_letra = 124.0

	var anchos = []
	var ancho_total = 0.0
	for i in range(palabra.length()):
		var ch = palabra.substr(i, 1)
		var w = fuente_principal.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fuente).x
		anchos.append(w)
		ancho_total += w
	ancho_total += separacion * float(palabra.length() - 1)

	letras_titulo.clear()
	var x_actual = (pantalla.x - ancho_total) / 2.0
	var base_y = 60.0

	for i in range(palabra.length()):
		var ch = palabra.substr(i, 1)
		var w = anchos[i]
		var box_w = w + pad_x * 2.0

		var wrap = Control.new()
		wrap.size = Vector2(box_w, alto_letra)
		wrap.position = Vector2(x_actual - pad_x, base_y)
		wrap.pivot_offset = wrap.size / 2.0
		wrap.rotation = deg_to_rad(angulos[i % angulos.size()])
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contenedor_titulo.add_child(wrap)

		# Capa 1: halo exterior suave blanco-rosa
		var lbl_halo = Label.new()
		lbl_halo.text = ch
		lbl_halo.size = wrap.size
		lbl_halo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_halo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_halo.add_theme_font_override("font", fuente_principal)
		lbl_halo.add_theme_font_size_override("font_size", tam_fuente)
		lbl_halo.add_theme_color_override("font_color", Color(1.0, 0.96, 0.985, 0.28))
		lbl_halo.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.985, 0.28))
		lbl_halo.add_theme_constant_override("outline_size", 28)
		wrap.add_child(lbl_halo)

		# Capa 2: sombra 3D desplazada abajo en morado oscuro
		var lbl_sombra = Label.new()
		lbl_sombra.text = ch
		lbl_sombra.size = wrap.size
		lbl_sombra.position = Vector2(0, 7)
		lbl_sombra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_sombra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_sombra.add_theme_font_override("font", fuente_principal)
		lbl_sombra.add_theme_font_size_override("font_size", tam_fuente)
		lbl_sombra.add_theme_color_override("font_color", Color("#3b1642"))
		lbl_sombra.add_theme_color_override("font_outline_color", Color("#3b1642"))
		lbl_sombra.add_theme_constant_override("outline_size", 18)
		wrap.add_child(lbl_sombra)

		# Capa 3: letra pastel principal con contorno grueso
		var lbl_frente = Label.new()
		lbl_frente.text = ch
		lbl_frente.size = wrap.size
		lbl_frente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_frente.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_frente.add_theme_font_override("font", fuente_principal)
		lbl_frente.add_theme_font_size_override("font_size", tam_fuente)
		lbl_frente.add_theme_color_override("font_color", colores[i % colores.size()])
		lbl_frente.add_theme_color_override("font_outline_color", Color("#4a224d"))
		lbl_frente.add_theme_constant_override("outline_size", 16)
		wrap.add_child(lbl_frente)

		letras_titulo.append({
			"nodo": wrap,
			"base_y": base_y,
			"fase": float(i) * 0.55
		})
		x_actual += w + separacion

# --- 1. MENÚ PRINCIPAL ---
func crear_menu():
	capa_menu = Control.new()
	capa_menu.size = pantalla
	add_child(capa_menu)

	crear_fondo_degradado(capa_menu)
	crear_decoracion_menu(capa_menu)
	crear_titulo_menu()

	btn_jugar = Button.new()
	btn_jugar.size = Vector2(240, 62)
	btn_jugar.position = Vector2((pantalla.x - 240) / 2.0, pantalla.y * 0.44)
	btn_jugar.add_theme_font_size_override("font_size", 26)
	aplicar_estilo_pastel(btn_jugar, "#ffb4d8", "#ffcce6", "#e084b2", 30)
	agregar_brillo_burbuja(btn_jugar)
	agregar_efecto_pop(btn_jugar)
	btn_jugar.pressed.connect(_al_presionar_jugar)
	capa_menu.add_child(btn_jugar)

	btn_niveles_menu = Button.new()
	btn_niveles_menu.size = Vector2(240, 62)
	btn_niveles_menu.position = Vector2((pantalla.x - 240) / 2.0, pantalla.y * 0.56)
	btn_niveles_menu.add_theme_font_size_override("font_size", 26)
	aplicar_estilo_pastel(btn_niveles_menu, "#a6f3fe", "#ccf8ff", "#6ec9d9", 30)
	agregar_brillo_burbuja(btn_niveles_menu)
	agregar_efecto_pop(btn_niveles_menu)
	btn_niveles_menu.pressed.connect(mostrar_niveles)
	capa_menu.add_child(btn_niveles_menu)

	# Selector de idioma (Español / English)
	var inicio_idioma_x = (pantalla.x - 240) / 2.0
	var idioma_y = pantalla.y * 0.70

	btn_es = Button.new()
	btn_es.text = "Español"
	btn_es.size = Vector2(114, 46)
	btn_es.position = Vector2(inicio_idioma_x, idioma_y)
	btn_es.add_theme_font_size_override("font_size", 17)
	agregar_brillo_burbuja(btn_es)
	agregar_efecto_pop(btn_es)
	btn_es.pressed.connect(func(): cambiar_idioma("es"))
	capa_menu.add_child(btn_es)

	btn_en = Button.new()
	btn_en.text = "English"
	btn_en.size = Vector2(114, 46)
	btn_en.position = Vector2(inicio_idioma_x + 126, idioma_y)
	btn_en.add_theme_font_size_override("font_size", 17)
	agregar_brillo_burbuja(btn_en)
	agregar_efecto_pop(btn_en)
	btn_en.pressed.connect(func(): cambiar_idioma("en"))
	capa_menu.add_child(btn_en)

	# Botón Salir (esquina inferior derecha, solo escritorio)
	btn_salir = Button.new()
	btn_salir.size = Vector2(114, 46)
	btn_salir.position = Vector2(pantalla.x - btn_salir.size.x - 24.0, pantalla.y - btn_salir.size.y - 24.0)
	btn_salir.add_theme_font_size_override("font_size", 17)
	aplicar_estilo_pastel(btn_salir, "#d8b4ff", "#e8d2ff", "#a87fd4", 22)
	agregar_brillo_burbuja(btn_salir)
	agregar_efecto_pop(btn_salir)
	btn_salir.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("web"):
		btn_salir.visible = false
	capa_menu.add_child(btn_salir)

# --- 2. SELECTOR DE NIVELES ---
func crear_selector_niveles():
	capa_niveles = Control.new()
	capa_niveles.size = pantalla
	add_child(capa_niveles)

func esta_desbloqueado(indice: int) -> bool:
	return indice == 0 or completados.has(indice) or completados.has(indice - 1)

func agregar_icono_candado(padre: Control):
	# Arco del candado
	var arco = Panel.new()
	arco.size = Vector2(38, 40)
	arco.position = Vector2(56, 35)
	arco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_arco = StyleBoxFlat.new()
	st_arco.bg_color = Color(0, 0, 0, 0)
	st_arco.set_border_width_all(7)
	st_arco.border_width_bottom = 0
	st_arco.border_color = Color("#b8a3cc")
	st_arco.corner_radius_top_left = 19
	st_arco.corner_radius_top_right = 19
	arco.add_theme_stylebox_override("panel", st_arco)
	padre.add_child(arco)

	# Cuerpo del candado
	var cuerpo = Panel.new()
	cuerpo.size = Vector2(62, 48)
	cuerpo.position = Vector2(44, 67)
	cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_cuerpo = StyleBoxFlat.new()
	st_cuerpo.bg_color = Color("#c8b3dc")
	st_cuerpo.set_corner_radius_all(12)
	st_cuerpo.border_width_bottom = 4
	st_cuerpo.border_color = Color("#8e78a6")
	cuerpo.add_theme_stylebox_override("panel", st_cuerpo)
	padre.add_child(cuerpo)

	# Brillo suave
	var brillo = Panel.new()
	brillo.size = Vector2(22, 5)
	brillo.position = Vector2(10, 6)
	brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_brillo = StyleBoxFlat.new()
	st_brillo.bg_color = Color(1.0, 1.0, 1.0, 0.4)
	st_brillo.set_corner_radius_all(3)
	brillo.add_theme_stylebox_override("panel", st_brillo)
	cuerpo.add_child(brillo)

	# Cerradura
	var ojo = Panel.new()
	ojo.size = Vector2(12, 12)
	ojo.position = Vector2(25, 13)
	ojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_ojo = StyleBoxFlat.new()
	st_ojo.bg_color = Color("#3d2c54")
	st_ojo.set_corner_radius_all(6)
	ojo.add_theme_stylebox_override("panel", st_ojo)
	cuerpo.add_child(ojo)

	var ranura = Panel.new()
	ranura.size = Vector2(6, 12)
	ranura.position = Vector2(28, 21)
	ranura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_ranura = StyleBoxFlat.new()
	st_ranura.bg_color = Color("#3d2c54")
	st_ranura.set_corner_radius_all(3)
	ranura.add_theme_stylebox_override("panel", st_ranura)
	cuerpo.add_child(ranura)

func crear_miniatura_tarjeta(ruta_img: String, img_num: int) -> Texture2D:
	if not ResourceLoader.exists(ruta_img):
		return null
	var tex = load(ruta_img) as Texture2D
	if tex == null:
		return null
	var cfg = ENFOQUE_TARJETAS.get(img_num, ENFOQUE_TARJETA_DEFAULT)
	var zoom = maxf(1.0, float(cfg.get("zoom", ENFOQUE_TARJETA_DEFAULT["zoom"])))
	var centro: Vector2 = cfg.get("centro", ENFOQUE_TARJETA_DEFAULT["centro"])
	var w = float(tex.get_width())
	var h = float(tex.get_height())
	var lado = minf(w, h) / zoom
	var rx = clampf(centro.x * w - lado / 2.0, 0.0, maxf(0.0, w - lado))
	var ry = clampf(centro.y * h - lado / 2.0, 0.0, maxf(0.0, h - lado))

	var atlas = AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(rx, ry, lado, lado)
	atlas.filter_clip = true
	return atlas

func punto_en_zonas_excluidas(centro: Vector2, tam: Vector2, zonas: Array) -> bool:
	var radio = maxf(tam.x, tam.y) * 0.5
	for z in zonas:
		if (z as Rect2).grow(radio).has_point(centro):
			return true
	return false

func agregar_estrellitas_galeria(padre: Control, zonas_excluidas: Array):
	estrellitas_niveles.clear()
	var posiciones_usadas: Array[Vector2] = []

	for s in estrellitas_galeria_base:
		var pos: Vector2 = s["pos"]
		var radio: float = s["radio"]
		var tam_est = Vector2(radio * 2.4, radio * 2.4)
		if punto_en_zonas_excluidas(pos, tam_est, zonas_excluidas):
			continue
		var nodo = crear_nodo_estrellita(padre, s["tipo"], pos, radio, s["color"])
		posiciones_usadas.append(pos)
		estrellitas_niveles.append({
			"nodo": nodo,
			"tipo": s["tipo"],
			"pos": pos,
			"radio": radio,
			"color": s["color"],
			"vel": s["vel"],
			"fase": s["fase"],
			"escala": s["escala"]
		})

	# Si tras filtrar quedan pocos adornos, completa en los márgenes exteriores libres
	if estrellitas_niveles.size() < 14:
		var tipos = ["estrella4", "destello4", "estrella5", "punto"]
		var colores = [
			Color("#fff0a6"), Color("#ffb4d8"), Color("#a6f3fe"), Color("#ffffff"), Color("#e0c4ff")
		]
		var extras = [
			Vector2(56.0, 150.0), Vector2(128.0, 240.0), Vector2(48.0, 355.0),
			Vector2(132.0, 465.0), Vector2(72.0, 575.0),
			Vector2(pantalla.x - 56.0, 155.0), Vector2(pantalla.x - 130.0, 250.0),
			Vector2(pantalla.x - 48.0, 365.0), Vector2(pantalla.x - 128.0, 470.0),
			Vector2(pantalla.x - 72.0, 575.0),
		]
		for idx in range(extras.size()):
			if estrellitas_niveles.size() >= 14:
				break
			var pos: Vector2 = extras[idx]
			var radio = 8.5 + float(idx % 3) * 2.0
			var tam_extra = Vector2(radio * 2.4, radio * 2.4)
			if punto_en_zonas_excluidas(pos, tam_extra, zonas_excluidas):
				continue
			var muy_cerca = false
			for p in posiciones_usadas:
				if p.distance_to(pos) < 52.0:
					muy_cerca = true
					break
			if muy_cerca:
				continue
			var tipo = tipos[idx % tipos.size()]
			var col = colores[idx % colores.size()]
			var nodo = crear_nodo_estrellita(padre, tipo, pos, radio, col)
			posiciones_usadas.append(pos)
			estrellitas_niveles.append({
				"nodo": nodo,
				"tipo": tipo,
				"pos": pos,
				"radio": radio,
				"color": col,
				"vel": 1.2 + float(idx % 4) * 0.25,
				"fase": float(idx) * 0.85,
				"escala": 0.92 + float(idx % 3) * 0.08
			})

	animar_estrellitas(estrellitas_niveles)

func actualizar_selector_niveles():
	for hijo in capa_niveles.get_children():
		hijo.queue_free()

	crear_fondo_degradado(capa_niveles)

	var capa_estrellitas_galeria = Control.new()
	capa_estrellitas_galeria.size = pantalla
	capa_estrellitas_galeria.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_niveles.add_child(capa_estrellitas_galeria)

	var columnas = 4
	var tam_card = 150.0
	var espacio_x = 28.0
	var espacio_y = 58.0
	var total_w = columnas * tam_card + (columnas - 1) * espacio_x
	var inicio_x = (pantalla.x - total_w) / 2.0
	var inicio_y = 110.0
	var nav_y = inicio_y + 2.0 * (tam_card + espacio_y) + 10.0
	var centro_x = pantalla.x / 2.0

	var margen = 26.0
	var zonas_excluidas = [
		Rect2(inicio_x - 6.0, inicio_y - 6.0, total_w + 12.0, (tam_card + espacio_y) + tam_card + 44.0).grow(margen),
		Rect2((pantalla.x - 460.0) / 2.0, 24.0, 460.0, 56.0).grow(margen),
		Rect2(centro_x - 150.0, nav_y, 300.0, 44.0).grow(margen),
		Rect2(20.0, 20.0, 132.0, 46.0).grow(margen),
		Rect2(pantalla.x - 74.0, 20.0, 54.0, 50.0).grow(margen),
	]
	agregar_estrellitas_galeria(capa_estrellitas_galeria, zonas_excluidas)

	var titulo = Label.new()
	titulo.text = t("elige_nivel")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.size = Vector2(pantalla.x, 56)
	titulo.position = Vector2(0, 24)
	titulo.add_theme_font_override("font", fuente_principal)
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color("#ffc8e5"))
	titulo.add_theme_color_override("font_outline_color", Color("#4a224d"))
	titulo.add_theme_constant_override("outline_size", 8)
	capa_niveles.add_child(titulo)

	var btn_volver = Button.new()
	btn_volver.text = t("menu")
	btn_volver.size = Vector2(132, 46)
	btn_volver.position = Vector2(20, 20)
	btn_volver.add_theme_font_size_override("font_size", 18)
	aplicar_estilo_pastel(btn_volver, "#b178d2", "#c896e6", "#8c55ad", 22)
	agregar_brillo_burbuja(btn_volver)
	agregar_efecto_pop(btn_volver)
	btn_volver.pressed.connect(mostrar_menu)
	capa_niveles.add_child(btn_volver)

	var total_paginas = max(1, int(ceil(float(niveles.size()) / float(NIVELES_POR_PAGINA))))
	pagina_actual = clampi(pagina_actual, 0, total_paginas - 1)
	var inicio = pagina_actual * NIVELES_POR_PAGINA
	var fin = min(inicio + NIVELES_POR_PAGINA, niveles.size())

	for i in range(inicio, fin):
		var local_i = i - inicio
		var col = local_i % columnas
		var fila = int(local_i / columnas)
		var pos = Vector2(
			inicio_x + col * (tam_card + espacio_x),
			inicio_y + fila * (tam_card + espacio_y)
		)
		var datos = niveles[i]
		var completado = completados.has(i)
		var desbloqueado = esta_desbloqueado(i)

		var marco = Panel.new()
		marco.size = Vector2(tam_card + 12, tam_card + 12)
		marco.position = pos - Vector2(6, 6)
		var st = StyleBoxFlat.new()
		if completado:
			st.bg_color = Color("#ffb4d8")
		elif desbloqueado:
			st.bg_color = Color("#b178d2")
		else:
			st.bg_color = Color("#4a3a5e")
		st.set_corner_radius_all(18)
		marco.add_theme_stylebox_override("panel", st)
		capa_niveles.add_child(marco)

		if completado:
			var btn = TextureButton.new()
			btn.texture_normal = crear_miniatura_tarjeta(datos["img"], datos["img_num"])
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			btn.ignore_texture_size = true
			btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			btn.size = Vector2(tam_card, tam_card)
			btn.position = pos
			btn.pressed.connect(iniciar_nivel.bind(i))
			capa_niveles.add_child(btn)
		elif desbloqueado:
			var btn_oculto = Button.new()
			btn_oculto.text = "?"
			btn_oculto.size = Vector2(tam_card, tam_card)
			btn_oculto.position = pos
			btn_oculto.add_theme_font_size_override("font_size", 58)
			aplicar_estilo_pastel(btn_oculto, "#3d2c54", "#4f3a6b", "#2a1e38", 16)
			btn_oculto.add_theme_color_override("font_color", Color("#ffb4d8"))
			btn_oculto.add_theme_color_override("font_hover_color", Color("#fff0a6"))
			btn_oculto.add_theme_constant_override("outline_size", 0)
			btn_oculto.pressed.connect(iniciar_nivel.bind(i))
			capa_niveles.add_child(btn_oculto)
		else:
			var bloqueado = Panel.new()
			bloqueado.size = Vector2(tam_card, tam_card)
			bloqueado.position = pos
			bloqueado.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
			var st_bloq = StyleBoxFlat.new()
			st_bloq.bg_color = Color("#312344")
			st_bloq.set_corner_radius_all(16)
			st_bloq.border_width_left = 2
			st_bloq.border_width_right = 2
			st_bloq.border_width_top = 2
			st_bloq.border_width_bottom = 4
			st_bloq.border_color = Color("#241835")
			bloqueado.add_theme_stylebox_override("panel", st_bloq)
			agregar_icono_candado(bloqueado)
			capa_niveles.add_child(bloqueado)

		# Pastilla pastel indicando dificultad (3x3 o 4x4)
		var badge = Panel.new()
		badge.size = Vector2(46, 22)
		badge.position = pos + Vector2(tam_card - 50, 6)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st_badge = StyleBoxFlat.new()
		st_badge.bg_color = Color("#a6f3fe") if datos["grid"] == 3 else Color("#d8b4ff")
		st_badge.set_corner_radius_all(11)
		st_badge.border_width_bottom = 2
		st_badge.border_color = Color("#6ec9d9") if datos["grid"] == 3 else Color("#9e72cf")
		badge.add_theme_stylebox_override("panel", st_badge)
		capa_niveles.add_child(badge)

		var lbl_badge = Label.new()
		lbl_badge.text = "%dx%d" % [datos["grid"], datos["grid"]]
		lbl_badge.size = badge.size
		lbl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_badge.add_theme_font_override("font", fuente_principal)
		lbl_badge.add_theme_font_size_override("font_size", 12)
		lbl_badge.add_theme_color_override("font_color", Color("#4a224d"))
		badge.add_child(lbl_badge)

		var etiqueta = Label.new()
		etiqueta.text = t("nivel") % [i + 1, "★" if completado else ""]
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.size = Vector2(tam_card, 28)
		etiqueta.position = pos + Vector2(0, tam_card + 10)
		etiqueta.add_theme_font_override("font", fuente_principal)
		etiqueta.add_theme_font_size_override("font_size", 18)
		if completado:
			etiqueta.add_theme_color_override("font_color", Color("#fff0a6"))
		elif desbloqueado:
			etiqueta.add_theme_color_override("font_color", Color("#f0e4ff"))
		else:
			etiqueta.add_theme_color_override("font_color", Color("#9e8ab3"))
		capa_niveles.add_child(etiqueta)

	# Controles de paginación (abajo centrado)
	var btn_ant = Button.new()
	btn_ant.text = "←"
	btn_ant.size = Vector2(56, 44)
	btn_ant.position = Vector2(centro_x - 150.0, nav_y)
	btn_ant.add_theme_font_size_override("font_size", 22)
	aplicar_estilo_pastel(btn_ant, "#ffb4d8", "#ffcce6", "#e084b2", 22)
	if pagina_actual > 0:
		btn_ant.visible = true
		btn_ant.modulate.a = 1.0
		btn_ant.disabled = false
		btn_ant.mouse_filter = Control.MOUSE_FILTER_STOP
		agregar_efecto_pop(btn_ant)
		btn_ant.pressed.connect(func():
			pagina_actual -= 1
			actualizar_selector_niveles()
		)
	else:
		btn_ant.visible = false
		btn_ant.disabled = true
		btn_ant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_niveles.add_child(btn_ant)

	var lbl_pag = Label.new()
	lbl_pag.text = t("pagina") % [pagina_actual + 1, total_paginas]
	lbl_pag.size = Vector2(176, 44)
	lbl_pag.position = Vector2(centro_x - 88.0, nav_y)
	lbl_pag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_pag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_pag.add_theme_font_override("font", fuente_principal)
	lbl_pag.add_theme_font_size_override("font_size", 20)
	lbl_pag.add_theme_color_override("font_color", Color("#f0e4ff"))
	lbl_pag.add_theme_color_override("font_outline_color", Color("#4a224d"))
	lbl_pag.add_theme_constant_override("outline_size", 5)
	capa_niveles.add_child(lbl_pag)

	var btn_sig = Button.new()
	btn_sig.text = "→"
	btn_sig.size = Vector2(56, 44)
	btn_sig.position = Vector2(centro_x + 94.0, nav_y)
	btn_sig.add_theme_font_size_override("font_size", 22)
	aplicar_estilo_pastel(btn_sig, "#ffb4d8", "#ffcce6", "#e084b2", 22)
	if pagina_actual < total_paginas - 1:
		btn_sig.visible = true
		btn_sig.modulate.a = 1.0
		btn_sig.disabled = false
		btn_sig.mouse_filter = Control.MOUSE_FILTER_STOP
		agregar_efecto_pop(btn_sig)
		btn_sig.pressed.connect(func():
			pagina_actual += 1
			actualizar_selector_niveles()
		)
	else:
		btn_sig.visible = false
		btn_sig.disabled = true
		btn_sig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_niveles.add_child(btn_sig)

# --- 3. PANTALLA DE JUEGO ---
func crear_capa_juego():
	capa_juego = Node2D.new()
	add_child(capa_juego)

	fondo_juego = TextureRect.new()
	fondo_juego.size = pantalla
	fondo_juego.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo_juego.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	var shader = Shader.new()
	shader.code = """
	shader_type canvas_item;
	uniform float blur_radius = 7.0;
	void fragment() {
		vec2 ps = TEXTURE_PIXEL_SIZE * blur_radius;
		vec4 col = vec4(0.0);
		float count = 0.0;
		for (float x = -2.0; x <= 2.0; x += 1.0) {
			for (float y = -2.0; y <= 2.0; y += 1.0) {
				col += texture(TEXTURE, UV + vec2(x, y) * ps);
				count += 1.0;
			}
		}
		COLOR = (col / count) * vec4(0.62, 0.56, 0.72, 1.0);
	}
	"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	fondo_juego.material = mat
	capa_juego.add_child(fondo_juego)

	var marco_tablero = Panel.new()
	marco_tablero.size = Vector2(BOARD_PX + MARCO_PADDING * 2.0, BOARD_PX + MARCO_PADDING * 2.0)
	marco_tablero.position = board_offset - Vector2(MARCO_PADDING, MARCO_PADDING)
	var estilo_marco = StyleBoxFlat.new()
	estilo_marco.bg_color = Color(0.18, 0.12, 0.25, 0.85)
	estilo_marco.set_corner_radius_all(18)
	estilo_marco.border_width_left = 3
	estilo_marco.border_width_right = 3
	estilo_marco.border_width_top = 3
	estilo_marco.border_width_bottom = 3
	estilo_marco.border_color = Color("#ffb4d8")
	marco_tablero.add_theme_stylebox_override("panel", estilo_marco)
	capa_juego.add_child(marco_tablero)

	# Título del nivel actual sobre el tablero
	titulo_nivel = Label.new()
	titulo_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_nivel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo_nivel.size = Vector2(BOARD_PX, TITULO_NIVEL_ALTO)
	titulo_nivel.position = Vector2(board_offset.x, board_offset.y - MARCO_PADDING - TITULO_NIVEL_GAP - TITULO_NIVEL_ALTO)
	titulo_nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titulo_nivel.add_theme_font_override("font", fuente_principal)
	titulo_nivel.add_theme_font_size_override("font_size", 34)
	titulo_nivel.add_theme_color_override("font_color", Color("#ffc8e5"))
	titulo_nivel.add_theme_color_override("font_outline_color", Color("#4a224d"))
	titulo_nivel.add_theme_constant_override("outline_size", 7)
	capa_juego.add_child(titulo_nivel)

	# Botón Volver a Niveles
	btn_volver_niveles = Button.new()
	btn_volver_niveles.size = Vector2(145, 46)
	btn_volver_niveles.position = Vector2(20, 20)
	btn_volver_niveles.add_theme_font_size_override("font_size", 18)
	aplicar_estilo_pastel(btn_volver_niveles, "#b178d2", "#c896e6", "#8c55ad", 22)
	agregar_brillo_burbuja(btn_volver_niveles)
	agregar_efecto_pop(btn_volver_niveles)
	btn_volver_niveles.pressed.connect(mostrar_niveles)
	capa_juego.add_child(btn_volver_niveles)

	# Botón Revolver piezas
	btn_revolver = Button.new()
	btn_revolver.size = Vector2(145, 46)
	btn_revolver.position = Vector2(20, 78)
	btn_revolver.add_theme_font_size_override("font_size", 18)
	aplicar_estilo_pastel(btn_revolver, "#a6f3fe", "#ccf8ff", "#6ec9d9", 22)
	agregar_brillo_burbuja(btn_revolver)
	agregar_efecto_pop(btn_revolver)
	btn_revolver.pressed.connect(_al_presionar_revolver)
	capa_juego.add_child(btn_revolver)
	
	# Botón Vista previa (debajo de ⇄ Revolver)
	btn_vista = Button.new()
	btn_vista.size = Vector2(145, 46)
	btn_vista.position = Vector2(20, 136)
	btn_vista.add_theme_font_size_override("font_size", 18)
	aplicar_estilo_pastel(btn_vista, "#fff0a6", "#fff7cc", "#e0cf7a", 22)
	agregar_brillo_burbuja(btn_vista)
	agregar_efecto_pop(btn_vista)
	btn_vista.pressed.connect(_al_presionar_vista)
	capa_juego.add_child(btn_vista)

	# Botón Deshacer (debajo de Vista previa)
	btn_deshacer = Button.new()
	btn_deshacer.size = Vector2(145, 46)
	btn_deshacer.position = Vector2(20, 194)
	btn_deshacer.add_theme_font_size_override("font_size", 18)
	aplicar_estilo_pastel(btn_deshacer, "#d8b4ff", "#e8d2ff", "#a87fd4", 22)
	agregar_brillo_burbuja(btn_deshacer)
	agregar_efecto_pop(btn_deshacer)
	btn_deshacer.pressed.connect(_al_presionar_deshacer)
	capa_juego.add_child(btn_deshacer)

	# Contador de movimientos y récord
	lbl_movimientos = Label.new()
	lbl_movimientos.size = Vector2(145, 56)
	lbl_movimientos.position = Vector2(20, 254)
	lbl_movimientos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_movimientos.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl_movimientos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_movimientos.add_theme_font_override("font", fuente_principal)
	lbl_movimientos.add_theme_font_size_override("font_size", 16)
	lbl_movimientos.add_theme_color_override("font_color", Color("#f0e4ff"))
	lbl_movimientos.add_theme_color_override("font_outline_color", Color("#4a224d"))
	lbl_movimientos.add_theme_constant_override("outline_size", 5)
	capa_juego.add_child(lbl_movimientos)

	# Botón Siguiente (abajo centrado)
	boton_siguiente = Button.new()
	boton_siguiente.size = Vector2(220, BOTON_SIG_ALTO)
	boton_siguiente.position = Vector2(
		board_offset.x + (BOARD_PX - 220) / 2.0,
		board_offset.y + BOARD_PX + MARCO_PADDING + BOTON_SIG_GAP
	)
	boton_siguiente.add_theme_font_size_override("font_size", 21)
	aplicar_estilo_pastel(boton_siguiente, "#ffb4d8", "#ffcce6", "#e084b2", 26)
	agregar_brillo_burbuja(boton_siguiente)
	agregar_efecto_pop(boton_siguiente)
	boton_siguiente.visible = false
	boton_siguiente.pressed.connect(_al_presionar_siguiente)
	capa_juego.add_child(boton_siguiente)

func crear_boton_sonido():
	boton_sonido = Button.new()
	boton_sonido.text = ""
	boton_sonido.size = Vector2(54, 50)
	boton_sonido.position = Vector2(pantalla.x - 74, 20)
	if sonido_activo:
		aplicar_estilo_pastel(boton_sonido, "#a6f3fe", "#ccf8ff", "#6ec9d9", 24)
	else:
		aplicar_estilo_pastel(boton_sonido, "#d8c9e8", "#e8dff2", "#a892c2", 24)
	agregar_efecto_pop(boton_sonido)
	boton_sonido.pressed.connect(_alternar_sonido)

	icono_sonido = Control.new()
	icono_sonido.size = boton_sonido.size
	icono_sonido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono_sonido.draw.connect(_dibujar_icono_sonido)
	boton_sonido.add_child(icono_sonido)

	add_child(boton_sonido)

# --- CAMBIOS DE PANTALLA ---
func mostrar_menu():
	estado = "MENU"
	capa_menu.visible = true
	capa_niveles.visible = false
	capa_juego.visible = false

func _al_presionar_jugar():
	for i in range(niveles.size()):
		if not completados.has(i):
			iniciar_nivel(i)
			return
	mostrar_niveles(0)

func mostrar_niveles(pagina_forzada: int = -1):
	estado = "NIVELES"
	if pagina_forzada >= 0:
		pagina_actual = pagina_forzada
	else:
		pagina_actual = int(nivel_actual / NIVELES_POR_PAGINA)
	actualizar_selector_niveles()
	capa_menu.visible = false
	capa_niveles.visible = true
	capa_juego.visible = false

func iniciar_nivel(indice: int):
	if not esta_desbloqueado(indice):
		return
	estado = "JUEGO"
	nivel_actual = indice
	capa_menu.visible = false
	capa_niveles.visible = false
	capa_juego.visible = true
	cargar_nivel(nivel_actual)

# --- LÓGICA DEL PUZZLE ---
func actualizar_titulo_nivel():
	if titulo_nivel == null:
		return
	var marca = "★" if completados.has(nivel_actual) else ""
	titulo_nivel.text = (t("nivel") % [nivel_actual + 1, marca]).strip_edges()

func actualizar_ui_movimientos():
	if lbl_movimientos != null:
		var texto = t("movs") % movimientos
		if mejores_movs.has(nivel_actual):
			texto += "\n" + (t("record") % int(mejores_movs[nivel_actual]))
		lbl_movimientos.text = texto
	if btn_deshacer != null:
		var puede = (not won) and historial_movs.size() > 0
		btn_deshacer.disabled = not puede
		btn_deshacer.modulate.a = 1.0 if puede else 0.45

func cargar_nivel(indice: int):
	for hijo in capa_juego.get_children():
		if hijo is Sprite2D or hijo.has_meta("brillo_victoria"):
			hijo.queue_free()

	var datos = niveles[indice]
	grid_size = datos["grid"]
	tile_px = BOARD_PX / float(grid_size)

	grid.clear()
	won = false
	movimientos = 0
	historial_movs.clear()
	arrastrando_mouse = false
	cancelar_vista_previa()
	empty_pos = Vector2i(grid_size - 1, grid_size - 1)
	boton_siguiente.visible = false
	actualizar_titulo_nivel()

	if not ResourceLoader.exists(datos["img"]):
		print("No se encontró la imagen: ", datos["img"])
		return

	var texture = load(datos["img"])
	fondo_juego.texture = texture

	var tex_w = texture.get_width() / float(grid_size)
	var tex_h = texture.get_height() / float(grid_size)

	for y in range(grid_size):
		for x in range(grid_size):
			var pos = Vector2i(x, y)
			var sprite = Sprite2D.new()
			sprite.texture = texture
			sprite.centered = false
			sprite.region_enabled = true
			sprite.region_rect = Rect2(x * tex_w, y * tex_h, tex_w, tex_h)
			sprite.scale = Vector2((tile_px - 4) / tex_w, (tile_px - 4) / tex_h)
			sprite.position = board_offset + Vector2(x * tile_px, y * tile_px)
			sprite.set_meta("correct_pos", pos)
			capa_juego.add_child(sprite)

			if pos == empty_pos:
				sprite.visible = false
				last_tile = sprite
				grid[pos] = null
			else:
				grid[pos] = sprite

	imagen_completa = Sprite2D.new()
	imagen_completa.texture = texture
	imagen_completa.centered = false
	imagen_completa.position = board_offset
	imagen_completa.scale = Vector2(BOARD_PX / texture.get_width(), BOARD_PX / texture.get_height())
	imagen_completa.modulate.a = 0.0
	capa_juego.add_child(imagen_completa)

	mezclar()
	actualizar_ui_movimientos()


func _alternar_sonido():
	sonido_activo = !sonido_activo
	if sonido_activo:
		aplicar_estilo_pastel(boton_sonido, "#a6f3fe", "#ccf8ff", "#6ec9d9", 24)
	else:
		aplicar_estilo_pastel(boton_sonido, "#d8c9e8", "#e8dff2", "#a892c2", 24)
	icono_sonido.queue_redraw()
	guardar_progreso()

func _dibujar_icono_sonido():
	var col = Color("#4a224d") if sonido_activo else Color("#6d5580")

	# Parlante (cuerpo redondeado + cono)
	icono_sonido.draw_rect(Rect2(Vector2(16.5, 19.5), Vector2(4.0, 8.0)), col)
	icono_sonido.draw_rect(Rect2(Vector2(15.0, 21.0), Vector2(2.0, 5.0)), col)
	icono_sonido.draw_circle(Vector2(16.5, 21.0), 1.5, col)
	icono_sonido.draw_circle(Vector2(16.5, 26.0), 1.5, col)

	var cono = PackedVector2Array([
		Vector2(19.5, 19.5),
		Vector2(26.5, 14.2),
		Vector2(26.5, 32.8),
		Vector2(19.5, 27.5)
	])
	icono_sonido.draw_colored_polygon(cono, col)
	icono_sonido.draw_line(Vector2(19.5, 19.5), Vector2(26.5, 14.2), col, 1.5, true)
	icono_sonido.draw_line(Vector2(26.5, 32.8), Vector2(19.5, 27.5), col, 1.5, true)

	if sonido_activo:
		# Ondas suaves
		var centro = Vector2(27.0, 23.5)
		for radio in [5.5, 10.5]:
			icono_sonido.draw_arc(centro, radio, -0.78, 0.78, 18, col, 3.0, true)
			for ang in [-0.78, 0.78]:
				icono_sonido.draw_circle(centro + Vector2(cos(ang), sin(ang)) * radio, 1.5, col)
	else:
		# "X" redondeada al silenciar
		var p1 = Vector2(30.5, 19.5)
		var p2 = Vector2(38.5, 27.5)
		var p3 = Vector2(38.5, 19.5)
		var p4 = Vector2(30.5, 27.5)
		icono_sonido.draw_line(p1, p2, col, 3.2, true)
		icono_sonido.draw_line(p3, p4, col, 3.2, true)
		for p in [p1, p2, p3, p4]:
			icono_sonido.draw_circle(p, 1.6, col)

func _al_presionar_siguiente():
	nivel_actual = (nivel_actual + 1) % niveles.size()
	cargar_nivel(nivel_actual)

func _al_presionar_revolver():
	if won:
		cargar_nivel(nivel_actual)
	else:
		cancelar_vista_previa()
		movimientos = 0
		historial_movs.clear()
		mezclar()
		actualizar_ui_movimientos()
		tocar_sonido_arrastre(false)

func _al_presionar_deshacer():
	if won or mostrando_vista or historial_movs.is_empty():
		return
	var pos_volver: Vector2i = historial_movs.pop_back()
	movimientos = maxi(0, movimientos - 1)
	mover_pieza(pos_volver, true)
	actualizar_ui_movimientos()

func contar_desordenadas() -> int:
	var cuenta = 0
	for pos in grid:
		var tile = grid[pos]
		if tile != null and tile.get_meta("correct_pos") != pos:
			cuenta += 1
	return cuenta

func mezclar():
	var dirs = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var anterior = Vector2i(-1, -1)
	var pasos_base = 60 if grid_size == 3 else 140
	var min_desorden = grid_size * grid_size - 2

	for intento in range(6):
		var pasos = pasos_base if intento == 0 else 24
		for i in range(pasos):
			var vecinos = []
			for d in dirs:
				var n = empty_pos + d
				if n.x >= 0 and n.x < grid_size and n.y >= 0 and n.y < grid_size and n != anterior:
					vecinos.append(n)
			anterior = empty_pos
			mover_pieza(vecinos.pick_random(), false)
		if contar_desordenadas() >= min_desorden:
			break

func intentar_mover_jugador(pos: Vector2i) -> bool:
	if pos.x < 0 or pos.x >= grid_size or pos.y < 0 or pos.y >= grid_size:
		return false
	if abs(pos.x - empty_pos.x) + abs(pos.y - empty_pos.y) != 1:
		return false
	historial_movs.append(empty_pos)
	movimientos += 1
	mover_pieza(pos, true)
	actualizar_ui_movimientos()
	revisar_victoria()
	return true

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_G or event.keycode == KEY_G:
			if OS.is_debug_build() and estado == "JUEGO" and not won and not mostrando_vista:
				revisar_victoria(true)
			return
		if estado == "JUEGO":
			if event.keycode == KEY_ESCAPE:
				mostrar_niveles()
				return
			if not won and not mostrando_vista:
				if event.keycode == KEY_Z or event.physical_keycode == KEY_Z:
					_al_presionar_deshacer()
					return
				var dir = Vector2i.ZERO
				if event.keycode == KEY_UP or event.physical_keycode == KEY_W:
					dir = Vector2i(0, 1)
				elif event.keycode == KEY_DOWN or event.physical_keycode == KEY_S:
					dir = Vector2i(0, -1)
				elif event.keycode == KEY_LEFT or event.physical_keycode == KEY_A:
					dir = Vector2i(1, 0)
				elif event.keycode == KEY_RIGHT or event.physical_keycode == KEY_D:
					dir = Vector2i(-1, 0)
				if dir != Vector2i.ZERO:
					intentar_mover_jugador(empty_pos + dir)
					return

	if estado != "JUEGO" or won or mostrando_vista:
		arrastrando_mouse = false
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		arrastrando_mouse = event.pressed
		if event.pressed:
			var local_pos = event.position - board_offset
			var gx = int(floor(local_pos.x / tile_px))
			var gy = int(floor(local_pos.y / tile_px))
			intentar_mover_jugador(Vector2i(gx, gy))
	elif event is InputEventMouseMotion and arrastrando_mouse:
		var local_pos = event.position - board_offset
		var gx = int(floor(local_pos.x / tile_px))
		var gy = int(floor(local_pos.y / tile_px))
		intentar_mover_jugador(Vector2i(gx, gy))

func mover_pieza(pos: Vector2i, animar: bool):
	var tile: Sprite2D = grid[pos]
	var destino_grid = empty_pos
	grid[destino_grid] = tile
	grid[pos] = null
	var destino = board_offset + Vector2(destino_grid.x * tile_px, destino_grid.y * tile_px)
	if tile.has_meta("tween_mov"):
		var tw_prev = tile.get_meta("tween_mov") as Tween
		if tw_prev != null and tw_prev.is_valid():
			tw_prev.kill()
	if animar:
		var tw = create_tween()
		tw.tween_property(tile, "position", destino, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tile.set_meta("tween_mov", tw)
		var encajo = (destino_grid == tile.get_meta("correct_pos"))
		tocar_sonido_arrastre(encajo)
		if encajo:
			if tile.has_meta("tween_flash"):
				var tw_fprev = tile.get_meta("tween_flash") as Tween
				if tw_fprev != null and tw_fprev.is_valid():
					tw_fprev.kill()
			tile.modulate = Color(1.22, 1.18, 1.26, 1.0)
			var tw_f = create_tween()
			tw_f.tween_property(tile, "modulate", Color.WHITE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tile.set_meta("tween_flash", tw_f)
	else:
		tile.position = destino
		tile.modulate = Color.WHITE
	empty_pos = pos

func revisar_victoria(forzar: bool = false):
	if not forzar:
		for pos in grid:
			var tile = grid[pos]
			if tile != null and tile.get_meta("correct_pos") != pos:
				return
	won = true
	arrastrando_mouse = false
	completados[nivel_actual] = true
	if not forzar and movimientos > 0:
		if not mejores_movs.has(nivel_actual) or movimientos < int(mejores_movs[nivel_actual]):
			mejores_movs[nivel_actual] = movimientos
	guardar_progreso()
	actualizar_titulo_nivel()
	actualizar_ui_movimientos()
	last_tile.visible = true
	tocar_sonido_victoria()

	if tween_vista != null and tween_vista.is_valid():
		tween_vista.kill()
	mostrando_vista = false

	lanzar_brillos_victoria()

	var tween = create_tween()
	tween.tween_property(imagen_completa, "modulate:a", 1.0, 0.4)

	boton_siguiente.visible = true
	boton_siguiente.modulate.a = 0.0
	create_tween().tween_property(boton_siguiente, "modulate:a", 1.0, 0.4)

func tocar_sonido_clic():
	if not sonido_activo:
		return
	var player = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 44100.0
	stream.buffer_length = 0.16
	player.stream = stream
	player.volume_db = -15.5
	add_child(player)
	player.play()

	var playback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	var duracion = 0.11
	var total = min(int(stream.mix_rate * duracion), playback.get_frames_available())
	var notas_estrella = [1046.50, 1174.66, 1318.51, 1567.98]
	var base_freq: float = notas_estrella.pick_random() * randf_range(0.97, 1.03)
	var fase_l = 0.0
	var fase_r = 0.0
	var fase_oct = 0.0
	var fase_brillo = 0.0

	for i in range(total):
		var t_sec = float(i) / stream.mix_rate
		var ataque = minf(1.0, t_sec / 0.004)
		var env = ataque * exp(-t_sec * 26.0)
		var env_brillo = ataque * exp(-t_sec * 42.0)
		fase_l += (base_freq - 2.0) / stream.mix_rate
		fase_r += (base_freq + 2.0) / stream.mix_rate
		fase_oct += (base_freq * 2.0) / stream.mix_rate
		fase_brillo += (base_freq * 3.0) / stream.mix_rate
		var brillo = sin(fase_oct * TAU) * 0.24 * env_brillo + sin(fase_brillo * TAU) * 0.10 * env_brillo
		var m_l = (sin(fase_l * TAU) * 0.32 * env + brillo)
		var m_r = (sin(fase_r * TAU) * 0.32 * env + brillo)
		playback.push_frame(Vector2(m_l, m_r))

	get_tree().create_timer(0.2).timeout.connect(player.queue_free)

func tocar_sonido_arrastre(encajo: bool = false):
	if not sonido_activo:
		return
	var player = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 44100.0
	stream.buffer_length = 0.32 if encajo else 0.2
	player.stream = stream
	player.volume_db = -11.5 if encajo else -13.5
	add_child(player)
	player.play()

	var playback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	var duracion = 0.26 if encajo else 0.14
	var total = min(int(stream.mix_rate * duracion), playback.get_frames_available())
	var pitch = randf_range(0.95, 1.05)

	if encajo:
		# Destello doble de estrellita (twinkle cósmico al encajar)
		var notas = [1046.50 * pitch, 1567.98 * pitch, 2093.00 * pitch]
		var inicios = [0.0, 0.045, 0.095]
		var fases = [0.0, 0.0, 0.0]
		var fases_oct = [0.0, 0.0, 0.0]
		for i in range(total):
			var t_sec = float(i) / stream.mix_rate
			var m_l = 0.0
			var m_r = 0.0
			for n in range(notas.size()):
				var dt = t_sec - inicios[n]
				if dt < 0.0:
					continue
				var ataque = minf(1.0, dt / 0.004)
				var env = ataque * exp(-dt * 14.0)
				var freq: float = notas[n]
				fases[n] += freq / stream.mix_rate
				fases_oct[n] += (freq * 2.0) / stream.mix_rate
				var onda = (sin(fases[n] * TAU) * 0.24 + sin(fases_oct[n] * TAU) * 0.10) * env
				var pan = -0.25 + 0.25 * float(n)
				m_l += onda * (1.0 - maxf(0.0, pan))
				m_r += onda * (1.0 + minf(0.0, pan))
			playback.push_frame(Vector2(m_l, m_r))
	else:
		# Deslizamiento suave tipo polvo de estrellas
		var f0 = 659.25 * pitch
		var f1 = 987.77 * pitch
		var fase_l = 0.0
		var fase_r = 0.0
		var fase_brillo = 0.0
		for i in range(total):
			var t_sec = float(i) / stream.mix_rate
			var t_val = float(i) / float(total)
			var freq = lerp(f0, f1, t_val * t_val)
			var ataque = minf(1.0, t_sec / 0.008)
			var env = ataque * exp(-t_sec * 20.0)
			fase_l += (freq - 1.8) / stream.mix_rate
			fase_r += (freq + 1.8) / stream.mix_rate
			fase_brillo += (freq * 2.0) / stream.mix_rate
			var brillo = sin(fase_brillo * TAU) * 0.12 * env
			var m_l = sin(fase_l * TAU) * 0.26 * env + brillo
			var m_r = sin(fase_r * TAU) * 0.26 * env + brillo
			playback.push_frame(Vector2(m_l, m_r))

	get_tree().create_timer(0.36 if encajo else 0.24).timeout.connect(player.queue_free)

func tocar_sonido_victoria():
	if not sonido_activo:
		return
	var player = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 44100.0
	stream.buffer_length = 1.5
	player.stream = stream
	player.volume_db = -9.0
	add_child(player)
	player.play()

	var playback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	# Cascada cósmica polifónica (celesta/estrellitas en acorde Maj9)
	var notas = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51, 1567.98, 2093.00]
	var paso = 0.075
	var duracion = 1.35
	var total = min(int(stream.mix_rate * duracion), playback.get_frames_available())
	var fases = []
	var fases_oct = []
	for _n in notas:
		fases.append(0.0)
		fases_oct.append(0.0)

	for i in range(total):
		var t_sec = float(i) / stream.mix_rate
		var m_l = 0.0
		var m_r = 0.0
		for idx in range(notas.size()):
			var dt = t_sec - float(idx) * paso
			if dt < 0.0:
				continue
			var ataque = minf(1.0, dt / 0.006)
			var decaimiento = 3.2 if idx >= notas.size() - 2 else 5.2
			var env = ataque * exp(-dt * decaimiento)
			var freq: float = notas[idx]
			fases[idx] += freq / stream.mix_rate
			fases_oct[idx] += (freq * 2.0) / stream.mix_rate
			var shimmer = 1.0 + 0.06 * sin(dt * 18.0)
			var onda = (sin(fases[idx] * TAU) * 0.16 + sin(fases_oct[idx] * TAU) * 0.065) * env * shimmer
			var pan = lerp(-0.35, 0.35, float(idx) / float(notas.size() - 1))
			m_l += onda * (1.0 - maxf(0.0, pan))
			m_r += onda * (1.0 + minf(0.0, pan))
		playback.push_frame(Vector2(clampf(m_l, -0.9, 0.9), clampf(m_r, -0.9, 0.9)))

	get_tree().create_timer(1.55).timeout.connect(player.queue_free)

func guardar_progreso():
	var config = ConfigFile.new()
	config.set_value("juego", "version", 2)
	config.set_value("juego", "completados", completados.keys())
	config.set_value("juego", "idioma", idioma)
	config.set_value("juego", "sonido", sonido_activo)
	config.set_value("juego", "mejores", mejores_movs)

	var ruta_tmp = RUTA_GUARDADO + ".tmp"
	if config.save(ruta_tmp) != OK:
		return
	var abs_dest = ProjectSettings.globalize_path(RUTA_GUARDADO)
	var abs_tmp = ProjectSettings.globalize_path(ruta_tmp)
	var abs_bak = ProjectSettings.globalize_path(RUTA_GUARDADO + ".bak")
	if FileAccess.file_exists(RUTA_GUARDADO):
		DirAccess.rename_absolute(abs_dest, abs_bak)
	DirAccess.rename_absolute(abs_tmp, abs_dest)

func cargar_progreso():
	var config = ConfigFile.new()
	var cargado = false
	for ruta in [RUTA_GUARDADO, RUTA_GUARDADO + ".bak"]:
		if FileAccess.file_exists(ruta) and config.load(ruta) == OK:
			cargado = true
			break
	if not cargado:
		return

	var lista = config.get_value("juego", "completados", [])
	completados.clear()
	for i in lista:
		completados[int(i)] = true
	var lang = config.get_value("juego", "idioma", "es")
	idioma = lang if TEXTOS.has(lang) else "es"
	sonido_activo = bool(config.get_value("juego", "sonido", true))
	mejores_movs.clear()
	var guardados = config.get_value("juego", "mejores", {})
	if guardados is Dictionary:
		for k in guardados:
			mejores_movs[int(k)] = int(guardados[k])

func _al_presionar_vista():
	if won or mostrando_vista or not is_instance_valid(imagen_completa):
		return
	mostrando_vista = true
	tween_vista = create_tween()
	tween_vista.tween_property(imagen_completa, "modulate:a", 0.96, 0.15)
	tween_vista.tween_interval(1.1)
	tween_vista.tween_property(imagen_completa, "modulate:a", 0.0, 0.25)
	tween_vista.finished.connect(func(): mostrando_vista = false)

func cancelar_vista_previa():
	if tween_vista != null and tween_vista.is_valid():
		tween_vista.kill()
	mostrando_vista = false
	if is_instance_valid(imagen_completa):
		imagen_completa.modulate.a = 0.0

func crear_poligono_estrella(radio_ext: float, radio_int: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(8):
		var ang = i * PI / 4.0
		var r = radio_ext if i % 2 == 0 else radio_int
		pts.append(Vector2(cos(ang) * r, sin(ang) * r))
	return pts

func lanzar_brillos_victoria():
	var colores = [
		Color("#ffb4d8"),
		Color("#a6f3fe"),
		Color("#fff0a6"),
		Color("#d8b4ff"),
		Color("#ffffff")
	]
	var centro = board_offset + Vector2(BOARD_PX / 2.0, BOARD_PX / 2.0)

	for i in range(40):
		var estrella = Polygon2D.new()
		estrella.set_meta("brillo_victoria", true)
		estrella.z_as_relative = false
		estrella.z_index = 50
		estrella.color = colores[i % colores.size()]
		var tam = randf_range(12.0, 24.0)
		estrella.polygon = crear_poligono_estrella(tam, tam * 0.35)
		estrella.scale = Vector2(0.1, 0.1)

		var origen = centro
		var destino = centro
		if i % 2 == 0:
			var ang = randf_range(0.0, TAU)
			origen = centro + Vector2(cos(ang), sin(ang)) * randf_range(35.0, 145.0)
			destino = origen + Vector2(cos(ang), sin(ang)) * randf_range(130.0, 270.0)
		else:
			var lado = i % 4
			if lado == 0:
				origen = board_offset + Vector2(randf_range(0.0, BOARD_PX), 0.0)
				destino = origen + Vector2(randf_range(-45.0, 45.0), randf_range(-100.0, -40.0))
			elif lado == 1:
				origen = board_offset + Vector2(randf_range(0.0, BOARD_PX), BOARD_PX)
				destino = origen + Vector2(randf_range(-45.0, 45.0), randf_range(35.0, 95.0))
			elif lado == 2:
				origen = board_offset + Vector2(0.0, randf_range(0.0, BOARD_PX))
				destino = origen + Vector2(randf_range(-100.0, -40.0), randf_range(-45.0, 45.0))
			else:
				origen = board_offset + Vector2(BOARD_PX, randf_range(0.0, BOARD_PX))
				destino = origen + Vector2(randf_range(40.0, 100.0), randf_range(-45.0, 45.0))

		estrella.position = origen
		capa_juego.add_child(estrella)

		var retardo = randf_range(0.0, 0.25)
		var duracion = randf_range(1.0, 1.6)
		var escala_final = randf_range(0.9, 1.35)

		var tw_mov = estrella.create_tween()
		tw_mov.tween_property(estrella, "position", destino, duracion).set_delay(retardo).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		var tw_rot = estrella.create_tween()
		tw_rot.tween_property(estrella, "rotation", randf_range(-PI, PI), duracion).set_delay(retardo)

		var tw_esc = estrella.create_tween()
		tw_esc.tween_interval(retardo)
		tw_esc.tween_property(estrella, "scale", Vector2.ONE * escala_final, duracion * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_esc.tween_property(estrella, "modulate:a", 0.0, duracion * 0.5).set_delay(duracion * 0.25)
		tw_esc.tween_callback(estrella.queue_free)
