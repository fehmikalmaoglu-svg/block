class_name GameUI
extends CanvasLayer
## HUD (duraklat, EN İYİ, skor, kombo rozeti), uçan yazılar, ana menü, duraklat menüsü ve oyun sonu ekranı.
## Bütün yazılar Rubik ile çizilir; SVG'lerde yazı yoktur.

signal restart_requested
signal menu_requested
signal play_requested
signal settings_changed(settings: Dictionary)

const KAKAO := Color("#4A2C20")
const UI := "res://assets/ui/"
const FONT := preload("res://assets/fonts/Rubik-Variable.ttf")

var f800: FontVariation
var f700: FontVariation
var f600: FontVariation

var root: Control
var floats: Control  # uçan yazılar; efekt katmanının (2) üstünde
var hud: Control  # skor, rekor, ayarlar; panel açılınca soluklaşır
var score_label: Label
var best_label: Label
var combo_badge: Panel
var combo_label: Label
var combo_dots: Array = []
var settings := {}
var sound: Sound  # main atar; yoksa düğmeler sessiz

var _shown_score := 0.0
var _target_score := 0
var _overlay: Control


func _ready() -> void:
	layer = 1
	f800 = _font(800)
	f700 = _font(700)
	f600 = _font(600)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var fl := CanvasLayer.new()
	fl.layer = 3
	add_child(fl)
	floats = Control.new()
	floats.set_anchors_preset(Control.PRESET_FULL_RECT)
	floats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(floats)
	_build_hud()


func _process(delta: float) -> void:
	if int(_shown_score) != _target_score:
		var step := maxf(1.0, absf(_target_score - _shown_score) * 10.0 * delta)
		_shown_score = move_toward(_shown_score, _target_score, step)
		score_label.text = str(int(_shown_score))


