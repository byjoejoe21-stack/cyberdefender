class_name VentanaCorreo
extends VentanaBase
## Bandeja de entrada: lista de casos, pistas, verificación y decisión.
## Las reglas de cada misión viven en Contenido; el progreso, en Estado.

signal incidente_solicitado(caso: Dictionary, motivo: String)
signal caso_resuelto(caso_id: String)

const ZONAS := {
	"remitente": "Remitente",
	"enlace": "Enlace",
	"adjunto": "Adjunto",
	"cuerpo": "Mensaje",
}
const MAX_ENCARGOS_POR_TURNO := 2

var _extras: Array = []        # encargos repetibles generados en esta sesión
var _actual: Dictionary = {}
var _examinadas := {}          # id -> {zona: true}
var _ultima_zona := ""
var _verificado := {}          # id -> true
var _premios := {}             # id -> texto del premio (solo para mostrar)
var _detective_dado := {}      # id -> true (el logro Detective se cuenta una vez por caso)
var _turno_visto := 0
var _modo_visto := ""

var _lista: ItemList
var _lbl_progreso: Label
var _btn_extra: Button
var _lbl_de: Label
var _lbl_asunto: Label
var _lbl_cuerpo: Label
var _fila_enlace: HBoxContainer
var _btn_enlace: Button
var _lbl_destino: Label
var _fila_adjunto: HBoxContainer
var _btn_adjunto: Button
var _fila_examinar: HBoxContainer
var _lbl_pistas: Label
var _lbl_verif: Label
var _btn_verificar: Button
var _btn_legitimo: Button
var _btn_reportar: Button
var _lbl_resultado: Label
var _detalle: VBoxContainer


func _construir_contenido() -> void:
	_lbl_progreso = Label.new()
	contenido.add_child(_lbl_progreso)

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 10)
	contenido.add_child(cuerpo)

	# --- Columna izquierda: lista de correos ---
	var izq := VBoxContainer.new()
	izq.custom_minimum_size = Vector2(210, 0)
	cuerpo.add_child(izq)

	_lista = ItemList.new()
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista.item_selected.connect(_al_elegir)
	izq.add_child(_lista)

	_btn_extra = Button.new()
	_btn_extra.text = "Pedir encargo extra"
	_btn_extra.pressed.connect(_pedir_encargo)
	izq.add_child(_btn_extra)

	# --- Columna derecha: detalle con desplazamiento ---
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cuerpo.add_child(scroll)

	_detalle = VBoxContainer.new()
	_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalle.add_theme_constant_override("separation", 6)
	scroll.add_child(_detalle)

	_lbl_de = _nueva_etiqueta()
	_detalle.add_child(_lbl_de)
	_lbl_asunto = _nueva_etiqueta()
	_lbl_asunto.add_theme_font_size_override("font_size", 18)
	_detalle.add_child(_lbl_asunto)
	_detalle.add_child(HSeparator.new())
	_lbl_cuerpo = _nueva_etiqueta()
	_detalle.add_child(_lbl_cuerpo)

	# Enlace (el destino real aparece al pasar el cursor).
	_fila_enlace = HBoxContainer.new()
	_detalle.add_child(_fila_enlace)
	_btn_enlace = Button.new()
	_btn_enlace.flat = true
	_btn_enlace.add_theme_color_override("font_color", Color(0.1, 0.3, 0.8))
	_btn_enlace.pressed.connect(_abrir_recurso.bind("enlace"))
	_btn_enlace.mouse_entered.connect(_mostrar_destino.bind(true))
	_btn_enlace.mouse_exited.connect(_mostrar_destino.bind(false))
	_fila_enlace.add_child(_btn_enlace)
	_lbl_destino = _nueva_etiqueta()
	_lbl_destino.add_theme_color_override("font_color", Color(0.55, 0.1, 0.1))
	_detalle.add_child(_lbl_destino)

	# Adjunto.
	_fila_adjunto = HBoxContainer.new()
	_detalle.add_child(_fila_adjunto)
	_btn_adjunto = Button.new()
	_btn_adjunto.pressed.connect(_abrir_recurso.bind("adjunto"))
	_fila_adjunto.add_child(_btn_adjunto)

	# Examinar zonas.
	var t_ex := Label.new()
	t_ex.text = "Examinar:"
	_detalle.add_child(t_ex)
	_fila_examinar = HBoxContainer.new()
	_detalle.add_child(_fila_examinar)

	_lbl_pistas = _nueva_etiqueta()
	_lbl_pistas.add_theme_color_override("font_color", Color(0.1, 0.25, 0.5))
	_detalle.add_child(_lbl_pistas)
	_lbl_verif = _nueva_etiqueta()
	_lbl_verif.add_theme_color_override("font_color", Color(0.3, 0.3, 0.05))
	_detalle.add_child(_lbl_verif)

	# Acciones de decisión.
	_detalle.add_child(HSeparator.new())
	var acciones := HBoxContainer.new()
	_detalle.add_child(acciones)
	_btn_verificar = Button.new()
	_btn_verificar.text = "Verificar con compañero"
	_btn_verificar.pressed.connect(_verificar)
	acciones.add_child(_btn_verificar)
	_btn_legitimo = Button.new()
	_btn_legitimo.text = "Es legítimo"
	_btn_legitimo.pressed.connect(_decidir.bind(false))
	acciones.add_child(_btn_legitimo)
	_btn_reportar = Button.new()
	_btn_reportar.text = "Reportar"
	_btn_reportar.pressed.connect(_decidir.bind(true))
	acciones.add_child(_btn_reportar)

	_lbl_resultado = _nueva_etiqueta()
	_detalle.add_child(_lbl_resultado)


