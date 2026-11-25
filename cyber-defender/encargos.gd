class_name Encargos
## Generador de encargos extra: mismas ideas, distintos nombres, días y archivos.
## El premio baja si repites la misma plantilla (lo calcula Estado).

const NOMBRES := ["Ana Paredes", "Luis Cordero", "Sofía Salazar", "Diego Mora", "Elena Vásquez", "Pablo Ibarra"]
const DIAS := ["lunes", "martes", "miércoles", "jueves", "viernes"]
const MONTOS := ["120", "340", "89", "575", "210"]
const DOMINIOS_FALSOS := ["empresa-1ocal.com", "empresa.local.co", "empresa-corp.top", "empresa-m.net"]
const SERVICIOS := ["Correo", "Intranet", "Nube", "VPN"]


static func generar(turno: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var plantilla: int = rng.randi_range(0, 3)
	var nombre: String = NOMBRES[rng.randi_range(0, NOMBRES.size() - 1)]
	var dia: String = DIAS[rng.randi_range(0, DIAS.size() - 1)]
	var monto: String = MONTOS[rng.randi_range(0, MONTOS.size() - 1)]
	var falso: String = DOMINIOS_FALSOS[rng.randi_range(0, DOMINIOS_FALSOS.size() - 1)]
	var servicio: String = SERVICIOS[rng.randi_range(0, SERVICIOS.size() - 1)]
	var usuario := nombre.split(" ")[0].to_lower().replace("í", "i").replace("é", "e")
	var uid := "%d_%d" % [turno, rng.randi()]

	match plantilla:
		0:
			return _caso("enc_factura_falsa", uid, nombre, usuario + "@" + falso,
				"Factura de $%s pendiente" % monto,
				"Hola, te dejo la factura de $%s. Necesito que la abras antes del %s o se cancela el pago." % [monto, dia],
				{}, "factura_%s.pdf.exe" % monto, true, "adjunto", 45, 30,
				[{"zona": "remitente", "texto": "El dominio %s imita al de la empresa pero no es empresa.local." % falso},
				 {"zona": "adjunto", "texto": "Doble extensión: parece PDF pero termina en .exe."},
				 {"zona": "cuerpo", "texto": "Mete prisa con una fecha límite."}],
				"%s responde por chat: «No envié ninguna factura.»" % nombre,
				"Un remitente que imita el dominio, más un adjunto con doble extensión, es una señal clara. Verificar por otro canal habría bastado.")
		1:
			return _caso("enc_recibo_real", uid, nombre, usuario + "@empresa.local",
				"Recibo de la compra del %s" % dia,
				"Te adjunto el recibo de la compra que hicimos el %s, para el archivo del área." % dia,
				{}, "recibo_%s.pdf" % monto, false, "", 25, 15,
				[{"zona": "remitente", "texto": "Dirección interna y compañero de tu área."},
				 {"zona": "adjunto", "texto": "Un PDF normal, sin doble extensión."},
				 {"zona": "cuerpo", "texto": "Hace referencia a una compra real, sin prisa ni amenazas."}],
				"%s confirma: «Sí, te lo mandé yo.»" % nombre,
				"Legítimo: remitente interno, contexto real y archivo esperado. No todo se reporta.")
		2:
			return _caso("enc_clave_falsa", uid, "Mesa de " + servicio, "ayuda@" + falso,
				"Acceso a %s suspendido" % servicio,
				"Detectamos actividad rara en tu cuenta de %s. Verifica tu identidad hoy o se cerrará tu acceso." % servicio,
				{"texto": "https://empresa.local/verificar", "destino": "http://" + falso + "/verificar-cuenta"},
				"", true, "contrasena", 45, 30,
				[{"zona": "remitente", "texto": "El dominio %s no es el de Soporte TI." % falso},
				 {"zona": "enlace", "texto": "El texto parece interno, pero el destino real es otro sitio."},
				 {"zona": "cuerpo", "texto": "Amenaza con cerrar el acceso para apurarte."}],
				"Soporte TI: «Nosotros no pedimos verificar cuentas por correo.»",
				"Enlaces que parecen internos pero llevan fuera sirven para robar contraseñas. Se verifica con Soporte TI, no con el enlace.")
		_:
			return _caso("enc_solicitud_real", uid, nombre, usuario + "@empresa.local",
				"¿Puedes revisar este documento?",
				"Hola, ¿puedes revisar el documento de la reunión del %s antes del cierre? Gracias por tu ayuda." % dia,
				{}, "acta_reunion.docx", false, "", 25, 15,
				[{"zona": "remitente", "texto": "Compañero de la empresa, dirección correcta."},
				 {"zona": "adjunto", "texto": "Un .docx (sin macros) con nombre coherente con la reunión."},
				 {"zona": "cuerpo", "texto": "Pide algo normal de trabajo, sin presión."}],
				"%s: «Sí, el acta es mía.»" % nombre,
				"Legítimo: es una petición de trabajo normal de un compañero, con adjunto esperable.")


static func _caso(plantilla: String, uid: String, remitente: String, direccion: String,
		asunto: String, cuerpo: String, enlace: Dictionary, adjunto: String,
		sospechoso: bool, incidente: String, credito: int, xp: int,
		pistas: Array, verificacion: String, explicacion: String) -> Dictionary:
	return {
		"id": plantilla + "_" + uid,
		"plantilla": plantilla,
		"turno": 0,
		"remitente": remitente,
		"direccion": direccion,
		"asunto": asunto,
		"cuerpo": cuerpo,
		"enlace": enlace,
		"adjunto": adjunto,
		"sospechoso": sospechoso,
		"incidente": incidente,
		"pistas": pistas,
		"verificacion": verificacion,
		"explicacion": explicacion,
		"credito": credito,
		"xp": xp,
		"resuelto": "",
	}
