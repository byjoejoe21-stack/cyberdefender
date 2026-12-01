class_name VentanaChat
extends VentanaBase
## Chat del equipo. Los mensajes los entrega el escritorio con Historia.

signal no_leidos_cambio(cantidad: int)

var no_leidos := 0
var _texto: RichTextLabel


func _construir_contenido() -> void:
	var t := Label.new()
	t.text = "Chat del equipo"
	t.add_theme_font_size_override("font_size", 18)
	contenido.add_child(t)

	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.scroll_following = true
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(_texto)


func al_abrir() -> void:
	no_leidos = 0
	no_leidos_cambio.emit(0)
	_refrescar()


func recibir() -> void:
	## Lo llama el escritorio cuando llega un mensaje nuevo.
	if visible:
		_refrescar()
	else:
		no_leidos += 1
		no_leidos_cambio.emit(no_leidos)


func _refrescar() -> void:
	_texto.clear()
	var lista := Historia.entregados()
	if lista.is_empty():
		_texto.append_text("[i]Todavía no hay mensajes.[/i]")
		return
	for m in lista:
		var color := Historia.color_de(str(m["de"]))
		var cuerpo := str(m["texto"])
		if m["de"] == "GLITCH":
			cuerpo = "[font_size=17][b]%s[/b][/font_size]" % cuerpo
		_texto.append_text("[color=%s][b]%s[/b][/color]\n%s\n\n" % [color, m["de"], cuerpo])
