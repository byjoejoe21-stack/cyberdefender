class_name VentanaLogros
extends VentanaBase
## Logros y estadísticas del jugador.

var _resumen: Label
var _lista: VBoxContainer


func _construir_contenido() -> void:
	_resumen = Label.new()
	_resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resumen.add_theme_font_size_override("font_size", 16)
	contenido.add_child(_resumen)
	contenido.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	contenido.add_child(scroll)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 6)
	scroll.add_child(_lista)


func al_abrir() -> void:
	_refrescar()


func _refrescar() -> void:
	var total := Logros.LISTA.size()
	_resumen.text = "Rango: %s (nivel %d)   ·   Logros: %d/%d\nMejor racha: %d   ·   Casos correctos: %d   ·   Récord en Guardia: %d" % [
		Estado.rango(), Estado.nivel(), Estado.logros.size(), total,
		Estado.mejor_racha, Estado.stat("correctos"), Estado.record_infinito]

	for h in _lista.get_children():
		h.queue_free()
	for id in Logros.LISTA:
		var l: Dictionary = Logros.LISTA[id]
		var abierto := Estado.logros.has(id)
		var fila := Label.new()
		fila.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if abierto:
			fila.text = "🏆 %s\n     %s" % [l["nombre"], l["desc"]]
		else:
			fila.text = "🔒 %s\n     %s" % [l["nombre"], l["desc"]]
			fila.add_theme_color_override("font_color", Color(0.5, 0.55, 0.62))
		_lista.add_child(fila)
