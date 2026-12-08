class_name VentanaBase
extends PanelContainer
## Ventana estilo Windows Vista/Aero hecha por código.
## Las ventanas concretas (correo, tienda...) heredan de esta clase y
## solo rellenan "contenido" en _construir_contenido().

signal cerrada(ventana)
signal minimizada(ventana)
signal enfocada(ventana)

var titulo := "Ventana"
var tamano := Vector2(520, 340)
var icono: Texture2D = null   # icono opcional de la barra de título
var abierta := false          # true mientras esté abierta o minimizada
var contenido: VBoxContainer  # aquí van los controles propios de cada ventana

var _barra: PanelContainer
var _etiqueta: Label
var _arrastrando := false
var _desplazamiento := Vector2.ZERO


func configurar(t: String, tam: Vector2, ico: Texture2D = null) -> void:
	titulo = t
	tamano = tam
	icono = ico


func _ready() -> void:
	custom_minimum_size = tamano
	size = tamano
	visible = false

	# Marco translúcido de la ventana.
	var marco := StyleBoxFlat.new()
	marco.bg_color = Color(0.72, 0.86, 0.93, 0.93)
	marco.set_border_width_all(2)
	marco.border_color = Color(1, 1, 1, 0.85)
	marco.set_corner_radius_all(9)
	marco.shadow_color = Color(0, 0, 0, 0.35)
	marco.shadow_size = 8
	marco.content_margin_left = 6
	marco.content_margin_right = 6
	marco.content_margin_top = 4
	marco.content_margin_bottom = 6
	add_theme_stylebox_override("panel", marco)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 4)
	add_child(columna)

	# Barra de título con nombre y botones.
	_barra = PanelContainer.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.62, 0.84, 0.98, 0.97))
	grad.set_color(1, Color(0.28, 0.58, 0.84, 0.97))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 8
	tex.height = 32
	var estilo_barra := StyleBoxTexture.new()
	estilo_barra.texture = tex
	estilo_barra.content_margin_left = 8
	estilo_barra.content_margin_right = 3
	estilo_barra.content_margin_top = 2
	estilo_barra.content_margin_bottom = 2
	_barra.add_theme_stylebox_override("panel", estilo_barra)
	columna.add_child(_barra)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	_barra.add_child(fila)

	if icono != null:
		var ico := TextureRect.new()
		ico.texture = icono
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(ico)

	_etiqueta = Label.new()
	_etiqueta.text = titulo
	_etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etiqueta.add_theme_color_override("font_color", Color(0.05, 0.15, 0.25))
	_etiqueta.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.8))
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_PASS
	fila.add_child(_etiqueta)

	var b_min := Button.new()
	b_min.text = "–"
	b_min.tooltip_text = "Minimizar"
	b_min.custom_minimum_size = Vector2(32, 24)
	b_min.pressed.connect(minimizar)
	fila.add_child(b_min)

	var b_cerrar := Button.new()
	b_cerrar.text = "✕"
	b_cerrar.tooltip_text = "Cerrar"
	b_cerrar.custom_minimum_size = Vector2(40, 24)
	b_cerrar.add_theme_color_override("font_color", Color(0.7, 0.05, 0.05))
	b_cerrar.pressed.connect(cerrar)
	fila.add_child(b_cerrar)

	_barra.gui_input.connect(_en_barra)

	# Zona de contenido: panel claro con texto oscuro.
	var interior := PanelContainer.new()
	interior.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var estilo_int := StyleBoxFlat.new()
	estilo_int.bg_color = Color(0.96, 0.98, 1.0, 1.0)
	estilo_int.set_corner_radius_all(4)
	estilo_int.set_content_margin_all(10)
	interior.add_theme_stylebox_override("panel", estilo_int)
	interior.theme = _tema_interior()
	columna.add_child(interior)

	contenido = VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 8)
	interior.add_child(contenido)

	_construir_contenido()


func _tema_interior() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", Color(0.08, 0.12, 0.2))
	t.set_color("default_color", "RichTextLabel", Color(0.08, 0.12, 0.2))
	t.set_color("font_color", "CheckBox", Color(0.08, 0.12, 0.2))
	t.set_color("font_color", "ItemList", Color(0.08, 0.12, 0.2))
	return t


## Las ventanas hijas sobrescriben esta función.
func _construir_contenido() -> void:
	pass


## Las ventanas hijas sobrescriben esta función: se llama cada vez que se abre.
func al_abrir() -> void:
	pass


func abrir() -> void:
	abierta = true
	visible = true
	al_abrir()
	enfocar()
	Audio.sfx("abrir", -6.0)
	# Pequeña animación de aparición.
	pivot_offset = size / 2.0
	scale = Vector2(0.93, 0.93)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.14)


func cerrar() -> void:
	abierta = false
	visible = false
	Audio.sfx("cerrar", -6.0)
	cerrada.emit(self)


func minimizar() -> void:
	visible = false
	minimizada.emit(self)


func restaurar() -> void:
	visible = true
	modulate.a = 1.0
	scale = Vector2.ONE
	enfocar()


func enfocar() -> void:
	move_to_front()
	enfocada.emit(self)


func _en_barra(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_arrastrando = ev.pressed
		_desplazamiento = get_local_mouse_position()
		enfocar()
	elif ev is InputEventMouseMotion and _arrastrando:
		var padre := get_parent_control()
		if padre == null:
			return
		var destino := padre.get_local_mouse_position() - _desplazamiento
		# Evita perder la ventana fuera de la pantalla.
		destino.x = clampf(destino.x, -size.x + 120.0, padre.size.x - 120.0)
		destino.y = clampf(destino.y, 0.0, padre.size.y - 90.0)
		position = destino


func _input(ev: InputEvent) -> void:
	# Enfoca la ventana si se hace clic en cualquier parte de ella.
	if not visible:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var bajo := get_viewport().gui_get_hovered_control()
		if bajo != null and (bajo == self or is_ancestor_of(bajo)):
			enfocar()
