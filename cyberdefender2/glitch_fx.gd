class_name GlitchFx
extends Control
## Interferencias sobre el escritorio: crecen con el nivel de acceso de Glitch.
## Si los sobresaltos están desactivados, solo queda un efecto muy suave.

var _rng := RandomNumberGenerator.new()
var _barras: Array = []
var _cara: CaraPixel
var _t_barras := 0.0
var _t_cara := 18.0


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cara = CaraPixel.new()
	_cara.custom_minimum_size = Vector2(110, 110)
	_cara.size = Vector2(110, 110)
	_cara.visible = false
	add_child(_cara)


func _intensidad() -> float:
	var i := Estado.acceso_glitch / 100.0
	if not Estado.sustos_activos:
		i = minf(i, 0.2)
	return i


func _process(delta: float) -> void:
	var i := _intensidad()
	_t_barras -= delta
	if _t_barras <= 0.0:
		_barras.clear()
		if i > 0.3 and _rng.randf() < i:
			for _k in range(_rng.randi_range(1, 2 + int(i * 5.0))):
				_barras.append(Rect2(0, _rng.randf() * size.y, size.x, _rng.randf_range(2, 10 + i * 30)))
		_t_barras = _rng.randf_range(0.25, 1.4 - i)
		queue_redraw()

	# La cara de Glitch se asoma por una esquina de vez en cuando.
	_t_cara -= delta
	if _t_cara <= 0.0:
		_t_cara = _rng.randf_range(14.0, 30.0) * (1.2 - i)
		if i > 0.5 and Estado.sustos_activos:
			_asomar_cara()


func _asomar_cara() -> void:
	_cara.deformacion = 0.4 + _intensidad() * 0.5
	var esquinas := [Vector2(10, size.y - 170), Vector2(size.x - 130, size.y - 170), Vector2(size.x - 130, 20)]
	_cara.position = esquinas[_rng.randi() % esquinas.size()]
	_cara.visible = true
	Audio.sfx("glitch", -6.0)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func(): _cara.visible = false)


func _draw() -> void:
	var i := _intensidad()
	for r in _barras:
		var c := Color(0.2, 1.0, 0.9, 0.12 + i * 0.2) if _rng.randf() < 0.5 else Color(1.0, 0.2, 0.7, 0.1 + i * 0.15)
		draw_rect(r, c)
	if i > 0.66:
		# Borde rojizo cuando Glitch está a punto de tomar el control.
		var a := (i - 0.66) * 1.2
		draw_rect(Rect2(0, 0, size.x, 8), Color(1, 0, 0, a))
		draw_rect(Rect2(0, size.y - 8, size.x, 8), Color(1, 0, 0, a))
		draw_rect(Rect2(0, 0, 8, size.y), Color(1, 0, 0, a))
		draw_rect(Rect2(size.x - 8, 0, 8, size.y), Color(1, 0, 0, a))
