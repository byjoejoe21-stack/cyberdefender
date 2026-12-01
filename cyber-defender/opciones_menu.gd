extends VBoxContainer
## Botones del menú principal. Este script está en OpcionesMenu (VBoxContainer),
## por eso $NuevaPartida, $Salir... son hijos directos de este nodo.

const ESCENA_ESCRITORIO := "res://escritorio.tscn"

var _confirmar: ConfirmationDialog
var _ventana_opciones: VentanaOpciones


func _ready() -> void:
	$NuevaPartida.pressed.connect(_nueva_partida)
	$CargarPantalla.pressed.connect(_cargar_respaldo)
	$Continuar.pressed.connect(_continuar)
	$Opciones.pressed.connect(_abrir_opciones)
	$Salir.pressed.connect(_salir)

	# Aviso antes de sobrescribir un perfil existente.
	_confirmar = ConfirmationDialog.new()
	_confirmar.title = "Nueva partida"
	_confirmar.dialog_text = "Ya existe una partida guardada.\nSi empiezas una nueva, se reemplazará (se conserva una copia de respaldo).\n¿Continuar?"
	_confirmar.ok_button_text = "Sí, empezar de nuevo"
	_confirmar.cancel_button_text = "Cancelar"
	_confirmar.confirmed.connect(_empezar_nueva)
	add_child(_confirmar)

	# Fondo animado detrás del menú (se añade en diferido porque el padre aún se está armando).
	var raiz := get_parent().get_parent()
	var animado := FondoMenu.new()
	raiz.add_child.call_deferred(animado)
	raiz.move_child.call_deferred(animado, 1)
	Audio.musica("menu")

	_actualizar_botones()


func _actualizar_botones() -> void:
	# Continuar solo se habilita si existe un guardado válido.
	$Continuar.disabled = not Estado.existe_guardado_valido()
	$CargarPantalla.text = "Cargar respaldo"
	$CargarPantalla.disabled = not _hay_respaldo()


func _hay_respaldo() -> bool:
	return FileAccess.file_exists(Estado.RUTA_RESPALDO) and _respaldo_valido()


func _respaldo_valido() -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string(Estado.RUTA_RESPALDO))
	return typeof(d) == TYPE_DICTIONARY and int(d.get("version", 0)) == Estado.VERSION_GUARDADO


func _nueva_partida() -> void:
	if Estado.existe_guardado_valido():
		_confirmar.popup_centered()
	else:
		_empezar_nueva()


func _empezar_nueva() -> void:
	Audio.sfx("clic")
	Estado.nueva_partida()
	get_tree().change_scene_to_file(ESCENA_ESCRITORIO)


func _continuar() -> void:
	if Estado.continuar():
		get_tree().change_scene_to_file(ESCENA_ESCRITORIO)


func _cargar_respaldo() -> void:
	# Restaura la copia de respaldo como guardado principal y entra.
	if not _hay_respaldo():
		return
	DirAccess.copy_absolute(Estado.RUTA_RESPALDO, Estado.RUTA)
	if Estado.continuar():
		get_tree().change_scene_to_file(ESCENA_ESCRITORIO)


func _abrir_opciones() -> void:
	if _ventana_opciones == null:
		_ventana_opciones = VentanaOpciones.new()
		_ventana_opciones.configurar("Opciones", Vector2(480, 350), Iconos.cargar("opciones"))
		get_tree().current_scene.add_child(_ventana_opciones)
		var pantalla := get_viewport().get_visible_rect().size
		_ventana_opciones.position = (pantalla - Vector2(480, 350)) / 2.0
	_ventana_opciones.abrir()


func _salir() -> void:
	get_tree().quit()