func _nueva_etiqueta() -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func al_abrir() -> void:
	if _turno_visto != Estado.turno or _modo_visto != Estado.modo:
		# Turno o modo nuevo: se descartan encargos extra y selección anterior.
		_turno_visto = Estado.turno
		_modo_visto = Estado.modo
		_extras.clear()
		_actual = {}
	if Estado.modo == "infinito":
		_asegurar_caso_pendiente()
	_refrescar_lista()


# ---------------- Lista ----------------
func _casos() -> Array:
	if Estado.modo == "infinito":
		return _extras.duplicate()
	var todos: Array = Contenido.casos_del_turno(Estado.turno)
	for e in _extras:
		todos.append(e)
	return todos


func _dificultad() -> int:
	if Estado.modo == "infinito":
		return 1
	return 1 if Estado.turno >= 2 else 0


func _asegurar_caso_pendiente(seleccionar: bool = true) -> void:
	## En la Guardia siempre hay un correo esperando mientras queden vidas.
	if Estado.vidas <= 0:
		return
	for e in _extras:
		if e.get("resuelto", "") == "":
			return
	var nuevo: Dictionary = Encargos.generar(Estado.turno, _dificultad())
	_extras.append(nuevo)
	if seleccionar:
		_actual = nuevo
	Audio.sfx("mensaje", -6.0)


func _estado_de(c: Dictionary) -> String:
	if c.has("plantilla"):
		return str(c.get("resuelto", ""))
	return str(Estado.misiones_hechas.get(c["id"], ""))


func _refrescar_lista() -> void:
	var casos := _casos()
	var elegido := -1
	_lista.clear()
	var hechos := 0
	for i in casos.size():
		var c: Dictionary = casos[i]
		var est := _estado_de(c)
		var marca := "●  "
		if est != "":
			marca = "✔  " if est == "ok" else "✖  "
			hechos += 1
		_lista.add_item(marca + str(c["asunto"]))
		if not _actual.is_empty() and _actual.get("id", "") == c["id"]:
			elegido = i
		elif elegido == -1 and est == "" and _actual.is_empty():
			elegido = i
	var principales := Contenido.casos_del_turno(Estado.turno).size()
	if Estado.modo == "infinito":
		_lbl_progreso.text = "GUARDIA NOCTURNA   |   Puntos: %d   |   Vidas: %s   |   Récord: %d" % [
			Estado.puntos_infinito, "♥".repeat(Estado.vidas) if Estado.vidas > 0 else "—", Estado.record_infinito]
		_btn_extra.visible = false
	else:
		_lbl_progreso.text = "%s   |   Resueltos: %d/%d   |   Racha: %d (×%.2f)" % [
			Contenido.TURNOS[Estado.turno]["titulo"], hechos, casos.size(), Estado.racha, Estado.mult_racha()]
		_btn_extra.visible = true
		_btn_extra.disabled = _quedan_encargos() == false or _principales_pendientes(principales)
		_btn_extra.text = "Pedir encargo extra (%d/%d)" % [Estado.encargos_turno, MAX_ENCARGOS_POR_TURNO]
	if elegido == -1 and casos.size() > 0:
		elegido = 0
	if elegido >= 0:
		_lista.select(elegido)
		_al_elegir(elegido)


