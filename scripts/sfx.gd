extends Node
## Sonidos: una pequeña bolsa de reproductores para efectos y uno para música.
## Si falta algún archivo el juego sigue funcionando.

const NAMES := ["hit", "crit", "special", "dodge", "block", "whiff", "cast", "rayo", "escudo",
	"curar", "acelerar", "aturdir", "contra", "remate", "warn", "deny", "tick", "ready",
	"charge", "stun", "cut", "furia", "ko", "start", "win", "lose"]
const POOL := 12

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			_streams[n] = load(p)
	for i in POOL:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		_players.append(pl)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -13.0
	add_child(_music)
	if ResourceLoader.exists("res://assets/sfx/music.wav"):
		var m: AudioStreamWAV = load("res://assets/sfx/music.wav")
		m.loop_mode = AudioStreamWAV.LOOP_FORWARD
		m.loop_begin = 0
		m.loop_end = int(m.get_length() * m.mix_rate)
		_music.stream = m


func play(n: String, pitch := 1.0, vol_db := 0.0) -> void:
	if not enabled or not _streams.has(n):
		return
	var pl := _players[_next]
	_next = (_next + 1) % POOL
	pl.stream = _streams[n]
	pl.pitch_scale = pitch
	pl.volume_db = vol_db
	pl.play()


func music(on: bool, pitch := 1.0) -> void:
	if _music.stream == null or not enabled:
		return
	_music.pitch_scale = pitch
	if on and not _music.playing:
		_music.play()
	elif not on and _music.playing:
		_music.stop()


func music_pitch(pitch: float) -> void:
	_music.pitch_scale = pitch
