class_name Incidente
extends Control
## Pantalla de incidente: sobresalto + minijuego de recuperación + explicación.
## Fallar reinicia el minijuego con más ayuda; nunca borra la partida.

signal terminado(caso_id: String, sin_fallos: bool)

const TIEMPO_LIMITE := 75.0

var _caso: Dictionary = {}
var _ayuda := 0
var _con_tiempo := false
var _tiempo := 0.0

var _fondo: ColorRect
var _centro: CenterContainer
var _capa_susto: Control
var _cara: CaraPixel
var _lbl_susto: Label
var _panel: PanelContainer
var _caja: VBoxContainer
var _lbl_titulo: Label
var _barra_tiempo: ProgressBar
var _lbl_aviso: Label
var _zona_juego: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_fondo = ColorRect.new()
	_fondo.color = Color(0.02, 0.0, 0.05, 0.9)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)

	# Capa del sobresalto (cara + texto grande).
	_capa_susto = CenterContainer.new()
	_capa_susto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_susto.visible = false
	add_child(_capa_susto)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_capa_susto.add_child(col)
	_cara = CaraPixel.new()
	_cara.custom_minimum_size = Vector2(280, 280)
	col.add_child(_cara)
	_lbl_susto = Label.new()
	_lbl_susto.text = "ACCESO COMPROMETIDO"
	_lbl_susto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_susto.add_theme_font_size_override("font_size", 40)
	_lbl_susto.add_theme_color_override("font_color", Color(1, 0.2, 0.2))
	col.add_child(_lbl_susto)

	# Panel de recuperación.
	_centro = CenterContainer.new()
	_centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_centro.visible = false
	add_child(_centro)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(740, 470)
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.95, 0.97, 1.0)
	est.set_border_width_all(3)
	est.border_color = Color(0.8, 0.15, 0.15)
	est.set_corner_radius_all(8)
	est.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", est)
	var tema := Theme.new()
	tema.set_color("font_color", "Label", Color(0.08, 0.12, 0.2))
	tema.set_color("font_color", "ItemList", Color(0.08, 0.12, 0.2))
	_panel.theme = tema
	_centro.add_child(_panel)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 8)
	_panel.add_child(_caja)

	_lbl_titulo = Label.new()
	_lbl_titulo.add_theme_font_size_override("font_size", 20)
	_caja.add_child(_lbl_titulo)

	_barra_tiempo = ProgressBar.new()
	_barra_tiempo.max_value = TIEMPO_LIMITE
	_barra_tiempo.show_percentage = false
	_barra_tiempo.custom_minimum_size = Vector2(0, 12)
	_caja.add_child(_barra_tiempo)

	_lbl_aviso = Label.new()
	_lbl_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_aviso.add_theme_color_override("font_color", Color(0.7, 0.1, 0.1))
	_caja.add_child(_lbl_aviso)

	_zona_juego = VBoxContainer.new()
	_zona_juego.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caja.add_child(_zona_juego)


func iniciar(caso: Dictionary) -> void:
	_caso = caso
	_ayuda = 0
	await _secuencia_susto()
	_empezar_recuperacion()


func _process(delta: float) -> void:
	if not _con_tiempo:
		return
	_tiempo -= delta
	_barra_tiempo.value = maxf(_tiempo, 0.0)
	if _tiempo <= 0.0:
		_con_tiempo = false
		_fallar("Se acabó el tiempo. Reinicio con más ayuda; en Opciones puedes desactivar el temporizador.")


# ---------------- Sobresalto ----------------
func _secuencia_susto() -> void:
	Estado.incidente_pendiente = str(_caso["id"])
	_capa_susto.visible = true
	Audio.musica("tension")
	if Estado.sustos_activos:
		Audio.sfx("susto")
		# Interferencias: destellos, cursor falso y ventanas de error.
		_cara.visible = true
		_cara.deformacion = 0.9
		_lbl_susto.text = "ACCESO COMPROMETIDO"
		var tw := create_tween().set_loops(8)
		tw.tween_property(_fondo, "color", Color(0.5, 0.0, 0.0, 0.95), 0.08)
		tw.tween_property(_fondo, "color", Color(0.02, 0.0, 0.05, 0.9), 0.1)
		_lanzar_cursor_falso()
		var avisos := _lanzar_ventanas_error()
		await get_tree().create_timer(1.8).timeout
		for a in avisos:
			a.queue_free()
		tw.kill()
		_fondo.color = Color(0.02, 0.0, 0.05, 0.9)
	else:
		# Versión suave: sin cara, sin destellos, solo el mensaje.
		Audio.sfx("alerta")
		_cara.visible = false
		_lbl_susto.text = "Acceso comprometido\nSe activó un incidente de seguridad."
		_lbl_susto.add_theme_font_size_override("font_size", 28)
		await get_tree().create_timer(1.5).timeout
	_capa_susto.visible = false


