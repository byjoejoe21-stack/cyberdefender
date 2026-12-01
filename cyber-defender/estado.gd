extends Node
## Autoload "Estado": progreso, recursos, racha, nivel de Glitch, logros y guardado.
## Todas las ventanas leen y escriben aquí; ninguna guarda datos por su cuenta.

signal cambio_recursos
signal cambio_turno
signal cambio_glitch
signal aviso(titulo: String, texto: String)
signal logro_desbloqueado(id: String)

const VERSION_GUARDADO := 2
const RUTA := "user://guardado.json"
const RUTA_RESPALDO := "user://guardado.bak"
const RUTA_AJUSTES := "user://ajustes.cfg"
const TURNO_MAXIMO := 3
const VIDAS_INFINITO := 3
const RANGOS := ["Novato", "Técnico", "Analista", "Cazador", "Guardián", "Leyenda"]

# --- Progreso (se guarda) ---
var turno := 1
var creditos := 0
var experiencia := 0
var misiones_hechas := {}
var repeticiones := {}
var mejoras := {}
var decisiones := []
var turno_cerrado := false
var encargos_turno := 0
var fondo_activo := "vista"
var acceso_glitch := 10.0     # 0 a 100: cuánto control tiene Glitch
var racha := 0
var mejor_racha := 0
var logros := {}
var stats := {}               # contadores para logros y estadísticas
var mensajes_vistos := {}     # mensajes del chat ya entregados
var modo := "historia"        # "historia" o "infinito"
var vidas := VIDAS_INFINITO
var puntos_infinito := 0

# --- Ajustes (archivo aparte) ---
var sustos_activos := true
var volumen := 0.8
var volumen_musica := 0.6
var sin_temporizador := false
var record_infinito := 0

# --- Solo en memoria ---
var incidente_pendiente := ""
var hora_min := 480           # 08:00


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_AJUSTES) == OK:
		sustos_activos = bool(cfg.get_value("ajustes", "sustos_activos", true))
		volumen = float(cfg.get_value("ajustes", "volumen", 0.8))
		volumen_musica = float(cfg.get_value("ajustes", "volumen_musica", 0.6))
		sin_temporizador = bool(cfg.get_value("ajustes", "sin_temporizador", false))
		record_infinito = int(cfg.get_value("ajustes", "record_infinito", 0))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))


func guardar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "sustos_activos", sustos_activos)
	cfg.set_value("ajustes", "volumen", volumen)
	cfg.set_value("ajustes", "volumen_musica", volumen_musica)
	cfg.set_value("ajustes", "sin_temporizador", sin_temporizador)
	cfg.set_value("ajustes", "record_infinito", record_infinito)
	cfg.save(RUTA_AJUSTES)


# ---------------- Partida ----------------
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
	acceso_glitch = 10.0
	racha = 0
	mejor_racha = 0
	logros = {}
	stats = {}
	mensajes_vistos = {}
	modo = "historia"
	vidas = VIDAS_INFINITO
	puntos_infinito = 0
	incidente_pendiente = ""
	hora_min = 480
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
		"version": VERSION_GUARDADO, "turno": turno, "creditos": creditos,
		"experiencia": experiencia, "misiones_hechas": misiones_hechas,
		"repeticiones": repeticiones, "mejoras": mejoras, "decisiones": decisiones,
		"turno_cerrado": turno_cerrado, "encargos_turno": encargos_turno,
		"fondo_activo": fondo_activo, "acceso_glitch": acceso_glitch,
		"racha": racha, "mejor_racha": mejor_racha, "logros": logros,
		"stats": stats, "mensajes_vistos": mensajes_vistos, "modo": modo,
		"vidas": vidas, "puntos_infinito": puntos_infinito,
	}


func _leer(ruta: String):
	if not FileAccess.file_exists(ruta):
		return null
	var datos = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if typeof(datos) != TYPE_DICTIONARY:
		return null
	# Acepta guardados de la versión 1 (se completan con valores por defecto).
	var v := int(datos.get("version", 0))
	if v < 1 or v > VERSION_GUARDADO:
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
	acceso_glitch = float(d.get("acceso_glitch", 10.0))
	racha = int(d.get("racha", 0))
	mejor_racha = int(d.get("mejor_racha", 0))
	logros = d.get("logros", {})
	stats = d.get("stats", {})
	mensajes_vistos = d.get("mensajes_vistos", {})
	modo = str(d.get("modo", "historia"))
	vidas = int(d.get("vidas", VIDAS_INFINITO))
	puntos_infinito = int(d.get("puntos_infinito", 0))
	incidente_pendiente = ""
	hora_min = 480
	cambio_recursos.emit()
	cambio_turno.emit()
	cambio_glitch.emit()


# ---------------- Recursos ----------------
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


func rango() -> String:
	return RANGOS[clampi((nivel() - 1) / 2, 0, RANGOS.size() - 1)]