func is_blocking() -> bool:
	return _overlay != null


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var w := 1080.0

	# Duraklat (sol üst)
	var pause := _round_button("icon_pause.svg")
	pause.position = Vector2(40, 96)
	pause.pivot_offset = Vector2(64, 64)
	pause.pressed.connect(show_pause)
	_add_press_bounce(pause)
	hud.add_child(pause)

	# "EN İYİ" kapsülü (orta üst)
	var pill := NinePatchRect.new()
	pill.texture = load(UI + "best_pill.svg")
	pill.patch_margin_left = 44
	pill.patch_margin_right = 44
	pill.patch_margin_top = 44
	pill.patch_margin_bottom = 44
	pill.size = Vector2(380, 88)
	pill.position = Vector2((w - pill.size.x) * 0.5, 116)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(pill)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.size = pill.size
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load(UI + "icon_best.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(64, 64)
	row.add_child(icon)
	row.add_child(_label("EN İYİ", f700, 34, Color("#FFE7B0"), 8))
	best_label = _label("0", f800, 48, Color.WHITE, 10)
	row.add_child(best_label)

	# Büyük skor
	score_label = _label("0", f800, 150, Color.WHITE, 24)
	score_label.add_theme_color_override("font_shadow_color", Color(0.29, 0.17, 0.13, 0.35))
	score_label.add_theme_constant_override("shadow_offset_y", 10)
	score_label.add_theme_constant_override("shadow_outline_size", 24)
	score_label.position = Vector2(0, 196)
	score_label.size = Vector2(w, 170)
	score_label.pivot_offset = score_label.size * 0.5
	hud.add_child(score_label)

	# Kombo rozeti (skorun altında; seri 2+ iken görünür)
	combo_badge = Panel.new()
	combo_badge.size = Vector2(390, 78)
	combo_badge.position = Vector2((w - combo_badge.size.x) * 0.5, 368)
	combo_badge.pivot_offset = combo_badge.size * 0.5
	combo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_badge.scale = Vector2.ZERO
	hud.add_child(combo_badge)
	combo_label = _label("", f800, 42, Color.WHITE, 10)
	combo_label.position = Vector2(14, 0)
	combo_label.size = Vector2(260, 70)
	combo_badge.add_child(combo_label)
	for i in 3:  # seri bozulmadan önce kalan hamle hakkı
		var dot := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = Color.WHITE
		ds.set_corner_radius_all(12)
		dot.add_theme_stylebox_override("panel", ds)
		dot.size = Vector2(22, 22)
		dot.position = Vector2(280 + i * 32, 24)
		dot.pivot_offset = Vector2(11, 11)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		combo_badge.add_child(dot)
		combo_dots.append(dot)


func set_score(value: int, animate := true) -> void:
	_target_score = value
	if not animate:
		_shown_score = value
		score_label.text = str(value)
		return
	var tw := score_label.create_tween()
	tw.tween_property(score_label, "scale", Vector2.ONE * 1.1, 0.08)
	tw.tween_property(score_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_best(value: int) -> void:
	best_label.text = str(value)


## Kombo seviyesinin rengi: sarı → turuncu → pembe → mor → mavi.
static func combo_color(n: int) -> Color:
	if n >= 10:
		return Color("#3A8CFF")
	if n >= 7:
		return Color("#A35BFF")
	if n >= 5:
		return Color("#FF4F8B")
	if n >= 3:
		return Color("#FF7A2E")
	return Color("#FFB020")


## Skorun altındaki rozet. remaining = seri bozulmadan önce kalan hamle (0..3).
func set_combo(streak: int, remaining: int) -> void:
	var show := streak >= 2
	if show:
		var sb := StyleBoxFlat.new()
		var col := combo_color(streak)
		sb.bg_color = col
		sb.set_corner_radius_all(40)
		sb.border_color = col.darkened(0.25)
		sb.border_width_bottom = 8
		sb.shadow_color = Color(0.29, 0.17, 0.13, 0.25)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 5)
		combo_badge.add_theme_stylebox_override("panel", sb)
		combo_label.add_theme_color_override("font_outline_color", col.darkened(0.45))
		var changed := combo_label.text != "COMBO ×%d" % streak
		combo_label.text = "COMBO ×%d" % streak
		for i in combo_dots.size():
			var d: Panel = combo_dots[i]
			var on := i < remaining
			d.modulate = Color.WHITE if on else Color(1, 1, 1, 0.3)
			d.scale = Vector2.ONE if on else Vector2.ONE * 0.7
		if changed or combo_badge.scale.x < 0.5:
			var tw := combo_badge.create_tween()
			tw.tween_property(combo_badge, "scale", Vector2.ONE * 1.18, 0.12).set_ease(Tween.EASE_OUT)
			tw.tween_property(combo_badge, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif combo_badge.scale.x > 0.0:
		combo_label.text = ""
		combo_badge.create_tween().tween_property(combo_badge, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------- Uçan yazılar

## Ekranın ortasında zıplayan yazı. color = yazı rengi (beyaz kenarlı), big = arkada patlama görseli.
func show_combo(text: String, at_y: float, big: bool, color := Color.WHITE, delay := 0.0) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5, at_y)
	floats.add_child(c)
	if big:
		var burst := TextureRect.new()
		burst.texture = load("res://assets/fx/fx_combo_burst.png")
		burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		burst.size = Vector2(440, 440)
		burst.position = -burst.size * 0.5
		burst.pivot_offset = burst.size * 0.5
		burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(burst)
		burst.create_tween().tween_property(burst, "rotation", 0.6, 1.2 + delay)
	var white := color == Color.WHITE
	var l := _label(text, f800, 104 if big else 88, color, 20)
	l.add_theme_color_override("font_outline_color", KAKAO if white else Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0.29, 0.17, 0.13, 0.4))
	l.add_theme_constant_override("shadow_offset_y", 8)
	l.add_theme_constant_override("shadow_outline_size", 20)
	l.size = Vector2(1060, 180)
	l.position = -l.size * 0.5
	c.add_child(l)
	c.scale = Vector2.ZERO
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2.ONE * 1.12, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.5)
	tw.set_parallel()
	tw.tween_property(c, "modulate:a", 0.0, 0.35)
	tw.tween_property(c, "position:y", at_y - 90.0, 0.35)
	tw.chain().tween_callback(c.queue_free)


