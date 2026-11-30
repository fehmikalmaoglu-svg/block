class_name Sound
extends Node
## Ses efektleri ve müzik. Sesler tests/tools/make_audio.py ile sentezlenir (assets/audio).
## "Music" ve "SFX" adlı iki kanal açar; ayarlardaki Ses / Müzik düğmeleri bu kanalları susturur.

const DIR := "res://assets/audio/"
const POOL := 10
## Sık çalınan seslerde perde hafifçe oynasın ki tekrar eden ses kulağı yormasın.
const JITTER := {&"place": 0.06, &"pickup": 0.05, &"spawn": 0.08, &"click": 0.04}
const VOLUME := {&"spawn": -6.0, &"click": -3.0, &"pickup": -2.0, &"tick": -2.0}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var played := {}  # ad -> kaç kez çalındı (testler için)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), -4.0)
	for name in ["pickup", "place", "spawn", "invalid", "clear", "praise", "board_clear", "theme", "game_over", "record", "click", "tick", "score_done"]:
		_streams[StringName(name)] = load(DIR + "sfx_%s.ogg" % name)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	var m: AudioStreamOggVorbis = load(DIR + "music_candy.ogg")
	m.loop = true
	_music.stream = m
	add_child(_music)


## Efekt çalar. pitch: 1 = olduğu gibi (kombo seslerinde yükseltilir).
func play(sfx: StringName, pitch := 1.0) -> void:
	var s: AudioStream = _streams.get(sfx)
	if s == null:
		push_warning("ses yok: %s" % sfx)
		return
	played[sfx] = played.get(sfx, 0) + 1
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	var j: float = JITTER.get(sfx, 0.0)
	p.pitch_scale = pitch * (1.0 + randf_range(-j, j))
	p.volume_db = VOLUME.get(sfx, 0.0)
	p.play()


## Ayarları kanallara uygular: settings.sound / settings.music.
func apply(settings: Dictionary) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), not settings.get("sound", true))
	var on: bool = settings.get("music", true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), not on)
	# Görüntüsüz (headless) çalıştırmada ses sürücüsü sahtedir; müzik açılmaz.
	if on and not _music.playing and DisplayServer.get_name() != "headless":
		_music.volume_db = -30.0
		_music.play()
		_music.create_tween().tween_property(_music, "volume_db", 0.0, 1.5)


## Oyun sonunda müzik kısılır, yeni oyunda geri gelir.
func duck(on: bool) -> void:
	_music.create_tween().tween_property(_music, "volume_db", -14.0 if on else 0.0, 0.6)


func is_music_playing() -> bool:
	return _music.playing


## Kapanışta ses sunucusu çalan akışı tutmasın (yoksa çıkışta sızıntı uyarısı çıkar).
func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	for p in _players:
		p.stop()
		p.stream = null
