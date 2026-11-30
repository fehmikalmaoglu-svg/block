extends Node3D
## Yüzlü küp. Her temanın .glb örneğine çalışma anında eklenir (main.gd: _make_block).
## Sözleşme (düğüm, malzeme ve animasyon adları): docs/temalar.md
##
## Ruh hali (mood):
##   idle   - arada bir göz kırpar ya da etrafa bakar
##   sleepy - uzun süre hamle yoksa uyuklar
##   held   - sürüklenirken heyecanlı
##   sad    - oyun sonu

const LOOPS: Array[StringName] = [&"idle", &"idle_sleepy", &"held"]

## (tema, renk, önizleme) -> malzeme; bütün küpler paylaşır.
static var _mats := {}

var theme: Dictionary
var flavor := 0
var start_anim: StringName = &"idle"

var _body: MeshInstance3D
var _tint_surface := 0
var _accent_surface := -1  # "tint_accent": süs (ör. çikolata çizgisi), renge göre açık/koyu
var _anim: AnimationPlayer
var _mood: StringName = &"idle"
var _fidget_in := 0.0
var _clearing := false


func _ready() -> void:
	_body = find_child("Body") as MeshInstance3D
	_anim = get_node("AnimationPlayer") as AnimationPlayer
	for i in _body.mesh.get_surface_count():
		var m := _body.mesh.surface_get_material(i)
		if m and m.resource_name == "tint":
			_tint_surface = i
		elif m and m.resource_name == "tint_accent":
			_accent_surface = i
	for n in LOOPS:
		_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_on_finished)
	set_flavor(flavor)
	_play(start_anim)
	if start_anim == &"idle":
		_anim.seek(randf() * 2.0, true)  # küpler aynı anda nefes almasın
	_fidget_in = randf_range(1.0, 6.0)


func _process(delta: float) -> void:
	if _mood != &"idle" or _anim.current_animation != &"idle":
		return
	_fidget_in -= delta
	if _fidget_in <= 0.0:
		_fidget_in = randf_range(3.0, 8.0)
		_play(&"idle_look" if randf() < 0.3 else &"blink")


# ---------------------------------------------------------------- Dışarıdan çağrılanlar

func set_flavor(i: int) -> void:
	flavor = i
	_body.set_surface_override_material(_tint_surface, _material(i, false))
	if _accent_surface >= 0:
		_body.set_surface_override_material(_accent_surface, _material(i, false, true))


## Önizleme: bu küp silinecekse sürüklenen parçanın renginde parlar. -1 = normale dön.
func set_preview(color_index: int) -> void:
	if color_index < 0:
		_body.set_surface_override_material(_tint_surface, _material(flavor, false))
	else:
		_body.set_surface_override_material(_tint_surface, _material(color_index, true))


## spawn, place, pickup, invalid, clear...
func play_anim(anim_name: StringName) -> void:
	if anim_name == &"pickup":
		_mood = &"held"
	elif anim_name in [&"place", &"invalid", &"spawn"]:
		_mood = &"idle"
	elif anim_name == &"clear":
		_clearing = true
	_play(anim_name)


## Sürüklenen parça tezgaha geri döndü.
func relax() -> void:
	_mood = &"idle"
	_play(&"idle")


func set_sleepy(on: bool) -> void:
	if _clearing or _mood == &"sad" or _mood == &"held":
		return
	if on and _mood == &"idle":
		_mood = &"sleepy"
		_play(&"idle_sleepy")
	elif not on and _mood == &"sleepy":
		_mood = &"idle"
		_play(&"idle")


## Yakındaki çizgi silinince sevinir.
func cheer() -> void:
	if _clearing or _mood == &"sad" or _mood == &"held":
		return
	_mood = &"idle"
	_play(&"happy")


func sad() -> void:
	if _clearing:
		return
	_mood = &"sad"
	_play(&"sad")


# ---------------------------------------------------------------- İç

func _play(anim_name: StringName) -> void:
	_anim.play(anim_name, 0.08)


func _on_finished(anim_name: StringName) -> void:
	match anim_name:
		&"clear":
			queue_free()
		&"sad":
			pass
		&"pickup":
			if _mood == &"held":
				_play(&"held")
		_:
			_play(&"idle_sleepy" if _mood == &"sleepy" else &"idle")


## accent = süs malzemesi: açık renkte koyu, koyu renkte açık ton (her renkte görünsün).
func _material(color_index: int, preview: bool, accent := false) -> StandardMaterial3D:
	var key := "%s:%d:%s:%s" % [theme.id, color_index, preview, accent]
	if not _mats.has(key):
		var base := _body.mesh.surface_get_material(_accent_surface if accent else _tint_surface) as StandardMaterial3D
		var m := base.duplicate() as StandardMaterial3D
		var c: Color = theme.colors[color_index]
		if accent:
			if c.get_luminance() > 0.55:
				# Açık renkte süs: aynı ton, daha doygun ve koyu (çamur gibi grileşmesin).
				c = Color.from_hsv(c.h, minf(c.s + 0.35, 0.85), c.v * 0.72)
			else:
				c = c.lightened(0.6)
			m.albedo_color = c
			_mats[key] = m
			return m
		if preview:
			c = c.lightened(0.3)
		var a: float = theme.alpha if not preview else maxf(theme.alpha, 0.95)
		m.albedo_color = Color(c.r, c.g, c.b, a)
		if a < 1.0:
			# Yan yana yarı saydam küplerde çizim sırası karışmasın.
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		else:
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_mats[key] = m
	return _mats[key]
