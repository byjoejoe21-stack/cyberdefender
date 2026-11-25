class_name RecAdjunto
extends VBoxContainer
## Minijuego: localizar el archivo que originó la alarma y ponerlo en cuarentena.
## No se muestra la solución: hay que cruzar hora, origen y actividad.

signal acierto
signal fallo(motivo: String)

var _archivos: Array = []
var _lista: ItemList
var _detalle: Label
var _btn: Button
var _ayuda := 0


func configurar(caso: Dictionary, ayuda: int) -> void:
	_ayuda = ayuda
	add_theme_constant_override("separation", 8)

	var enun := Label.new()
	enun.text = "ALARMA 10:47 · Conexión externa no autorizada desde este equipo.\nRevisa el registro de actividad y elige el archivo que la originó."
	enun.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(enun)

	if _ayuda >= 1:
		var pista := Label.new()
		pista.text = "Ayuda: busca el archivo que llegó por correo y actuó justo antes de la alarma. Compara hora, origen y firma."
		pista.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pista.add_theme_color_override("font_color", Color(0.1, 0.3, 0.6))
		add_child(pista)

	_archivos = [
		{"n": "informe_ventas.xlsx", "hora": "09:15", "origen": "Carpeta interna del área",
		 "act": "Lectura normal por parte del usuario", "firma": "Archivo de la empresa", "malo": false},
		{"n": str(caso.get("adjunto", "archivo_desconocido")), "hora": "10:42",
		 "origen": "Correo de " + str(caso["direccion"]),
		 "act": "Se ejecutó y abrió una conexión a internet", "firma": "Sin firma digital", "malo": true},
		{"n": "actualizacion_antivirus.exe", "hora": "10:30", "origen": "Soporte TI (tarea programada)",
		 "act": "Instaló una actualización", "firma": "Firmado por la empresa", "malo": false},
		{"n": "foto_equipo.png", "hora": "10:20", "origen": "Memoria USB personal",
		 "act": "Solo se mostró una imagen", "firma": "No ejecutable", "malo": false},
		{"n": "respaldo_semana.zip", "hora": "10:44", "origen": "Servidor de respaldo",
		 "act": "Copia programada, sin conexión externa", "firma": "Firmado por la empresa", "malo": false},
	]
	_archivos.shuffle()

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 10)
	add_child(cuerpo)

	_lista = ItemList.new()
	_lista.custom_minimum_size = Vector2(250, 0)
	_lista.item_selected.connect(_al_elegir)
	cuerpo.add_child(_lista)
	var vistos := 0
	for i in _archivos.size():
		var a: Dictionary = _archivos[i]
		_lista.add_item("%s   %s" % [a["hora"], a["n"]])
		# Con más ayuda se descartan dos archivos claramente inocentes.
		if _ayuda >= 2 and not a["malo"] and vistos < 2 and a["n"] != "respaldo_semana.zip":
			_lista.set_item_disabled(i, true)
			vistos += 1

	_detalle = Label.new()
	_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_detalle)

	_btn = Button.new()
	_btn.text = "Poner en cuarentena el archivo elegido"
	_btn.disabled = true
	_btn.pressed.connect(_confirmar)
	add_child(_btn)
	_actualizar_detalle()


func _al_elegir(_i: int) -> void:
	_btn.disabled = false
	_actualizar_detalle()


func _texto(a: Dictionary) -> String:
	return "%s\n  Hora: %s\n  Origen: %s\n  Actividad: %s\n  Firma: %s" % [
		a["n"], a["hora"], a["origen"], a["act"], a["firma"]]


func _actualizar_detalle() -> void:
	var sel := _lista.get_selected_items()
	if Estado.mejoras.has("analisis_multiple"):
		# Con la mejora, se comparan todos los archivos a la vez.
		var partes := []
		for a in _archivos:
			partes.append(_texto(a))
		_detalle.text = "\n\n".join(partes)
	elif sel.is_empty():
		_detalle.text = "Selecciona un archivo para inspeccionarlo."
	else:
		_detalle.text = _texto(_archivos[sel[0]])


func _confirmar() -> void:
	var sel := _lista.get_selected_items()
	if sel.is_empty():
		return
	if _archivos[sel[0]]["malo"]:
		acierto.emit()
	else:
		fallo.emit("Ese archivo no causó la conexión externa: su hora, su origen o su firma no encajan con la alarma.")
