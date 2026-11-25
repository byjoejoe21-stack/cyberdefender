extends Node
## Autoload "Estado": guarda turno, recursos, misiones, mejoras, decisiones y ajustes.
## Todas las ventanas leen y escriben aquí; ninguna guarda datos por su cuenta.

signal cambio_recursos
signal cambio_turno

const VERSION_GUARDADO := 1
const RUTA := "user://guardado.json"
const RUTA_RESPALDO := "user://guardado.bak"
const TURNO_MAXIMO := 3

# --- Progreso (se guarda) ---
var turno := 1
var creditos := 0
var experiencia := 0
var misiones_hechas := {}   # id_mision -> true (evita recompensas duplicadas)
var repeticiones := {}      # id_encargo -> veces completado (reduce premio)
var mejoras := {}           # id_mejora -> true
var decisiones := []        # registro: {turno, caso, decision, acierto}
var turno_cerrado := false  # true cuando ya se cerró el turno actual
var encargos_turno := 0     # encargos extra completados en este turno
var fondo_activo := "vista" # fondo del escritorio elegido

# --- Ajustes (se guardan aparte dentro del mismo archivo) ---
var sustos_activos := true
var volumen := 0.8
var sin_temporizador := false

# --- Solo en memoria ---
var incidente_pendiente := ""   # id de caso que disparó un incidente


func nueva_partida() -> void:
	turno = 1
	creditos = 0
	experiencia = 0
	misiones_hechas = {}
	repeticiones = {}
	mejoras = {}
	decisiones = []
	turno_cerrado = false
	encargos_turno = 0
	fondo_activo = "vista"
	incidente_pendiente = ""
	guardar()


func existe_guardado_valido() -> bool:
	return _leer(RUTA) != null or _leer(RUTA_RESPALDO) != null


func continuar() -> bool:
	var datos = _leer(RUTA)
	if datos == null:
		datos = _leer(RUTA_RESPALDO)
	if datos == null:
		return false
	_aplicar(datos)
	return true


func guardar() -> void:
	# Copia el guardado anterior como respaldo antes de sobrescribir.
	if FileAccess.file_exists(RUTA):
		DirAccess.copy_absolute(RUTA, RUTA_RESPALDO)
	var archivo := FileAccess.open(RUTA, FileAccess.WRITE)
	if archivo == null:
		push_warning("No se pudo guardar la partida.")
		return
	archivo.store_string(JSON.stringify(_empaquetar()))
	archivo.close()


func _empaquetar() -> Dictionary:
	return {
		"version": VERSION_GUARDADO,
		"turno": turno,
		"creditos": creditos,
		"experiencia": experiencia,
		"misiones_hechas": misiones_hechas,
		"repeticiones": repeticiones,
		"mejoras": mejoras,
		"decisiones": decisiones,
		"turno_cerrado": turno_cerrado,
		"encargos_turno": encargos_turno,
		"fondo_activo": fondo_activo,
	}


func _leer(ruta: String):
	## Devuelve el diccionario si el archivo es válido; si no, null.
	if not FileAccess.file_exists(ruta):
		return null
	var texto := FileAccess.get_file_as_string(ruta)
	var datos = JSON.parse_string(texto)
	if typeof(datos) != TYPE_DICTIONARY:
		return null
	if int(datos.get("version", 0)) != VERSION_GUARDADO:
		return null
	if not datos.has("turno") or not datos.has("creditos"):
		return null
	return datos


func _aplicar(d: Dictionary) -> void:
	turno = clampi(int(d.get("turno", 1)), 1, TURNO_MAXIMO)
	creditos = int(d.get("creditos", 0))
	experiencia = int(d.get("experiencia", 0))
	misiones_hechas = d.get("misiones_hechas", {})
	repeticiones = d.get("repeticiones", {})
	mejoras = d.get("mejoras", {})
	decisiones = d.get("decisiones", [])
	turno_cerrado = bool(d.get("turno_cerrado", false))
	encargos_turno = int(d.get("encargos_turno", 0))
	fondo_activo = str(d.get("fondo_activo", "vista"))
	incidente_pendiente = ""
	cambio_recursos.emit()
	cambio_turno.emit()


const RUTA_AJUSTES := "user://ajustes.cfg"


func _ready() -> void:
	# Los ajustes viven en su propio archivo: valen aunque aún no exista partida.
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_AJUSTES) == OK:
		sustos_activos = bool(cfg.get_value("ajustes", "sustos_activos", true))
		volumen = float(cfg.get_value("ajustes", "volumen", 0.8))
		sin_temporizador = bool(cfg.get_value("ajustes", "sin_temporizador", false))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))


func guardar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "sustos_activos", sustos_activos)
	cfg.set_value("ajustes", "volumen", volumen)
	cfg.set_value("ajustes", "sin_temporizador", sin_temporizador)
	cfg.save(RUTA_AJUSTES)


# --- Recursos y misiones ---
func ganar(cred: int, xp: int) -> void:
	creditos += cred
	experiencia += xp
	cambio_recursos.emit()


func gastar(cantidad: int) -> bool:
	if creditos < cantidad:
		return false
	creditos -= cantidad
	cambio_recursos.emit()
	return true


func nivel() -> int:
	return 1 + experiencia / 100


func mision_hecha(id: String) -> bool:
	return misiones_hechas.has(id)


func registrar_decision(caso: String, decision: String, acierto: bool) -> void:
	decisiones.append({
		"turno": turno,
		"caso": caso,
		"decision": decision,
		"acierto": acierto,
	})


func premio_con_repeticion(id: String, base: int) -> int:
	## Cada repetición exacta del mismo encargo paga menos (mínimo 25 %).
	var veces: int = int(repeticiones.get(id, 0))
	var factor := maxf(0.25, 1.0 - 0.35 * veces)
	return int(round(base * factor))


func contar_repeticion(id: String) -> void:
	repeticiones[id] = int(repeticiones.get(id, 0)) + 1


func cerrar_turno() -> void:
	turno_cerrado = true
	guardar()
	cambio_turno.emit()


func avanzar_turno() -> bool:
	if turno >= TURNO_MAXIMO:
		return false
	turno += 1
	turno_cerrado = false
	encargos_turno = 0
	guardar()
	cambio_turno.emit()
	return true