func _lanzar_cursor_falso() -> void:
	var c := Label.new()
	c.text = "➤"
	c.add_theme_font_size_override("font_size", 34)
	c.add_theme_color_override("font_color", Color.WHITE)
	c.position = Vector2(80, 80)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var tw := create_tween()
	for _i in range(6):
		tw.tween_property(c, "position", Vector2(randf() * maxf(size.x - 60, 100), randf() * maxf(size.y - 60, 100)), 0.28)
	tw.tween_callback(c.queue_free)


func _lanzar_ventanas_error() -> Array:
	var lista := []
	for i in range(3):
		var p := PanelContainer.new()
		var l := Label.new()
		l.text = "⚠ Error del sistema (0x%04X)" % randi_range(4096, 65535)
		p.add_child(l)
		p.position = Vector2(randf() * maxf(size.x - 300, 50), randf() * maxf(size.y - 100, 50))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		lista.append(p)
	return lista


# ---------------- Recuperación ----------------
func _empezar_recuperacion() -> void:
	_centro.visible = true
	for h in _zona_juego.get_children():
		h.queue_free()
	_lbl_aviso.text = ""
	_con_tiempo = not Estado.sin_temporizador
	_barra_tiempo.visible = _con_tiempo
	_tiempo = TIEMPO_LIMITE

	var tipo := str(_caso.get("incidente", ""))
	if tipo == "contrasena":
		_lbl_titulo.text = "Recuperación: contraseña expuesta"
		var r := RecContrasena.new()
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_zona_juego.add_child(r)
		r.configurar(_caso, _ayuda)
		r.acierto.connect(_ganar)
		r.fallo.connect(_fallar)
	else:
		_lbl_titulo.text = "Recuperación: contención de un archivo malicioso"
		var r2 := RecAdjunto.new()
		r2.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_zona_juego.add_child(r2)
		r2.configurar(_caso, _ayuda)
		r2.acierto.connect(_ganar)
		r2.fallo.connect(_fallar)


func _fallar(motivo: String) -> void:
	# Fallar no borra nada: se reinicia el minijuego con una ayuda más.
	_con_tiempo = false
	_ayuda += 1
	Audio.sfx("error")
	_empezar_recuperacion()
	_lbl_aviso.text = "No salió bien: %s\nHe reiniciado el incidente con más ayuda (nivel %d)." % [motivo, _ayuda]


func _ganar() -> void:
	_con_tiempo = false
	for h in _zona_juego.get_children():
		h.queue_free()
	_barra_tiempo.visible = false
	_lbl_titulo.text = "Incidente contenido"
	_lbl_aviso.text = ""

	var expl := Label.new()
	expl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Audio.sfx("acierto")
	if bool(_caso.get("glitch", false)):
		expl.text = "%s\n\nContuviste a Glitch. Su acceso baja, pero volverá a crecer si cometes errores. Conservas todos tus créditos, tu experiencia y tus mejoras." % str(_caso["explicacion"])
	else:
		expl.text = "%s\n\nComo abriste el adjunto o enlace antes de verificar, la recompensa de este caso se reduce a la mitad. Conservas tus créditos, tu experiencia y tus mejoras." % str(_caso["explicacion"])
	_zona_juego.add_child(expl)

	var b := Button.new()
	b.text = "Continuar"
	b.pressed.connect(_terminar)
	_zona_juego.add_child(b)


func _terminar() -> void:
	Estado.incidente_pendiente = ""
	terminado.emit(str(_caso["id"]), _ayuda == 0)
	queue_free()
