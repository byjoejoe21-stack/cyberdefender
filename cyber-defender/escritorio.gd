extends Control
## Escritorio estilo Vista. Crea iconos, ventanas y barra de tareas por código.
## Las reglas viven en Estado/Contenido/Historia; aquí solo se organiza la pantalla.

const MENU_ESCENA := "res://control.tscn"

var _fondo: ColorRect
var _papel: TextureRect
var _capa_ventanas: Control
var _capa_popups: Control
var _fx: GlitchFx
var _avisos: Notificaciones
var _fila_tareas: HBoxContainer
var _lbl_recursos: Label
var _lbl_racha: Label
var _lbl_reloj: Label
var _barra_glitch: ProgressBar
var _estilo_glitch: StyleBoxFlat
var _btn_chat: Button

var _correo: VentanaCorreo
var _turno: VentanaTurno
var _tienda: VentanaTienda
var _chat: VentanaChat
var _logros: VentanaLogros
var _opciones: VentanaOpciones

var _ventanas: Array = []
var _boton_de := {}
var _foco: VentanaBase = null
var _en_incidente := false
var _t_chat: Timer
var _t_popup: Timer


func _ready() -> void:
	# Fondo decorativo: el filtro Ignore evita que intercepte clics.
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_papel = TextureRect.new()
	_papel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_papel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_papel.texture = Iconos.cargar("fondo")
	add_child(_papel)
	_actualizar_fondo()

	_construir_iconos()

	var pista := Label.new()
	pista.text = "Abre Correo para empezar tu turno."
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
	_correo.configurar("Correo", Vector2(780, 480), Iconos.cargar("correo"))
	_registrar(_correo, Vector2(170, 36))
	_correo.incidente_solicitado.connect(_al_incidente)
	_correo.caso_resuelto.connect(_al_resolver_caso)

	_turno = VentanaTurno.new()
	_turno.configurar("Turno", Vector2(580, 450), Iconos.cargar("turno"))
	_registrar(_turno, Vector2(210, 56))
	_turno.guardar_y_salir.connect(_volver_al_menu)

	_tienda = VentanaTienda.new()
	_tienda.configurar("Tienda", Vector2(560, 470), Iconos.cargar("tienda"))
	_registrar(_tienda, Vector2(260, 50))
	_tienda.fondo_cambiado.connect(_actualizar_fondo)

	_chat = VentanaChat.new()
	_chat.configurar("Mensajes", Vector2(460, 420), Iconos.cargar("chat"))
	_registrar(_chat, Vector2(330, 70))
	_chat.no_leidos_cambio.connect(_actualizar_chat)

	_logros = VentanaLogros.new()
	_logros.configurar("Logros", Vector2(520, 460), Iconos.cargar("logros"))
	_registrar(_logros, Vector2(280, 40))

	_opciones = VentanaOpciones.new()
	_opciones.configurar("Opciones", Vector2(480, 350), Iconos.cargar("opciones"))
	_registrar(_opciones, Vector2(300, 90))

	_capa_popups = Control.new()
	_capa_popups.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_capa_popups)

	_fx = GlitchFx.new()
	add_child(_fx)

	_construir_barra_tareas()

	_avisos = Notificaciones.new()
	add_child(_avisos)

	Estado.cambio_recursos.connect(_actualizar_recursos)
	Estado.cambio_turno.connect(_al_cambiar_turno)
	Estado.cambio_glitch.connect(_al_cambiar_glitch)
	Estado.aviso.connect(_al_aviso)
	Estado.logro_desbloqueado.connect(_al_logro)

	# Temporizadores: mensajes del chat y popups trampa.
	_t_chat = Timer.new()
	_t_chat.wait_time = 9.0
	_t_chat.timeout.connect(_revisar_chat)
	add_child(_t_chat)
	_t_chat.start()
	_t_popup = Timer.new()
	_t_popup.one_shot = true
	_t_popup.timeout.connect(_lanzar_popup)
	add_child(_t_popup)
	_programar_popup()
	# Glitch gana acceso poco a poco mientras dudas (solo con el temporizador activado).
	var t_deriva := Timer.new()
	t_deriva.wait_time = 20.0
	t_deriva.timeout.connect(_deriva_glitch)
	add_child(t_deriva)
	t_deriva.start()

	_actualizar_recursos()
	_actualizar_glitch()
	_splash_turno()
	Audio.musica("oficina")
	Audio.segun_glitch(Estado.acceso_glitch)
	get_tree().create_timer(3.0).timeout.connect(_revisar_chat)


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
	col.position = Vector2(12, 12)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_icono(col, "correo", "Correo", func(): _abrir(_correo))
	_icono(col, "turno", "Turno", func(): _abrir(_turno))
	_icono(col, "tienda", "Tienda", func(): _abrir(_tienda))
	_btn_chat = _icono(col, "chat", "Mensajes", func(): _abrir(_chat))
	_icono(col, "logros", "Logros", func(): _abrir(_logros))
	_icono(col, "opciones", "Opciones", func(): _abrir(_opciones))


