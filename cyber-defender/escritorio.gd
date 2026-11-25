extends Control
## Escritorio estilo Vista. Crea iconos, ventanas y barra de tareas por código.
## Las reglas del juego viven en Estado y Contenido; aquí solo se organiza la pantalla.

const MENU_ESCENA := "res://control.tscn"

var _fondo: ColorRect
var _capa_ventanas: Control
var _fila_tareas: HBoxContainer
var _lbl_recursos: Label
var _lbl_reloj: Label

var _correo: VentanaCorreo
var _turno: VentanaTurno
var _tienda: VentanaTienda
var _opciones: VentanaOpciones

var _ventanas: Array = []
var _boton_de := {}
var _foco: VentanaBase = null
var _acum := 0.0


func _ready() -> void:
	# Fondo decorativo: el filtro Ignore evita que intercepte clics.
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_actualizar_fondo()

	_construir_iconos()

	var pista := Label.new()
	pista.text = "Abre ✉ Correo para empezar tu turno."
	pista.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pista.position = Vector2(440, 20)
	pista.add_theme_font_size_override("font_size", 22)
	pista.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pista)

	_capa_ventanas = Control.new()
	_capa_ventanas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_ventanas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_capa_ventanas)

	_correo = VentanaCorreo.new()
	_correo.configurar("Correo", Vector2(780, 480))
	_registrar(_correo, Vector2(170, 36))
	_correo.incidente_solicitado.connect(_al_incidente)
	_correo.caso_resuelto.connect(_al_resolver_caso)

	_turno = VentanaTurno.new()
	_turno.configurar("Turno", Vector2(560, 430))
	_registrar(_turno, Vector2(210, 56))
	_turno.guardar_y_salir.connect(_volver_al_menu)

	_tienda = VentanaTienda.new()
	_tienda.configurar("Tienda", Vector2(560, 470))
	_registrar(_tienda, Vector2(260, 50))
	_tienda.fondo_cambiado.connect(_actualizar_fondo)

	_opciones = VentanaOpciones.new()
	_opciones.configurar("Opciones", Vector2(480, 290))
	_registrar(_opciones, Vector2(300, 110))

	_construir_barra_tareas()

	Estado.cambio_recursos.connect(_actualizar_recursos)
	Estado.cambio_turno.connect(_al_cambiar_turno)
	_actualizar_recursos()
	_actualizar_reloj()
	_splash_turno()


func _process(delta: float) -> void:
	_acum += delta
	if _acum >= 1.0:
		_acum = 0.0
		_actualizar_reloj()


# ---------------- Construcción ----------------
func _registrar(v: VentanaBase, pos: Vector2) -> void:
	_capa_ventanas.add_child(v)
	v.position = pos
	v.enfocada.connect(_al_enfocar)
	v.cerrada.connect(_al_cerrar)
	v.minimizada.connect(_al_minimizar)
	_ventanas.append(v)


func _construir_iconos() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(16, 16)
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	_icono(col, "✉", "Correo", func(): _abrir(_correo))
	_icono(col, "⏱", "Turno", func(): _abrir(_turno))
	_icono(col, "🛒", "Tienda", func(): _abrir(_tienda))
	_icono(col, "⚙", "Opciones", func(): _abrir(_opciones))


func _icono(padre: Control, simbolo: String, nombre: String, accion: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.text = "%s\n%s" % [simbolo, nombre]
	b.custom_minimum_size = Vector2(92, 78)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("outline_size", 4)
	b.pressed.connect(accion)
	padre.add_child(b)


func _construir_barra_tareas() -> void:
	var barra := PanelContainer.new()
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_top = -44
	barra.offset_bottom = 0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.06, 0.18, 0.28, 0.94)
	est.border_color = Color(0.7, 0.9, 1.0, 0.6)
	est.border_width_top = 2
	est.content_margin_left = 6
	est.content_margin_right = 10
	barra.add_theme_stylebox_override("panel", est)
	add_child(barra)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	barra.add_child(fila)

	var inicio := MenuButton.new()
	inicio.text = "⊞ Inicio"
	inicio.custom_minimum_size = Vector2(100, 0)
	var popup := inicio.get_popup()
	popup.add_item("Guardar partida", 0)
	popup.add_item("Guardar y volver al menú", 1)
	popup.add_item("Salir del juego", 2)
	popup.id_pressed.connect(_menu_inicio)
	fila.add_child(inicio)

	_fila_tareas = HBoxContainer.new()
	_fila_tareas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fila_tareas.add_theme_constant_override("separation", 4)
	fila.add_child(_fila_tareas)

	_lbl_recursos = Label.new()
	_lbl_recursos.add_theme_color_override("font_color", Color.WHITE)
	fila.add_child(_lbl_recursos)
	_lbl_reloj = Label.new()
	_lbl_reloj.add_theme_color_override("font_color", Color.WHITE)
	fila.add_child(_lbl_reloj)