## Tahtada, silinen yerin üstünden yükselen puan yazısı: "+120 ×3".
func show_points(points: int, mult: int, at: Vector2) -> void:
	var text := "+%d" % points
	if mult >= 2:
		text += " ×%d" % mult
	var l := _label(text, f800, 66, Color.WHITE, 16)
	l.add_theme_color_override("font_outline_color", combo_color(mult).darkened(0.35) if mult >= 2 else KAKAO)
	l.size = Vector2(500, 100)
	l.pivot_offset = l.size * 0.5
	var vp := get_viewport().get_visible_rect().size
	at.x = clampf(at.x, 250.0, vp.x - 250.0)
	l.position = at - l.size * 0.5
	floats.add_child(l)
	l.scale = Vector2.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y - 150.0, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.7)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- Ana menü

func show_menu(best: int, theme: Dictionary) -> void:
	if _overlay:
		close_overlay()
	var ov := _open_overlay(Color(1.0, 0.95, 0.9, 0.88))
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x

	# Oyunun adı: harfler tema renklerinde, sırayla zıplar
	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 4)
	title.position = Vector2(0, vp.y * 0.13)
	title.size = Vector2(w, 220)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(title)
	var game_name := "Jöle Blok"
	var k := 0
	for i in game_name.length():
		var ch := game_name[i]
		if ch == " ":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(46, 0)
			title.add_child(gap)
			continue
		var col: Color = theme.colors[k % theme.colors.size()]
		var l := _label(ch, f800, 176, col, 26)
		l.add_theme_color_override("font_outline_color", Color.WHITE)
		l.add_theme_color_override("font_shadow_color", Color(0.29, 0.17, 0.13, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 12)
		l.add_theme_constant_override("shadow_outline_size", 26)
		l.custom_minimum_size = Vector2(0, 220)
		title.add_child(l)
		var tw := l.create_tween().set_loops()
		tw.tween_interval(0.12 * k)
		tw.tween_property(l, "position:y", -26.0, 0.25).as_relative().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(l, "position:y", 26.0, 0.3).as_relative().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
		tw.tween_interval(2.2 - 0.12 * k)
		k += 1

	var stage := _cube_stage(theme, &"held", Vector2(760, 300))
	stage.position = Vector2((w - 760) * 0.5, vp.y * 0.13 + 250)
	ov.add_child(stage)

	var bp := NinePatchRect.new()
	bp.texture = load(UI + "best_pill.svg")
	bp.patch_margin_left = 44
	bp.patch_margin_right = 44
	bp.patch_margin_top = 44
	bp.patch_margin_bottom = 44
	bp.size = Vector2(440, 96)
	bp.position = Vector2((w - bp.size.x) * 0.5, vp.y * 0.13 + 590)
	ov.add_child(bp)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.size = bp.size
	bp.add_child(row)
	var bi := TextureRect.new()
	bi.texture = load(UI + "icon_best.svg")
	bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bi.custom_minimum_size = Vector2(70, 70)
	row.add_child(bi)
	row.add_child(_label("EN İYİ", f700, 38, Color("#FFE7B0"), 8))
	row.add_child(_label(str(best), f800, 54, Color.WHITE, 10))

	var play := _button("Oyna", "primary", Vector2(560, 170))
	play.add_theme_font_size_override("font_size", 76)
	play.position = Vector2((w - 560) * 0.5, vp.y * 0.13 + 760)
	play.pivot_offset = play.size * 0.5
	play.pressed.connect(func() -> void:
		close_overlay()
		play_requested.emit())
	ov.add_child(play)
	var pulse := play.create_tween().set_loops()
	pulse.tween_property(play, "scale", Vector2.ONE * 1.05, 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)

	var toggles := _toggle_row()
	toggles.position = Vector2((w - toggles.size.x) * 0.5, vp.y * 0.13 + 1000)
	ov.add_child(toggles)


# ---------------------------------------------------------------- Duraklat

func show_pause() -> void:
	if _overlay:
		return
	var w := 820.0
	var card := _open_card(Vector2(w, 920), "Duraklatıldı", Color("#FFB020"), Color("#D98A00"))
	var toggles := _toggle_row()
	toggles.position = Vector2((w - toggles.size.x) * 0.5, 120)
	card.add_child(toggles)
	var items := [
		["Devam Et", "primary", func() -> void: close_overlay()],
		["Tekrar Oyna", "secondary", func() -> void:
			close_overlay()
			restart_requested.emit()],
		["Ana Menü", "secondary", func() -> void:
			close_overlay()
			menu_requested.emit()],
	]
	for i in items.size():
		var it: Array = items[i]
		var b := _button(it[0], it[1], Vector2(520, 140))
		b.position = Vector2((w - 520) * 0.5, 360 + i * 175)
		b.pressed.connect(it[2])
		card.add_child(b)
	var close := _round_button("icon_close.svg")
	close.position = Vector2(w - 110, -30)
	close.pressed.connect(close_overlay)
	card.add_child(close)


## Eski ad: ayarlar artık duraklat menüsünde.
func show_settings() -> void:
	show_pause()


## Ses / müzik / titreşim yuvarlak düğmeleri, altlarında etiketleri.
func _toggle_row() -> Control:
	var rows := [
		["sound", "Ses", "icon_sound_on.svg", "icon_sound_off.svg"],
		["music", "Müzik", "icon_music_on.svg", "icon_music_off.svg"],
		["vibration", "Titreşim", "icon_vibration.svg", "icon_vibration.svg"],
	]
	var box := Control.new()
	box.size = Vector2(3 * 128 + 2 * 90, 190)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in rows.size():
		var r: Array = rows[i]
		var key: String = r[0]
		var b := _round_button(r[2])
		b.position = Vector2(i * 218, 0)
		b.pivot_offset = Vector2(64, 64)
		_add_press_bounce(b)
		box.add_child(b)
		var l := _label(r[1], f700, 38, KAKAO, 0)
		l.position = Vector2(i * 218 - 46, 132)
		l.size = Vector2(220, 56)
		box.add_child(l)
		var refresh := func() -> void:
			var on: bool = settings.get(key, true)
			b.icon = load(UI + (r[2] if on else r[3]))
			b.modulate = Color.WHITE if on else Color(0.7, 0.7, 0.7)
		refresh.call()
		b.pressed.connect(func() -> void:
			settings[key] = not settings.get(key, true)
			refresh.call()
			settings_changed.emit(settings))
	return box


# ---------------------------------------------------------------- Oyun sonu

func show_game_over(score: int, best: int, is_record: bool, theme: Dictionary) -> void:
	if _overlay:
		close_overlay()
	var w := 820.0
	var card := _open_card(Vector2(w, 1090), "Oyun Bitti", Color("#FF7FA8"), Color("#D9577F"))

	# Oyunun kendi küpleri: üzgün ya da (rekorda) sevinçli
	var stage := _cube_stage(theme, &"held" if is_record else &"sad", Vector2(640, 250))
	stage.position = Vector2((w - 640) * 0.5, 185 if is_record else 150)
	card.add_child(stage)

	var cap := _label("SKOR", f700, 44, Color("#C9A08A"), 0)
	cap.position = Vector2(0, 410)
	cap.size = Vector2(w, 56)
	card.add_child(cap)
	var s := _label("0", f800, 150, Color("#FF6F9C"), 22)
	s.add_theme_color_override("font_outline_color", Color.WHITE)
	s.add_theme_color_override("font_shadow_color", Color(0.29, 0.17, 0.13, 0.22))
	s.add_theme_constant_override("shadow_offset_y", 8)
	s.add_theme_constant_override("shadow_outline_size", 22)
	s.position = Vector2(0, 460)
	s.size = Vector2(w, 180)
	s.pivot_offset = s.size * 0.5
	card.add_child(s)
	var count := card.create_tween()
	count.tween_interval(0.45)
	# Sayı yükselirken tık sesi: en sık 55 ms'de bir, sona yaklaştıkça perde yükselir.
	var last_tick := [-1.0]
	count.tween_method(func(v: float) -> void:
		var shown := str(int(v))
		if shown != s.text:
			var now := Time.get_ticks_msec() / 1000.0
			if sound and now - last_tick[0] > 0.055:
				last_tick[0] = now
				sound.play(&"tick", 1.0 + 0.6 * (v / maxf(score, 1.0)))
		s.text = shown, 0.0, float(score), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	count.tween_callback(func() -> void:
		if sound and score > 0:
			sound.play(&"score_done"))
	count.tween_property(s, "scale", Vector2.ONE * 1.12, 0.08)
	count.tween_property(s, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(0, 640)
	row.size = Vector2(w, 70)
	card.add_child(row)
	var bi := TextureRect.new()
	bi.texture = load(UI + "icon_best.svg")
	bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bi.custom_minimum_size = Vector2(64, 64)
	row.add_child(bi)
	row.add_child(_label("EN İYİ  %d" % best, f700, 50, KAKAO, 0))

	var again := _button("Tekrar Oyna", "primary", Vector2(480, 140))
	again.position = Vector2((w - 480) * 0.5, 750)
	again.pressed.connect(func() -> void:
		close_overlay()
		restart_requested.emit())
	card.add_child(again)
	var home := _button("Ana Menü", "secondary", Vector2(420, 124))
	home.position = Vector2((w - 420) * 0.5, 910)
	home.pressed.connect(func() -> void:
		close_overlay()
		menu_requested.emit())
	card.add_child(home)

	if is_record:
		var badge := TextureRect.new()
		badge.texture = load(UI + "new_record_badge.svg")
		badge.position = Vector2((w - 360) * 0.5, 72)
		badge.pivot_offset = Vector2(180, 70)
		badge.rotation = deg_to_rad(-3)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(badge)
		var bl := _label("Yeni Rekor!", f800, 46, Color.WHITE, 10)
		bl.size = Vector2(360, 130)
		badge.add_child(bl)
		badge.scale = Vector2.ZERO
		var tw := badge.create_tween()
		tw.tween_interval(1.4)
		tw.tween_property(badge, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Paneldeki küçük 3D sahne: temanın küplerinden üçü verilen animasyonla.
func _cube_stage(theme: Dictionary, anim: StringName, stage_size: Vector2) -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size = stage_size
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.size = Vector2i(stage_size)
	svc.add_child(sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1E6")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -25, 0)
	sun.light_energy = 1.1
	sv.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 5.4
	cam.rotation_degrees = Vector3(-60, 0, 0)
	cam.position = cam.transform.basis.z * 20.0 + Vector3(0, 0.1, 0)
	sv.add_child(cam)
	var scene: PackedScene = load(theme.scene)
	var flavors := [0, 2, 5]
	for i in 3:
		var c := scene.instantiate()
		c.set_script(preload("res://scripts/cube.gd"))
		c.theme = theme
		c.flavor = flavors[i]
		c.start_anim = anim
		sv.add_child(c)
		c.position = Vector3((i - 1) * 1.55, 0, 0)
		c.rotation_degrees = Vector3(0, (i - 1) * -10.0, 0)
	return svc


# ---------------------------------------------------------------- Kart altyapısı

## Ortada yuvarlak köşeli gölgeli kart + üstte taşan renkli başlık kapsülü.
func _open_card(card_size: Vector2, title: String, title_color: Color, title_edge: Color) -> Panel:
	var ov := _open_overlay(Color(0.16, 0.08, 0.06, 0.55))
	var card := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF8F2")
	sb.set_corner_radius_all(56)
	sb.border_color = Color("#F1DCCB")
	sb.border_width_bottom = 14
	sb.shadow_color = Color(0.29, 0.17, 0.13, 0.28)
	sb.shadow_size = 28
	sb.shadow_offset = Vector2(0, 14)
	card.add_theme_stylebox_override("panel", sb)
	card.size = card_size
	var target := (get_viewport().get_visible_rect().size - card_size) * 0.5 + Vector2(0, 50)
	card.position = Vector2(target.x, -card_size.y - 200)
	ov.add_child(card)

	var pill := Panel.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = title_color
	ps.set_corner_radius_all(64)
	ps.border_color = title_edge
	ps.border_width_bottom = 12
	ps.shadow_color = Color(0.29, 0.17, 0.13, 0.2)
	ps.shadow_size = 10
	ps.shadow_offset = Vector2(0, 6)
	pill.add_theme_stylebox_override("panel", ps)
	pill.size = Vector2(500, 128)
	pill.position = Vector2((card_size.x - 500) * 0.5, -64)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pill)
	var shine := Panel.new()  # üstte jöle parlaması
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(1, 1, 1, 0.35)
	sh.set_corner_radius_all(20)
	shine.add_theme_stylebox_override("panel", sh)
	shine.position = Vector2(40, 14)
	shine.size = Vector2(420, 20)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(shine)
	var t := _label(title, f800, 76, Color.WHITE, 14)
	t.add_theme_color_override("font_outline_color", title_edge.darkened(0.25))
	t.size = Vector2(500, 116)
	pill.add_child(t)

	card.create_tween().tween_property(card, "position", target, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return card


## Tam ekran, dokunmayı tutan katman; HUD soluklaşır.
func _open_overlay(color: Color) -> ColorRect:
	var ov := ColorRect.new()
	ov.color = color
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(ov)
	_overlay = ov
	ov.modulate.a = 0.0
	var tw := ov.create_tween().set_parallel()
	tw.tween_property(ov, "modulate:a", 1.0, 0.2)
	tw.tween_property(hud, "modulate:a", 0.0, 0.2)
	return ov


func close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
		hud.create_tween().tween_property(hud, "modulate:a", 1.0, 0.2)


# ---------------------------------------------------------------- Yardımcılar

func _font(weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = FONT
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("wght"): weight}
	return fv


func _label(text: String, font: Font, font_size: int, color := Color.WHITE, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", KAKAO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, kind: String, button_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = button_size
	b.size = button_size
	var normal := StyleBoxTexture.new()
	normal.texture = load(UI + "button_%s.svg" % kind)
	normal.set_texture_margin_all(56)
	# Yazı düğmenin üst yüzüne ortalansın: yüz normalde 6..H-14, basılıyken 12..H-8.
	# (İç boşluk verilmezse Godot 56 px'lik doku kenarını kullanır, yazı aşağı kayar.)
	normal.content_margin_top = 0
	normal.content_margin_bottom = 8
	var pressed := StyleBoxTexture.new()
	pressed.texture = load(UI + "button_%s_pressed.svg" % kind)
	pressed.set_texture_margin_all(56)
	pressed.content_margin_top = 4
	pressed.content_margin_bottom = 0
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, normal if st != "focus" else StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_font_override("font", f700)
	b.add_theme_font_size_override("font_size", 58)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_constant_override("outline_size", 12)
	b.add_theme_color_override("font_outline_color", KAKAO)
	b.button_down.connect(_click)
	return b


func _round_button(icon_file: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 128)
	b.size = Vector2(128, 128)
	var normal := StyleBoxTexture.new()
	normal.texture = load(UI + "button_round.svg")
	normal.content_margin_bottom = 8  # daire merkezi y=60 (basılıyken 66)
	var pressed := StyleBoxTexture.new()
	pressed.texture = load(UI + "button_round_pressed.svg")
	pressed.content_margin_top = 4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.icon = load(UI + icon_file)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.button_down.connect(_click)
	return b


func _click() -> void:
	if sound:
		sound.play(&"click")


func _add_press_bounce(c: Control) -> void:
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			var tw := c.create_tween()
			tw.tween_property(c, "scale", Vector2.ONE * 0.88, 0.06)
			tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
