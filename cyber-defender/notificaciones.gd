class_name Notificaciones
extends Control
## Avisos emergentes en la esquina inferior derecha (como las notificaciones de Windows).

const COLORES := {
	"info": Color(0.35, 0.7, 1.0),
	"logro": Color(1.0, 0.82, 0.25),
	"alerta": Color(1.0, 0.35, 0.35),
	"glitch": Color(0.4, 1.0, 0.55),
	"mensaje": Color(0.75, 0.55, 1.0),
}

var _caja: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja = VBoxContainer.new()
	_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.alignment = BoxContainer.ALIGNMENT_END
	_caja.add_theme_constant_override("separation", 8)
	_caja.set_anchor(SIDE_LEFT, 1.0)
	_caja.set_anchor(SIDE_RIGHT, 1.0)
	_caja.set_anchor(SIDE_TOP, 1.0)
	_caja.set_anchor(SIDE_BOTTOM, 1.0)
	_caja.offset_left = -350.0
	_caja.offset_right = -12.0
	_caja.offset_top = -420.0
	_caja.offset_bottom = -54.0
	add_child(_caja)


func mostrar(titulo: String, texto: String, tipo: String = "info", segundos: float = 4.5) -> void:
	var color: Color = COLORES.get(tipo, COLORES["info"])
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.06, 0.12, 0.2, 0.95)
	est.border_color = color
	est.set_border_width_all(2)
	est.border_width_left = 6
	est.set_corner_radius_all(6)
	est.set_content_margin_all(10)
	est.shadow_color = Color(0, 0, 0, 0.4)
	est.shadow_size = 6
	p.add_theme_stylebox_override("panel", est)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var t := Label.new()
	t.text = titulo
	t.add_theme_font_size_override("font_size", 17)
	t.add_theme_color_override("font_color", color)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var d := Label.new()
	d.text = texto
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(300, 0)
	d.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)

	_caja.add_child(p)
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(segundos)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