func _icono(padre: Control, nombre_icono: String, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.text = texto
	b.icon = Iconos.cargar(nombre_icono)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 46)
	b.custom_minimum_size = Vector2(96, 76)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("outline_size", 4)
	b.pressed.connect(accion)
	b.pressed.connect(Audio.sfx.bind("clic", -4.0))
	padre.add_child(b)
	return b


func _construir_barra_tareas() -> void:
	var barra := PanelContainer.new()
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_top = -44
	barra.offset_bottom = 0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.15, 0.25, 0.95)
	est.border_color = Color(0.7, 0.9, 1.0, 0.6)
	est.border_width_top = 2
	est.content_margin_left = 6
	est.content_margin_right = 10
	barra.add_theme_stylebox_override("panel", est)
	add_child(barra)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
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

	# Medidor de Glitch: sube con los errores y baja con los aciertos.
	var etiqueta := Label.new()
	etiqueta.text = "GLITCH"
	etiqueta.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	fila.add_child(etiqueta)
	_barra_glitch = ProgressBar.new()
	_barra_glitch.custom_minimum_size = Vector2(130, 16)
	_barra_glitch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_glitch.show_percentage = false
	_barra_glitch.max_value = 100.0
	_estilo_glitch = StyleBoxFlat.new()
	_estilo_glitch.set_corner_radius_all(3)
	_barra_glitch.add_theme_stylebox_override("fill", _estilo_glitch)
	fila.add_child(_barra_glitch)

	_lbl_racha = Label.new()
	_lbl_racha.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	fila.add_child(_lbl_racha)
	_lbl_recursos = Label.new()
	_lbl_recursos.add_theme_color_override("font_color", Color.WHITE)
	fila.add_child(_lbl_recursos)
	_lbl_reloj = Label.new()
	_lbl_reloj.add_theme_color_override("font_color", Color(0.7, 0.95, 1.0))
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
	b.icon = v.icono
	b.add_theme_constant_override("icon_max_width", 18)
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
			_avisos.mostrar("Partida guardada", "Tu progreso está a salvo.", "info", 2.5)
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
	var c: Color = VentanaTienda.color_fondo(Estado.fondo_activo)
	_fondo.color = c
	# El fondo "vista" se ve tal cual; los demás tiñen la imagen con su color.
	_papel.self_modulate = Color.WHITE if Estado.fondo_activo == "vista" else c.lerp(Color.WHITE, 0.55)


func _actualizar_recursos() -> void:
	_lbl_recursos.text = "Nv %d %s · %d cr" % [Estado.nivel(), Estado.rango(), Estado.creditos]
	_lbl_racha.text = ("🔥 ×%.2f" % Estado.mult_racha()) if Estado.racha > 0 else ""
	_lbl_reloj.text = "T%d · %s" % [Estado.turno, Estado.hora_texto()]


func _actualizar_glitch() -> void:
	var a := Estado.acceso_glitch
	_barra_glitch.value = a
	# Verde -> amarillo -> rojo según el acceso.
	_estilo_glitch.bg_color = Color(0.3, 1.0, 0.4).lerp(Color(1.0, 0.25, 0.2), clampf(a / 100.0, 0.0, 1.0))


func _actualizar_chat(cantidad: int) -> void:
	_btn_chat.text = "Mensajes (%d)" % cantidad if cantidad > 0 else "Mensajes"


func _al_cambiar_turno() -> void:
	_actualizar_recursos()
	if not Estado.turno_cerrado and Estado.modo == "historia":
		_splash_turno()
	if _turno.visible:
		_turno.refrescar()
	if _correo.visible:
		_correo.al_abrir()


func _al_cambiar_glitch() -> void:
	_actualizar_glitch()
	Audio.segun_glitch(Estado.acceso_glitch)
	if Estado.acceso_glitch >= 100.0 and not _en_incidente and Estado.incidente_pendiente == "":
		_toma_de_control()


func _al_resolver_caso(_id: String) -> void:
	if _turno.abierta:
		_turno.refrescar()


func _al_aviso(titulo: String, texto: String) -> void:
	_avisos.mostrar(titulo, texto, "logro" if titulo.begins_with("Logro") else "info", 5.0)


func _al_logro(_id: String) -> void:
	Audio.sfx("logro")
	if _logros.visible:
		_logros.al_abrir()