func mision_hecha(id: String) -> bool:
	return misiones_hechas.has(id)


func registrar_decision(caso: String, decision: String, acierto: bool) -> void:
	decisiones.append({"turno": turno, "caso": caso, "decision": decision, "acierto": acierto})


func premio_con_repeticion(id: String, base: int) -> int:
	var veces: int = int(repeticiones.get(id, 0))
	return int(round(base * maxf(0.25, 1.0 - 0.35 * veces)))


func contar_repeticion(id: String) -> void:
	repeticiones[id] = int(repeticiones.get(id, 0)) + 1


# ---------------- Racha y Glitch ----------------
func mult_racha() -> float:
	return 1.0 + 0.25 * minf(float(racha), 4.0)


func stat(clave: String) -> int:
	return int(stats.get(clave, 0))


func stat_sumar(clave: String, n: int = 1) -> void:
	stats[clave] = stat(clave) + n


func sumar_glitch(v: float) -> void:
	acceso_glitch = clampf(acceso_glitch + v, 0.0, 100.0)
	cambio_glitch.emit()


func registrar_resultado(acierto: bool, hubo_incidente: bool) -> void:
	## Llamar una vez por cada caso resuelto: actualiza racha, Glitch y logros.
	if acierto and not hubo_incidente:
		racha += 1
		mejor_racha = maxi(mejor_racha, racha)
		stat_sumar("correctos")
		sumar_glitch(-6.0)
	else:
		racha = 0
		stat_sumar("errores")
		sumar_glitch(20.0 if hubo_incidente else 12.0)
	cambio_recursos.emit()
	evaluar_logros()


func evaluar_logros() -> void:
	if stat("correctos") >= 1: dar_logro("primer_caso")
	if racha >= 3: dar_logro("racha3")
	if racha >= 6: dar_logro("racha6")
	if stat("incidentes") >= 1: dar_logro("cuarentena")
	if stat("sin_ayuda") >= 1: dar_logro("sin_ayuda")
	if stat("falsa_alarma") >= 1: dar_logro("falsa_alarma")
	if stat("compras") >= 1: dar_logro("comprador")
	if stat("popups_ok") >= 5: dar_logro("popups5")
	if stat("trampas") >= 1: dar_logro("trampa")
	if stat("detective") >= 1: dar_logro("detective")
	if stat("infinito") >= 10: dar_logro("infinito10")
	if stat("glitch_vencido") >= 1: dar_logro("glitch_vencido")
	if mejoras.size() >= 4: dar_logro("coleccionista")


func dar_logro(id: String) -> void:
	if logros.has(id) or not Logros.LISTA.has(id):
		return
	logros[id] = true
	var l: Dictionary = Logros.LISTA[id]
	ganar(int(l.get("premio", 20)), 15)
	aviso.emit("Logro: " + str(l["nombre"]), str(l["desc"]))
	logro_desbloqueado.emit(id)
	guardar()


# ---------------- Reloj del turno ----------------
func avanzar_hora(minutos: int) -> void:
	hora_min = mini(hora_min + minutos, 24 * 60 - 1)


func hora_texto() -> String:
	return "%02d:%02d" % [hora_min / 60, hora_min % 60]


# ---------------- Turnos ----------------
func cerrar_turno() -> void:
	turno_cerrado = true
	if turno >= TURNO_MAXIMO:
		dar_logro("gloria")
	guardar()
	cambio_turno.emit()


func avanzar_turno() -> bool:
	if turno >= TURNO_MAXIMO:
		return false
	turno += 1
	turno_cerrado = false
	encargos_turno = 0
	hora_min = 480
	guardar()
	cambio_turno.emit()
	return true


# ---------------- Modo infinito (Guardia) ----------------
func iniciar_infinito() -> void:
	modo = "infinito"
	vidas = VIDAS_INFINITO
	puntos_infinito = 0
	acceso_glitch = 25.0
	racha = 0
	guardar()
	cambio_turno.emit()
	cambio_recursos.emit()
	cambio_glitch.emit()


func sumar_puntos_infinito(base: int) -> void:
	puntos_infinito += int(round(base * mult_racha()))
	stat_sumar("infinito")
	cambio_recursos.emit()


func perder_vida() -> void:
	vidas = maxi(vidas - 1, 0)
	if vidas == 0:
		terminar_infinito()
	cambio_recursos.emit()


func terminar_infinito() -> void:
	if puntos_infinito > record_infinito:
		record_infinito = puntos_infinito
		guardar_ajustes()
		aviso.emit("¡Nuevo récord!", "%d puntos en la Guardia." % record_infinito)
	guardar()
	cambio_turno.emit()


func salir_infinito() -> void:
	modo = "historia"
	guardar()
	cambio_turno.emit()
	cambio_recursos.emit()
