extends Node
## Autoload "Audio": música con fundido cruzado y efectos de sonido.
## Si un archivo de sonido todavía no está importado, simplemente no suena (no da error).

const MUSICAS := {
	"menu": "res://audio/musica_menu.wav",
	"oficina": "res://audio/musica_oficina.wav",
	"tension": "res://audio/musica_tension.wav",
}
const EFECTOS := ["clic", "abrir", "cerrar", "acierto", "error", "alerta", "logro",
	"glitch", "susto", "turno", "compra", "mensaje"]
const FUNDIDO := 1.2

var _musicas := {}
var _efectos := {}
var _pool: Array[AudioStreamPlayer] = []
var _mus_a: AudioStreamPlayer
var _mus_b: AudioStreamPlayer
var _activo: AudioStreamPlayer
var _nombre_actual := ""


func _ready() -> void:
	for k in MUSICAS:
		if ResourceLoader.exists(MUSICAS[k]):
			_musicas[k] = load(MUSICAS[k])
	for e in EFECTOS:
		var ruta := "res://audio/sfx_%s.wav" % e
		if ResourceLoader.exists(ruta):
			_efectos[e] = load(ruta)

	_mus_a = AudioStreamPlayer.new()
	_mus_b = AudioStreamPlayer.new()
	for p in [_mus_a, _mus_b]:
		p.volume_db = -80.0
		p.finished.connect(_repetir.bind(p))
		add_child(p)
	_activo = _mus_a

	for i in range(8):
		var s := AudioStreamPlayer.new()
		add_child(s)
		_pool.append(s)


func _db_musica() -> float:
	return linear_to_db(maxf(Estado.volumen_musica, 0.0001)) - 3.0


func musica(nombre: String) -> void:
	if nombre == _nombre_actual and _activo.playing:
		return
	if not _musicas.has(nombre):
		return
	_nombre_actual = nombre
	var viejo := _activo
	var nuevo := _mus_b if _activo == _mus_a else _mus_a
	nuevo.stream = _musicas[nombre]
	nuevo.volume_db = -80.0
	nuevo.play()
	_activo = nuevo
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nuevo, "volume_db", _db_musica(), FUNDIDO)
	tw.tween_property(viejo, "volume_db", -80.0, FUNDIDO)
	tw.chain().tween_callback(viejo.stop)


func parar_musica() -> void:
	_nombre_actual = ""
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_mus_a, "volume_db", -80.0, 0.6)
	tw.tween_property(_mus_b, "volume_db", -80.0, 0.6)
	tw.chain().tween_callback(_mus_a.stop)
	tw.chain().tween_callback(_mus_b.stop)


func actualizar_volumen() -> void:
	## Se llama cuando el jugador mueve el control de volumen de la música.
	if _activo.playing:
		_activo.volume_db = _db_musica()


func _repetir(p: AudioStreamPlayer) -> void:
	# Bucle: cuando termina la pista activa, vuelve a empezar.
	if p == _activo and _nombre_actual != "" and _musicas.has(_nombre_actual):
		p.play()


func sfx(nombre: String, volumen_db: float = 0.0) -> void:
	if not _efectos.has(nombre):
		return
	var libre: AudioStreamPlayer = _pool[0]
	for p in _pool:
		if not p.playing:
			libre = p
			break
	libre.stream = _efectos[nombre]
	libre.volume_db = volumen_db
	libre.play()


func segun_glitch(acceso: float) -> void:
	## La música se vuelve tensa cuando Glitch tiene mucho acceso (con histéresis).
	if acceso >= 55.0:
		musica("tension")
	elif acceso < 40.0:
		musica("oficina")
