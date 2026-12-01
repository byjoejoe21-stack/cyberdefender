class_name VentanaTurno
extends VentanaBase
## Estado del turno: progreso, cierre, avance y registro de decisiones.

signal guardar_y_salir

var _lbl_titulo: Label
var _lbl_intro: Label
var _lbl_estado: Label
var _btn_cerrar: Button
var _btn_siguiente: Button
var _btn_infinito: Button
var _btn_salir_inf: Button
var _btn_salir: Button
var _registro: Label


func _construir_contenido() -> void:
	_lbl_titulo = Label.new()
	_lbl_titulo.add_theme_font_size_override("font_size", 20)
	contenido.add_child(_lbl_titulo)

	_lbl_intro = Label.new()
	_lbl_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenido.add_child(_lbl_intro)

	_lbl_estado = Label.new()
	_lbl_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenido.add_child(_lbl_estado)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	contenido.add_child(fila)

	_btn_cerrar = Button.new()
	_btn_cerrar.text = "Cerrar turno"
	_btn_cerrar.pressed.connect(_cerrar_turno)
	fila.add_child(_btn_cerrar)

	_btn_siguiente = Button.new()
	_btn_siguiente.text = "Comenzar siguiente turno"
	_btn_siguiente.pressed.connect(_siguiente)
	fila.add_child(_btn_siguiente)

	_btn_infinito = Button.new()
	_btn_infinito.pressed.connect(_iniciar_guardia)
	fila.add_child(_btn_infinito)

	_btn_salir_inf = Button.new()
	_btn_salir_inf.text = "Volver a la historia"
	_btn_salir_inf.pressed.connect(_salir_guardia)
	fila.add_child(_btn_salir_inf)

	_btn_salir = Button.new()
	_btn_salir.text = "Guardar y salir"
	_btn_salir.pressed.connect(_salir)
	fila.add_child(_btn_salir)

	contenido.add_child(HSeparator.new())
	var t := Label.new()
	t.text = "Registro de decisiones"
	contenido.add_child(t)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	contenido.add_child(scroll)
	_registro = Label.new()
	_registro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_registro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_registro)


func al_abrir() -> void:
	refrescar()


func _pendientes() -> int:
	var n := 0
	for c in Contenido.casos_del_turno(Estado.turno):
		if not Estado.mision_hecha(c["id"]):
			n += 1
	return n


func refrescar() -> void:
	var info: Dictionary = Contenido.TURNOS[Estado.turno]
	_lbl_titulo.text = "%s   ·   %s" % [info["titulo"], Estado.hora_texto()]
	_lbl_intro.text = "%s\nRango: %s (nivel %d)" % [info["intro"], Estado.rango(), Estado.nivel()]

	var total := Contenido.casos_del_turno(Estado.turno).size()
	var faltan := _pendientes()
	var ultimo: bool = Estado.turno >= Estado.TURNO_MAXIMO

	# Modo Guardia nocturna (infinito).
	var en_guardia: bool = Estado.modo == "infinito"
	_btn_salir_inf.visible = en_guardia
	var puede_guardia: bool = ultimo and Estado.turno_cerrado
	_btn_infinito.visible = puede_guardia and (not en_guardia or Estado.vidas <= 0)
	_btn_infinito.text = "Reintentar Guardia nocturna" if en_guardia else "Empezar Guardia nocturna"
	if en_guardia:
		_btn_cerrar.visible = false
		_btn_siguiente.visible = false
		if Estado.vidas > 0:
			_lbl_estado.text = "GUARDIA NOCTURNA: resuelve correos sin parar. Cada error cuesta una vida.\nPuntos: %d   ·   Vidas: %d   ·   Récord: %d" % [Estado.puntos_infinito, Estado.vidas, Estado.record_infinito]
		else:
			_lbl_estado.text = "FIN DE LA GUARDIA. Puntuación: %d   ·   Récord: %d\n¿Puedes superarlo?" % [Estado.puntos_infinito, Estado.record_infinito]
		_registro.text = _texto_registro()
		return
	_btn_cerrar.visible = true

	if Estado.turno_cerrado:
		if ultimo:
			_lbl_estado.text = "Terminaste el prototipo. Revisa tu registro de decisiones: es la mejor forma de aprender de cada caso."
		else:
			_lbl_estado.text = "Turno cerrado y guardado. Puedes comenzar el siguiente."
	elif faltan > 0:
		_lbl_estado.text = "Misiones pendientes: %d de %d. Resuélvelas en el Correo para cerrar el turno." % [faltan, total]
	else:
		_lbl_estado.text = "Todas las misiones principales están resueltas. Ya puedes cerrar el turno."

	_btn_cerrar.disabled = Estado.turno_cerrado or faltan > 0
	_btn_siguiente.visible = Estado.turno_cerrado and not ultimo
	_registro.text = _texto_registro()


func _texto_registro() -> String:
	if Estado.decisiones.is_empty():
		return "Todavía no has tomado decisiones."
	var lineas := []
	for d in Estado.decisiones:
		var marca := "✔" if bool(d.get("acierto", false)) else "✖"
		lineas.append("%s  Turno %d · %s · %s" % [marca, int(d.get("turno", 0)),
			_nombre_caso(str(d.get("caso", ""))), str(d.get("decision", ""))])
	return "\n".join(lineas)


func _nombre_caso(id: String) -> String:
	var c: Dictionary = Contenido.caso_por_id(id)
	if c.is_empty():
		return "Encargo extra"
	return str(c["asunto"])


func _cerrar_turno() -> void:
	Estado.cerrar_turno()
	Audio.sfx("logro", -4.0)
	refrescar()


func _siguiente() -> void:
	Estado.avanzar_turno()
	refrescar()


func _iniciar_guardia() -> void:
	Estado.iniciar_infinito()
	refrescar()


func _salir_guardia() -> void:
	Estado.salir_infinito()
	refrescar()


func _salir() -> void:
	Estado.guardar()
	guardar_y_salir.emit()
