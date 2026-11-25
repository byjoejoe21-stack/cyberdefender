class_name CaraPixel
extends Control
## Cara pixelada ORIGINAL (un viejo monitor "con rostro") dibujada con rectángulos.
## "deformacion" va de 0 a 1: cuanto mayor, más se descompone y se desplaza.

var deformacion := 0.3
var _rng := RandomNumberGenerator.new()
var _tiempo := 0.0


func _ready() -> void:
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_tiempo += delta
	if visible:
		queue_redraw()


func _draw() -> void:
	var celda := minf(size.x, size.y) / 16.0
	var origen := (size - Vector2(celda * 16.0, celda * 16.0)) / 2.0
	draw_rect(Rect2(origen, Vector2(celda * 16.0, celda * 16.0)), Color(0.02, 0.03, 0.02))

	var verde := Color(0.55, 1.0, 0.6)
	var rojo := Color(1.0, 0.15, 0.15)
	# Cada fila puede "saltar" de lado según la deformación (efecto glitch).
	for fila in range(1, 15):
		var salto := 0.0
		if _rng.randf() < deformacion * 0.35:
			salto = _rng.randf_range(-1.5, 1.5) * celda * deformacion * 2.0
		var y := origen.y + fila * celda
		# Contorno de la cabeza: bordes izquierdo y derecho, y tapas arriba y abajo.
		if fila == 1 or fila == 14:
			draw_rect(Rect2(origen.x + 2 * celda + salto, y, 12 * celda, celda), verde)
		else:
			draw_rect(Rect2(origen.x + 2 * celda + salto, y, celda, celda), verde)
			draw_rect(Rect2(origen.x + 13 * celda + salto, y, celda, celda), verde)

	# Ojos (uno crece y se desvía conforme aumenta la deformación).
	var extra := int(round(deformacion * 2.0))
	draw_rect(Rect2(origen.x + 4 * celda, origen.y + 5 * celda, 3 * celda, (2 + extra) * celda), rojo)
	draw_rect(Rect2(origen.x + 9 * celda, origen.y + (5 - extra) * celda, 3 * celda, 2 * celda), rojo)

	# Boca en zigzag.
	for i in range(8):
		var yb := 10.0 + (i % 2) * 1.0 + (deformacion * 1.5 if i > 4 else 0.0)
		draw_rect(Rect2(origen.x + (4 + i) * celda, origen.y + yb * celda, celda, celda), verde)

	# Líneas de barrido y ruido.
	var y_ln := 0.0
	while y_ln < celda * 16.0:
		draw_rect(Rect2(origen.x, origen.y + y_ln, celda * 16.0, 1.0), Color(0, 0, 0, 0.35))
		y_ln += 3.0
	for _i in range(int(20 + deformacion * 60)):
		var px := origen.x + _rng.randf() * celda * 16.0
		var py := origen.y + _rng.randf() * celda * 16.0
		draw_rect(Rect2(px, py, celda * 0.5, celda * 0.5), Color(1, 1, 1, _rng.randf() * 0.5))