# ---------------- Pantalla de inicio de turno ----------------
func _splash_turno() -> void:
	Audio.sfx("turno")
	var capa := ColorRect.new()
	capa.color = Color.BLACK
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(capa)
	var l := Label.new()
	l.text = "TURNO %d\n%s\n\nBienvenido, técnico. Comienza tu turno %d." % [Estado.turno, Estado.hora_texto(), Estado.turno]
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


# ---------------- Chat de la historia ----------------
func _revisar_chat() -> void:
	if _en_incidente:
		return
	var m: Dictionary = Historia.siguiente_pendiente()
	if m.is_empty():
		return
	Estado.mensajes_vistos[m["id"]] = Estado.mensajes_vistos.size() + 1
	Estado.guardar()
	_chat.recibir()
	var es_glitch: bool = m["de"] == "GLITCH"
	_avisos.mostrar(str(m["de"]), str(m["texto"]), "glitch" if es_glitch else "mensaje", 5.5)
	Audio.sfx("glitch" if es_glitch else "mensaje", -4.0)


func _deriva_glitch() -> void:
	if Estado.sin_temporizador or _en_incidente or Estado.turno_cerrado:
		return
	# Solo sube hasta 85 %: la toma de control siempre llega por errores, no por esperar.
	if Estado.acceso_glitch < 85.0:
		Estado.sumar_glitch(1.5)


# ---------------- Popups trampa ----------------
func _programar_popup() -> void:
	_t_popup.start(randf_range(40.0, 85.0))


func _lanzar_popup() -> void:
	# No molesta durante incidentes, ni si ya hay un popup en pantalla.
	if _en_incidente or _capa_popups.get_child_count() > 0:
		_programar_popup()
		return
	var p := PopupTrampa.new()
	_capa_popups.add_child(p)
	p.iniciar(randi())
	p.position = Vector2(randf_range(160, maxf(size.x - 430, 200)), randf_range(70, maxf(size.y - 300, 120)))
	p.resuelto.connect(_resultado_popup)
	Audio.sfx("alerta")


func _resultado_popup(resultado: String) -> void:
	match resultado:
		"cerro_trampa":
			Estado.ganar(10, 8)
			Estado.stat_sumar("popups_ok")
			_avisos.mostrar("¡Bien!", "Cerraste una ventana trampa con la ✕. +10 créditos.", "glitch", 3.5)
			Audio.sfx("acierto")
		"cayo":
			Estado.stat_sumar("trampas")
			Estado.racha = 0
			Estado.sumar_glitch(10.0)
			_avisos.mostrar("Era una trampa", "El botón grande era el cebo. Glitch ganó acceso y perdiste tu racha.", "alerta", 5.0)
			Audio.sfx("error")
		"acepto_legit":
			Estado.ganar(5, 3)
		_:
			pass
	Estado.evaluar_logros()
	Estado.cambio_recursos.emit()
	_programar_popup()


# ---------------- Incidentes ----------------
func _al_incidente(caso: Dictionary, _motivo: String) -> void:
	_lanzar_incidente(caso)


func _lanzar_incidente(caso: Dictionary) -> void:
	if _en_incidente or Estado.incidente_pendiente != "":
		return
	_en_incidente = true
	var inc := Incidente.new()
	add_child(inc)
	inc.terminado.connect(_incidente_terminado)
	inc.iniciar(caso)


func _toma_de_control() -> void:
	## Glitch llegó al 100 %: incidente especial que hay que contener.
	var tipo := "adjunto" if randf() < 0.5 else "contrasena"
	var caso := {
		"id": "glitch_%d" % Time.get_ticks_msec(),
		"glitch": true,
		"remitente": "GLITCH",
		"direccion": "pixi@sistema.local",
		"adjunto": "pixi_v1.exe",
		"incidente": tipo,
		"sospechoso": true,
		"explicacion": "Glitch aprovechó los errores acumulados para tomar el control. Cada decisión equivocada le dio acceso; cada acierto se lo quita.",
	}
	_lanzar_incidente(caso)


func _incidente_terminado(caso_id: String, sin_fallos: bool) -> void:
	_en_incidente = false
	Estado.stat_sumar("incidentes")
	if sin_fallos:
		Estado.stat_sumar("sin_ayuda")
	if caso_id.begins_with("glitch_"):
		Estado.acceso_glitch = 40.0
		Estado.stat_sumar("glitch_vencido")
		_avisos.mostrar("Glitch contenido", "Su acceso bajó al 40 %. Vigila tus decisiones.", "glitch", 4.5)
		Estado.sumar_glitch(0.0)
	else:
		_correo.resolver_por_incidente(caso_id)
	Estado.evaluar_logros()
	Audio.segun_glitch(Estado.acceso_glitch)
	if Estado.acceso_glitch < 55.0:
		Audio.musica("oficina")
