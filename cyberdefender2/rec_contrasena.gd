class_name RecContrasena
extends VBoxContainer
## Minijuego: contener el robo de una contraseña aplicando acciones en orden lógico.
## Orden correcto: cerrar sesiones desconocidas -> cambiar contraseña -> verificación adicional.

signal acierto
signal fallo(motivo: String)

const ACCIONES := {
	"sesiones": "Cerrar sesiones desconocidas",
	"clave": "Cambiar la contraseña",
	"verificacion": "Activar verificación adicional",
	"reenviar": "Reenviar el correo a todos para avisar",
	"ignorar": "No hacer nada: seguro es una falsa alarma",
}
const ORDEN := ["sesiones", "clave", "verificacion"]

var _hechas: Array = []
var _lbl_progreso: Label
var _botones := {}
var _ayuda := 0


func configurar(_caso: Dictionary, ayuda: int) -> void:
	_ayuda = ayuda
	add_theme_constant_override("separation", 8)

	var enun := Label.new()
	enun.text = "ALERTA · Escribiste tu contraseña en una página falsa.\nSesiones activas ahora: «Tu equipo (oficina)» y «Dispositivo desconocido (dirección externa, hace 3 min)».\nAplica las acciones adecuadas en el orden correcto."
	enun.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(enun)

	if _ayuda >= 1:
		var pista := Label.new()
		pista.text = "Ayuda: primero corta el acceso del atacante, luego cambia la llave y, al final, refuerza la puerta."
		pista.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pista.add_theme_color_override("font_color", Color(0.1, 0.3, 0.6))
		add_child(pista)

	var claves := ACCIONES.keys()
	claves.shuffle()
	for k in claves:
		var b := Button.new()
		b.text = ACCIONES[k]
		b.pressed.connect(_aplicar.bind(k))
		# Con más ayuda se descartan las dos acciones que no sirven.
		if _ayuda >= 2 and (k == "reenviar" or k == "ignorar"):
			b.disabled = true
		add_child(b)
		_botones[k] = b

	_lbl_progreso = Label.new()
	_lbl_progreso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_lbl_progreso)
	_actualizar()


func _aplicar(clave: String) -> void:
	if clave == "reenviar":
		fallo.emit("Reenviar un correo falso lo propaga a más compañeros. Nunca se reenvía: se reporta.")
		return
	if clave == "ignorar":
		fallo.emit("Ignorarlo deja al atacante dentro con tu sesión abierta.")
		return
	var esperado: String = ORDEN[_hechas.size()]
	if clave != esperado:
		fallo.emit("Ese paso todavía no va: mientras la sesión desconocida siga abierta, el atacante conserva el acceso. Piensa qué corta primero su entrada.")
		return
	_hechas.append(clave)
	_botones[clave].disabled = true
	_actualizar()
	if _hechas.size() == ORDEN.size():
		acierto.emit()


func _actualizar() -> void:
	var lineas := []
	for k in _hechas:
		lineas.append("✔ " + ACCIONES[k])
	_lbl_progreso.text = "Acciones aplicadas:\n" + ("\n".join(lineas) if not lineas.is_empty() else "(ninguna todavía)")
