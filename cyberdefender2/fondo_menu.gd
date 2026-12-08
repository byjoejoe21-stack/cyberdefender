class_name FondoMenu
extends Control
## Fondo animado del menú: lluvia de código, escudo del juego y Glitch que se asoma.

const CARACTERES := "01ABCDEF<>/#$%&"
const COLUMNAS := 46

var _rng := RandomNumberGenerator.new()
var _col_x: Array = []
var _col_y: Array = []
var _col_v: Array = []
var _escudo: Texture2D
var _cara: CaraPixel
var _t := 0.0
var _t_cara := 9.0


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escudo = Iconos.cargar("escudo")
	for i in range(COLUMNAS):
		_col_x.append(float(i) * 26.0 + 6.0)
		_col_y.append(_rng.randf_range(-600.0, 0.0))
		_col_v.append(_rng.randf_range(40.0, 140.0))
	_cara = CaraPixel.new()
	_cara.size = Vector2(120, 120)
	_cara.visible = false
	add_child(_cara)


func _process(delta: float) -> void:
	_t += delta
	for i in range(COLUMNAS):
		_col_y[i] += _col_v[i] * delta
		if _col_y[i] > size.y + 200.0:
			_col_y[i] = _rng.randf_range(-400.0, -20.0)
			_col_v[i] = _rng.randf_range(40.0, 140.0)

	# Glitch se asoma de vez en cuando (solo si los sobresaltos están activados).
	_t_cara -= delta
	if _t_cara <= 0.0:
		_t_cara = _rng.randf_range(10.0, 22.0)
		if Estado.sustos_activos:
			_asomar()
	queue_redraw()


func _asomar() -> void:
	_cara.deformacion = _rng.randf_range(0.3, 0.8)
	_cara.position = Vector2(size.x - 160.0, size.y - 160.0)
	_cara.visible = true
	Audio.sfx("glitch", -9.0)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func(): _cara.visible = false)


func _draw() -> void:
	var fuente := ThemeDB.fallback_font
	for i in range(COLUMNAS):
		for k in range(10):
			var y: float = _col_y[i] - k * 20.0
			if y < -20.0 or y > size.y:
				continue
			var a := (1.0 - float(k) / 10.0) * 0.35
			var c := Color(0.35, 1.0, 0.6, a) if k > 0 else Color(0.85, 1.0, 0.9, 0.7)
			var letra: String = CARACTERES[(i * 7 + k * 3 + int(_t * 2.0)) % CARACTERES.length()]
			draw_string(fuente, Vector2(_col_x[i], y), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, c)
	# Escudo con un pulso suave.
	if _escudo != null:
		var p := 1.0 + sin(_t * 2.0) * 0.04
		var lado := 96.0 * p
		draw_texture_rect(_escudo, Rect2(Vector2(34, 18) - Vector2(lado - 96.0, lado - 96.0) / 2.0, Vector2(lado, lado)), false)