func _quedan_encargos() -> bool:
	return Estado.encargos_turno < MAX_ENCARGOS_POR_TURNO and _extras.filter(
		func(e): return e.get("resuelto", "") == "").is_empty()


func _principales_pendientes(_n: int) -> bool:
	# Los encargos extra se habilitan cuando termina la misión principal del turno.
	for c in Contenido.casos_del_turno(Estado.turno):
		if _estado_de(c) == "":
			return true
	return false


func _al_elegir(indice: int) -> void:
	var casos := _casos()
	if indice < 0 or indice >= casos.size():
		return
	_actual = casos[indice]
	_ultima_zona = ""
	_mostrar_caso()


# ---------------- Detalle ----------------
func _mostrar_caso() -> void:
	var c := _actual
	var est := _estado_de(c)
	_lbl_de.text = "De: %s <%s>" % [c["remitente"], c["direccion"]]
	_lbl_asunto.text = str(c["asunto"])
	_lbl_cuerpo.text = str(c["cuerpo"])

	var enlace: Dictionary = c.get("enlace", {})
	_fila_enlace.visible = not enlace.is_empty()
	_lbl_destino.text = ""
	if not enlace.is_empty():
		_btn_enlace.text = str(enlace["texto"])
		if Estado.mejoras.has("vista_enlaces"):
			_lbl_destino.text = "Destino real: " + str(enlace["destino"])

	var adj := str(c.get("adjunto", ""))
	_fila_adjunto.visible = adj != ""
	_btn_adjunto.text = "📎 " + adj

	for hijo in _fila_examinar.get_children():
		hijo.queue_free()
	var zonas_vistas := {}
	for p in c["pistas"]:
		zonas_vistas[p["zona"]] = true
	for z in ZONAS:
		if zonas_vistas.has(z):
			var b := Button.new()
			b.text = "🔍 " + ZONAS[z]
			b.pressed.connect(_examinar.bind(z))
			_fila_examinar.add_child(b)

	_actualizar_pistas()
	_lbl_verif.text = ""
	if _verificado.has(c["id"]):
		_lbl_verif.text = "Compañero: " + str(c["verificacion"])

	var terminado := est != ""
	_btn_verificar.disabled = terminado or _verificado.has(c["id"])
	_btn_legitimo.disabled = terminado
	_btn_reportar.disabled = terminado
	_btn_enlace.disabled = terminado
	_btn_adjunto.disabled = terminado
	_lbl_resultado.text = ""
	if terminado:
		_lbl_resultado.text = _texto_resultado(c, est)


func _mostrar_destino(visible_: bool) -> void:
	var enlace: Dictionary = _actual.get("enlace", {})
	if enlace.is_empty() or Estado.mejoras.has("vista_enlaces"):
		return
	_lbl_destino.text = ("Destino real: " + str(enlace["destino"])) if visible_ else ""


func _examinar(zona: String) -> void:
	var id: String = _actual["id"]
	if not _examinadas.has(id):
		_examinadas[id] = {}
	_examinadas[id][zona] = true
	_ultima_zona = zona
	Audio.sfx("clic", -4.0)
	# Logro Detective: examinar 3 zonas distintas del mismo correo.
	if _examinadas[id].size() >= 3 and not _detective_dado.has(id):
		_detective_dado[id] = true
		Estado.stat_sumar("detective")
		Estado.evaluar_logros()
	_actualizar_pistas()


