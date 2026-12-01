class_name VentanaOpciones
extends VentanaBase
## Ajustes de accesibilidad: sustos, volumen y modo sin temporizador.
## Se usa tanto en el escritorio como (como ventana flotante) desde el menú.

var _chk_sustos: CheckBox
var _chk_sin_tiempo: CheckBox
var _barra_volumen: HSlider
var _lbl_volumen: Label
var _barra_musica: HSlider
var _lbl_musica: Label


func _construir_contenido() -> void:
	var t := Label.new()
	t.text = "Accesibilidad y sonido"
	t.add_theme_font_size_override("font_size", 18)
	contenido.add_child(t)

	_chk_sustos = CheckBox.new()
	_chk_sustos.text = "Permitir sobresaltos (cara pixelada y destellos)"
	_chk_sustos.toggled.connect(_cambiar_sustos)
	contenido.add_child(_chk_sustos)

	_chk_sin_tiempo = CheckBox.new()
	_chk_sin_tiempo.text = "Incidentes sin temporizador"
	_chk_sin_tiempo.toggled.connect(_cambiar_sin_tiempo)
	contenido.add_child(_chk_sin_tiempo)

	_lbl_volumen = Label.new()
	contenido.add_child(_lbl_volumen)
	_barra_volumen = HSlider.new()
	_barra_volumen.min_value = 0.0
	_barra_volumen.max_value = 1.0
	_barra_volumen.step = 0.05
	_barra_volumen.value_changed.connect(_cambiar_volumen)
	contenido.add_child(_barra_volumen)

	_lbl_musica = Label.new()
	contenido.add_child(_lbl_musica)
	_barra_musica = HSlider.new()
	_barra_musica.min_value = 0.0
	_barra_musica.max_value = 1.0
	_barra_musica.step = 0.05
	_barra_musica.value_changed.connect(_cambiar_musica)
	contenido.add_child(_barra_musica)

	var nota := Label.new()
	nota.text = "La información importante siempre se muestra también como texto en pantalla."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.add_theme_color_override("font_color", Color(0.3, 0.35, 0.45))
	contenido.add_child(nota)


func al_abrir() -> void:
	_chk_sustos.set_pressed_no_signal(Estado.sustos_activos)
	_chk_sin_tiempo.set_pressed_no_signal(Estado.sin_temporizador)
	_barra_volumen.set_value_no_signal(Estado.volumen)
	_lbl_volumen.text = "Volumen general: %d %%" % int(Estado.volumen * 100)
	_barra_musica.set_value_no_signal(Estado.volumen_musica)
	_lbl_musica.text = "Volumen de la música: %d %%" % int(Estado.volumen_musica * 100)


func _cambiar_musica(v: float) -> void:
	Estado.volumen_musica = v
	_lbl_musica.text = "Volumen de la música: %d %%" % int(v * 100)
	Audio.actualizar_volumen()
	Estado.guardar_ajustes()


func _cambiar_sustos(v: bool) -> void:
	Estado.sustos_activos = v
	Estado.guardar_ajustes()


func _cambiar_sin_tiempo(v: bool) -> void:
	Estado.sin_temporizador = v
	Estado.guardar_ajustes()


func _cambiar_volumen(v: float) -> void:
	Estado.volumen = v
	_lbl_volumen.text = "Volumen general: %d %%" % int(v * 100)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	Estado.guardar_ajustes()