# ---------------- Ventanas y barra de tareas ----------------
func _abrir(v: VentanaBase) -> void:
	if not v.abierta:
		v.abrir()
		_crear_boton_tarea(v)
	elif not v.visible:
		v.restaurar()
	else:
		v.enfocar()
	_actualizar_tareas()


func _crear_boton_tarea(v: VentanaBase) -> void:
	var b := Button.new()
	b.text = v.titulo
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(110, 0)
	b.pressed.connect(_clic_tarea.bind(v))
	_fila_tareas.add_child(b)
	_boton_de[v] = b


func _clic_tarea(v: VentanaBase) -> void:
	if v.visible and _foco == v:
		v.minimizar()
	else:
		v.restaurar()
	_actualizar_tareas()


func _al_enfocar(v: VentanaBase) -> void:
	_foco = v
	_actualizar_tareas()


func _al_minimizar(v: VentanaBase) -> void:
	if _foco == v:
		_foco = null
	_actualizar_tareas()


func _al_cerrar(v: VentanaBase) -> void:
	if _foco == v:
		_foco = null
	if _boton_de.has(v):
		_boton_de[v].queue_free()
		_boton_de.erase(v)
	_actualizar_tareas()


func _actualizar_tareas() -> void:
	for v in _boton_de:
		_boton_de[v].set_pressed_no_signal(v.visible and _foco == v)


func _menu_inicio(id: int) -> void:
	match id:
		0:
			Estado.guardar()
		1:
			_volver_al_menu()
		2:
			Estado.guardar()
			get_tree().quit()


func _volver_al_menu() -> void:
	Estado.guardar()
	get_tree().change_scene_to_file(MENU_ESCENA)


# ---------------- Estado visible ----------------
func _actualizar_fondo() -> void:
	_fondo.color = VentanaTienda.color_fondo(Estado.fondo_activo)


func _actualizar_recursos() -> void:
	_lbl_recursos.text = "Turno %d  ·  Nivel %d  ·  %d créditos" % [Estado.turno, Estado.nivel(), Estado.creditos]


func _actualizar_reloj() -> void:
	var t := Time.get_time_dict_from_system()
	_lbl_reloj.text = "%02d:%02d" % [t["hour"], t["minute"]]


func _al_cambiar_turno() -> void:
	_actualizar_recursos()
	if not Estado.turno_cerrado:
		_splash_turno()
	if _turno.visible:
		_turno.refrescar()
	if _correo.visible:
		_correo.al_abrir()


func _al_resolver_caso(_id: String) -> void:
	if _turno.abierta:
		_turno.refrescar()


# ---------------- Pantalla de inicio de turno ----------------
func _splash_turno() -> void:
	var capa := ColorRect.new()
	capa.color = Color.BLACK
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(capa)
	var l := Label.new()
	l.text = "TURNO %d\n08:00\n\n%s" % [Estado.turno, "Bienvenido, técnico. Comienza tu turno %d." % Estado.turno]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(0.8, 1.0, 0.85))
	capa.add_child(l)
	capa.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(capa, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.4)
	tw.tween_property(capa, "modulate:a", 0.0, 0.5)
	tw.tween_callback(capa.queue_free)


# ---------------- Incidentes ----------------
func _al_incidente(caso: Dictionary, _motivo: String) -> void:
	if Estado.incidente_pendiente != "":
		return
	var inc := Incidente.new()
	add_child(inc)
	inc.terminado.connect(_incidente_terminado)
	inc.iniciar(caso)


func _incidente_terminado(caso_id: String) -> void:
	_correo.resolver_por_incidente(caso_id)
