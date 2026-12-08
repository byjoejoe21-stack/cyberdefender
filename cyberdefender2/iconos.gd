class_name Iconos
## Carga iconos SVG de res://iconos/. Devuelve null si aún no están importados.

static func cargar(nombre: String) -> Texture2D:
	var ruta := "res://iconos/%s.svg" % nombre
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	return null