func _actualizar_pistas() -> void:
	var id: String = _actual["id"]
	var vistas: Dictionary = _examinadas.get(id, {})
	var zonas := []
	if Estado.mejoras.has("cuaderno"):
		for z in ZONAS:
			if vistas.has(z):
				zonas.append(z)
	elif _ultima_zona != "":
		zonas.append(_ultima_zona)
	var partes := []
	for z in zonas:
		for p in _actual["pistas"]:
			if p["zona"] == z:
				partes.append("• %s: %s" % [ZONAS[z], p["texto"]])
	_lbl_pistas.text = "\n".join(partes)


func _verificar() -> void:
	_verificado[_actual["id"]] = true
	_mostrar_caso()


# ---------------- Decisiones ----------------
func _abrir_recurso(motivo: String) -> void:
	var c := _actual
	if _estado_de(c) != "":
		return
	if c["sospechoso"] and str(c.get("incidente", "")) != "":
		incidente_solicitado.emit(c, motivo)
	else:
		_lbl_resultado.text = "Lo abriste y no pasó nada raro. Abrir algo no cuenta como verificarlo: todavía debes decidir."


func _decidir(reportar: bool) -> void:
	var c := _actual
	if _estado_de(c) != "":
		return
	var acierto: bool = (reportar == bool(c["sospechoso"]))
	_cerrar_caso(c, "ok" if acierto else "fallo",
		"Reportar" if reportar else "Marcar como legítimo", 1.0)


## Lo llama el escritorio cuando el jugador superó el incidente de este caso.
func resolver_por_incidente(caso_id: String) -> void:
	for c in _casos():
		if c["id"] == caso_id and _estado_de(c) == "":
			_cerrar_caso(c, "incidente", "Abrió un adjunto o enlace peligroso", 0.5)
			return


func _cerrar_caso(c: Dictionary, final: String, decision: String, factor: float) -> void:
	var cred := int(c["credito"])
	var xp := int(c["xp"])
	if c.has("plantilla"):
		cred = Estado.premio_con_repeticion(str(c["plantilla"]), cred)
		Estado.contar_repeticion(str(c["plantilla"]))
	# El multiplicador usa la racha que llevabas ANTES de esta decisión.
	var mult := Estado.mult_racha() if final == "ok" else 1.0
	if final == "fallo":
		cred = 0
		xp = 5
	else:
		cred = int(round(cred * factor * mult))
		xp = int(round(xp * factor * mult))

	if c.has("plantilla"):
		c["resuelto"] = final
		Estado.encargos_turno += 1
	else:
		Estado.misiones_hechas[c["id"]] = final
	Estado.registrar_decision(str(c["id"]), decision, final == "ok")
	Estado.ganar(cred, xp)
	if final == "fallo" and not bool(c["sospechoso"]):
		Estado.stat_sumar("falsa_alarma")
	Estado.registrar_resultado(final == "ok", final == "incidente")
	Estado.avanzar_hora(25 if c.has("plantilla") else 50)
	if Estado.modo == "infinito":
		if final == "ok":
			Estado.sumar_puntos_infinito(int(c["credito"]))
		else:
			Estado.perder_vida()
	Audio.sfx("acierto" if final == "ok" else "error")

	var texto_premio := "+%d créditos, +%d XP" % [cred, xp]
	if mult > 1.0:
		texto_premio += "  (racha ×%.2f)" % mult
	_premios[str(c["id"])] = texto_premio
	Estado.guardar()   # autoguardado tras completar un trabajo
	caso_resuelto.emit(str(c["id"]))
	if Estado.modo == "infinito":
		_asegurar_caso_pendiente(false)
	_refrescar_lista()
	_mostrar_caso()


func _texto_resultado(c: Dictionary, est: String) -> String:
	var cab := "✔ Correcto."
	if est == "fallo":
		cab = "✖ No era la decisión correcta."
	elif est == "incidente":
		cab = "⚠ Abriste algo peligroso, pero contuviste el incidente."
	var premio := str(_premios.get(str(c["id"]), ""))
	if premio != "":
		premio = "\n" + premio
	return "%s%s\n\n%s" % [cab, premio, c["explicacion"]]


# ---------------- Encargos repetibles ----------------
func _pedir_encargo() -> void:
	if not _quedan_encargos():
		return
	var nuevo: Dictionary = Encargos.generar(Estado.turno, _dificultad())
	_extras.append(nuevo)
	_actual = nuevo
	_refrescar_lista()
