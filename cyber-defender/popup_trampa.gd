class_name PopupTrampa
extends PanelContainer
## Ventana emergente que aparece sola. Casi todas son trampas: el botón grande
## es el cebo y el cierre pequeño es lo seguro. Algunas son avisos legítimos.
## Resultados: "cerro_trampa", "cayo", "acepto_legit", "cerro_legit", "ignorado".

signal resuelto(resultado: String)

const TIPOS := [
	{"titulo": "¡FELICIDADES!", "texto": "Eres el visitante número 1.000.000. Reclama tu premio ahora mismo.", "boton": "RECLAMAR PREMIO", "trampa": true},
	{"titulo": "⚠ Tu equipo está infectado", "texto": "Se detectaron 37 virus. Limpia ahora con nuestro programa gratuito.", "boton": "LIMPIAR AHORA", "trampa": true},
	{"titulo": "Actualización requerida", "texto": "Instala el reproductor ultra para ver este video.", "boton": "INSTALAR", "trampa": true},
	{"titulo": "Oferta secreta", "texto": "Solo hoy: 90 % de descuento en créditos. Introduce los datos de tu tarjeta.", "boton": "COMPRAR YA", "trampa": true},
	{"titulo": "Soporte TI", "texto": "Reinicio programado del servidor a las 18:00. Guarda tu trabajo.", "boton": "Entendido", "trampa": false},
	{"titulo": "Copia de seguridad", "texto": "La copia automática de tus documentos terminó sin errores.", "boton": "Aceptar", "trampa": false},
]
const SEGUNDOS_VIDA := 22.0

var tipo: Dictionary = {}
var _restante := SEGUNDOS_VIDA
var _con_tiempo := true
var _hecho := false


func iniciar(indice: int) -> void:
	tipo = TIPOS[indice % TIPOS.size()]
	_con_tiempo = not Estado.sin_temporizador
	custom_minimum_size = Vector2(370, 0)

	var trampa: bool = tipo["trampa"]
	var marco := StyleBoxFlat.new()
	marco.bg_color = Color(1.0, 0.97, 0.85) if trampa else Color(0.93, 0.97, 1.0)
	marco.border_color = Color(0.9, 0.2, 0.1) if trampa else Color(0.2, 0.5, 0.8)
	marco.set_border_width_all(3)
	marco.set_corner_radius_all(4)
	marco.set_content_margin_all(10)
	marco.shadow_color = Color(0, 0, 0, 0.45)
	marco.shadow_size = 10
	add_theme_stylebox_override("panel", marco)

	var tema := Theme.new()
	tema.set_color("font_color", "Label", Color(0.1, 0.1, 0.15))
	theme = tema

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)

	var barra := HBoxContainer.new()
	v.add_child(barra)
	var t := Label.new()
	t.text = str(tipo["titulo"])
	t.add_theme_font_size_override("font_size", 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(t)
	var x := Button.new()
	x.text = "✕"
	x.tooltip_text = "Cerrar"
	x.custom_minimum_size = Vector2(30, 26)
	x.pressed.connect(_cerrar)
	barra.add_child(x)

	var d := Label.new()
	d.text = str(tipo["texto"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)

	var b := Button.new()
	b.text = str(tipo["boton"])
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	if trampa:
		b.add_theme_color_override("font_color", Color(1, 1, 1))
		var est := StyleBoxFlat.new()
		est.bg_color = Color(0.1, 0.65, 0.2)
		est.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", est)
		b.add_theme_stylebox_override("hover", est)
		b.add_theme_stylebox_override("pressed", est)
	b.pressed.connect(_aceptar)
	v.add_child(b)

	var chico := Label.new()
	chico.text = "Cierra con la ✕ si no la esperabas."
	chico.add_theme_font_size_override("font_size", 11)
	chico.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5))
	v.add_child(chico)


func _process(delta: float) -> void:
	if _hecho or not _con_tiempo:
		return
	_restante -= delta
	if _restante <= 0.0:
		_terminar("ignorado")


func _aceptar() -> void:
	_terminar("cayo" if bool(tipo["trampa"]) else "acepto_legit")


func _cerrar() -> void:
	_terminar("cerro_trampa" if bool(tipo["trampa"]) else "cerro_legit")


func _terminar(resultado: String) -> void:
	if _hecho:
		return
	_hecho = true
	resuelto.emit(resultado)
	queue_free()
