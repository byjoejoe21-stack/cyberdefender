class_name Historia
## Mensajes del chat. Llegan solos cuando se cumplen sus condiciones.
## Condiciones (todas opcionales): turno_min, acceso_min, decisiones_min, fin (turno 3 cerrado).
## "de" decide el color y el estilo en la ventana de chat.

const COLORES := {
	"Carlos": "#7fc8ff",
	"Marta": "#ffb3d9",
	"Soporte TI": "#ffd76a",
	"GLITCH": "#5dff8a",
}

const MENSAJES := [
	{"id": "c1", "de": "Carlos", "texto": "Bienvenido al equipo. Tu trabajo es revisar el correo y decidir qué es legítimo y qué se reporta. Si dudas, verifica antes de abrir nada."},
	{"id": "m1", "de": "Marta", "texto": "Hola. Si alguien te dice que le escribí algo raro, no fui yo. Pregunta siempre por otro canal.", "decisiones_min": 1},
	{"id": "g1", "de": "GLITCH", "texto": "hola, técnico nuevo. ¿me ves? soy Pixi.", "decisiones_min": 2},
	{"id": "s1", "de": "Soporte TI", "texto": "Recordatorio: un archivo .exe, .scr o .docm NO es un documento, aunque el nombre diga «factura».", "decisiones_min": 3},
	{"id": "g2", "de": "GLITCH", "texto": "yo era la mascota de este sistema. me apagaron en 2009. cada error tuyo me deja una rendija.", "acceso_min": 35},
	{"id": "m2", "de": "Marta", "texto": "Si un correo mete prisa, respira. La prisa es la señal más vieja del truco.", "turno_min": 2},
	{"id": "g3", "de": "GLITCH", "texto": "me gusta cuando abren adjuntos. es como si me abrieran la puerta.", "turno_min": 2},
	{"id": "g4", "de": "GLITCH", "texto": "ya puedo mover tu cursor. ¿lo notaste?", "acceso_min": 60},
	{"id": "s2", "de": "Soporte TI", "texto": "Nunca pedimos contraseñas ni enlaces para renovarlas. Si alguien lo hace, repórtalo.", "turno_min": 2, "decisiones_min": 6},
	{"id": "c2", "de": "Carlos", "texto": "Hoy toca el incidente combinado. Confío en ti. Si Glitch llega al 100 %, hay que contenerlo.", "turno_min": 3},
	{"id": "g5", "de": "GLITCH", "texto": "último turno. hoy me quedo con todo. ¿o me detienes?", "turno_min": 3, "decisiones_min": 9},
	{"id": "g6", "de": "GLITCH", "texto": "ESTOY ADENTRO", "acceso_min": 85},
	{"id": "c3", "de": "Carlos", "texto": "Buen trabajo. Glitch solo era un programa viejo: los errores de las personas lo hicieron fuerte. Ahora puedes probar la Guardia nocturna.", "fin": true},
]


static func color_de(nombre: String) -> String:
	return COLORES.get(nombre, "#ffffff")


static func siguiente_pendiente() -> Dictionary:
	for m in MENSAJES:
		if Estado.mensajes_vistos.has(m["id"]):
			continue
		if int(m.get("turno_min", 1)) > Estado.turno:
			continue
		if float(m.get("acceso_min", 0)) > Estado.acceso_glitch:
			continue
		if int(m.get("decisiones_min", 0)) > Estado.decisiones.size():
			continue
		if bool(m.get("fin", false)) and not (Estado.turno >= Estado.TURNO_MAXIMO and Estado.turno_cerrado):
			continue
		return m
	return {}


static func entregados() -> Array:
	## Mensajes ya recibidos, en el orden en que llegaron.
	var lista := []
	for m in MENSAJES:
		if Estado.mensajes_vistos.has(m["id"]):
			lista.append([int(Estado.mensajes_vistos[m["id"]]), m])
	lista.sort_custom(func(a, b): return a[0] < b[0])
	var salida := []
	for par in lista:
		salida.append(par[1])
	return salida
