class_name VentanaTienda
extends VentanaBase
## Tienda pequeña: mejoras de investigación y fondos coleccionables.

signal fondo_cambiado

const MEJORAS := [
	{"id": "vista_enlaces", "nombre": "Vista previa de enlaces", "precio": 80,
	 "desc": "Muestra siempre el destino real de un enlace. Tú sigues decidiendo si es seguro."},
	{"id": "cuaderno", "nombre": "Cuaderno de pistas", "precio": 120,
	 "desc": "Conserva todas las pistas que examinaste en un mismo caso, en lugar de solo la última."},
	{"id": "analisis_multiple", "nombre": "Análisis múltiple", "precio": 150,
	 "desc": "En un incidente, permite inspeccionar varios archivos sospechosos a la vez."},
]

const FONDOS := {
	"vista": {"nombre": "Azul Vista", "precio": 0, "color": Color(0.118, 0.478, 0.549)},
	"noche": {"nombre": "Noche", "precio": 60, "color": Color(0.07, 0.1, 0.22)},
	"aurora": {"nombre": "Aurora", "precio": 60, "color": Color(0.14, 0.42, 0.34)},
	"clasico": {"nombre": "Clásico", "precio": 60, "color": Color(0.0, 0.5, 0.5)},
}

var _lbl_saldo: Label
var _lbl_aviso: Label
var _lista: VBoxContainer


static func color_fondo(id: String) -> Color:
	if FONDOS.has(id):
		return FONDOS[id]["color"]
	return FONDOS["vista"]["color"]


func _construir_contenido() -> void:
	_lbl_saldo = Label.new()
	_lbl_saldo.add_theme_font_size_override("font_size", 16)
	contenido.add_child(_lbl_saldo)
	_lbl_aviso = Label.new()
	_lbl_aviso.add_theme_color_override("font_color", Color(0.65, 0.1, 0.1))
	contenido.add_child(_lbl_aviso)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	contenido.add_child(scroll)

	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	scroll.add_child(_lista)


func al_abrir() -> void:
	_refrescar()


func _refrescar() -> void:
	_lbl_saldo.text = "Créditos: %d      Nivel: %d (%d XP)" % [Estado.creditos, Estado.nivel(), Estado.experiencia]
	for hijo in _lista.get_children():
		hijo.queue_free()

	_titulo("Mejoras")
	for m in MEJORAS:
		var comprada := Estado.mejoras.has(m["id"])
		_fila(m["nombre"], m["desc"], int(m["precio"]),
			"Comprada" if comprada else "Comprar", comprada,
			_comprar_mejora.bind(m["id"], int(m["precio"])))

	_titulo("Fondos de escritorio")
	for id in FONDOS:
		var f: Dictionary = FONDOS[id]
		var tengo: bool = int(f["precio"]) == 0 or Estado.mejoras.has("fondo_" + id)
		var en_uso: bool = Estado.fondo_activo == id
		var texto := "En uso" if en_uso else ("Usar" if tengo else "Comprar")
		_fila(f["nombre"], "", int(f["precio"]), texto, en_uso,
			_usar_fondo.bind(id) if tengo else _comprar_fondo.bind(id, int(f["precio"])))


func _titulo(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 18)
	_lista.add_child(l)


func _fila(nombre: String, desc: String, precio: int, texto_boton: String,
		desactivar: bool, accion: Callable) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	_lista.add_child(fila)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(info)
	var n := Label.new()
	n.text = nombre + ("   (%d créditos)" % precio if precio > 0 else "")
	info.add_child(n)
	if desc != "":
		var d := Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_color_override("font_color", Color(0.3, 0.35, 0.45))
		info.add_child(d)

	var b := Button.new()
	b.text = texto_boton
	b.disabled = desactivar
	b.custom_minimum_size = Vector2(100, 0)
	b.pressed.connect(accion)
	fila.add_child(b)


func _comprar_mejora(id: String, precio: int) -> void:
	if Estado.mejoras.has(id):
		return
	if Estado.gastar(precio):
		Estado.mejoras[id] = true
		Estado.stat_sumar("compras")
		Audio.sfx("compra")
		Estado.evaluar_logros()
		Estado.guardar()   # autoguardado tras comprar
		_refrescar()
		_lbl_aviso.text = ""
	else:
		_lbl_aviso.text = "No tienes suficientes créditos."


func _comprar_fondo(id: String, precio: int) -> void:
	if Estado.gastar(precio):
		Estado.mejoras["fondo_" + id] = true
		Estado.fondo_activo = id
		Estado.stat_sumar("compras")
		Audio.sfx("compra")
		Estado.evaluar_logros()
		Estado.guardar()
		fondo_cambiado.emit()
		_refrescar()
		_lbl_aviso.text = ""
	else:
		_lbl_aviso.text = "No tienes suficientes créditos."


func _usar_fondo(id: String) -> void:
	Estado.fondo_activo = id
	Estado.guardar()
	fondo_cambiado.emit()
	_refrescar()
