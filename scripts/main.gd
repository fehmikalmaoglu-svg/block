extends Node
## Oyunun ana akışı: 3D dünya (tepsi, hücreler, bloklar), sürükle-bırak,
## yerleştirme, satır/sütun silme, skor ve oyun sonu.
## Mantık BoardModel'de, şekiller PieceShapes'te, arayüz GameUI'de, efektler GameFX'te.

const CELL_SCENE := preload("res://assets/models/empty_cell.glb")
const TRAY_SCENE := preload("res://assets/models/candy_tray.glb")
const CUBE_SCRIPT := preload("res://scripts/cube.gd")

const BLOCK_Y := 0.54          # blok merkezi (hücre karosunun üstü)
const TRAY_SCALE := 0.55       # tezgahtaki parçaların ölçeği
const DRAG_LIFT_PX := 150.0    # sürüklenen parça parmağın bu kadar üstünde durur
const CAMERA_PITCH := 83.0     # 90 = tam tepeden, küçüldükçe daha yatık
const CELL_LIFT_PX := 53.0     # parça yüksekliğinin yarısı (hücre başına) kadar ek kaldırma
const SLEEP_AFTER := 12.0      # bu kadar saniye hamle yoksa küpler uyuklar
const THEME_EVERY := 10        # seri 10, 20, 30... olunca tema değişir
const NONE := Vector2i(-99, -99)
const STREAK_GRACE := 3        # bu kadar hamle silmeden geçerse seri sıfırlanır

var model := BoardModel.new()
var rng := RandomNumberGenerator.new()
var data := {}

var world: Node3D
var camera: Camera3D
var board_node: Node3D          # tepsinin animasyonlu düğümü; hücreler ve bloklar bunun altında
var cell_nodes: Array = []      # [i] -> hücre örneği
var cell_mats: Array = []       # [i] -> hücrenin kendi malzemesi
var block_nodes: Array = []     # [i] -> küp ya da null
var tray_mesh: MeshInstance3D   # = board_node; tema renkleri için
var theme: Dictionary = {}
var theme_index := 0
var block_scene: PackedScene
var slots: Array = [null, null, null]  # {shape, color, node, home}

var ui: GameUI
var bg_layer: CanvasLayer
var bg_rect: TextureRect
const DEFAULT_BG := "res://assets/ui/background.webp"
var fx: GameFX
var sound: Sound

var score := 0
var best_at_start := 0
var streak := 0
var moves_since_clear := 0
var hand_no := 0                # kaçıncı el (dağıtım ilk ellerde nazik)
var last_hand: Array = []       # önceki elin şekilleri
var is_over := false
var start_with_menu := true  # testler kapatır; oyun ana menüyle açılır

var _dragging := -1
var _drag_touch := -1
var _hover_origin := NONE
var _hover_cells: Array = []
var _hover_blocks: Array = []
var _idle_time := 0.0
var _sleeping := false


func _ready() -> void:
	rng.randomize()
	data = SaveData.load_all()
	_build_background()
	_build_world()
	sound = Sound.new()
	add_child(sound)
	ui = GameUI.new()
	ui.sound = sound
	add_child(ui)
	ui.settings = data
	sound.apply(data)
	ui.restart_requested.connect(new_game)
	ui.menu_requested.connect(_go_menu)
	ui.settings_changed.connect(func(_s: Dictionary) -> void:
		sound.apply(data)
		SaveData.save_all(data))
	fx = GameFX.new()
	add_child(fx)
	new_game()
	if start_with_menu:
		ui.show_menu(data.best, theme)


func _process(delta: float) -> void:
	if is_over or _dragging >= 0 or ui.is_blocking():
		_idle_time = 0.0
		return
	_idle_time += delta
	if not _sleeping and _idle_time > SLEEP_AFTER:
		_sleeping = true
		for b in _all_cubes():
			b.set_sleepy(true)


# ================================================================ Kurulum

func _build_background() -> void:
	bg_layer = CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	bg_rect = _make_bg(load(DEFAULT_BG))
	bg_layer.add_child(bg_rect)


func _make_bg(tex: Texture2D) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


## Temanın arka planı (yoksa varsayılan dükkân). animate = eskisinin üstünde yumuşak geçiş.
func _set_background(animate: bool) -> void:
	var path: String = theme.get("bg", DEFAULT_BG)
	if not ResourceLoader.exists(path):
		path = DEFAULT_BG
	var tex: Texture2D = load(path)
	if bg_rect.texture == tex:
		return
	if not animate:
		bg_rect.texture = tex
		return
	var old := bg_rect
	bg_rect = _make_bg(tex)
	bg_rect.modulate.a = 0.0
	bg_layer.add_child(bg_rect)
	var tw := bg_rect.create_tween()
	tw.tween_property(bg_rect, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(old.queue_free)


func _build_world() -> void:
	world = Node3D.new()
	add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1E6")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("#FFF6EC")
	world.add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 9.9            # 8.8 birimlik tepsi ~960 px genişlikte görünür
	camera.rotation_degrees = Vector3(-CAMERA_PITCH, 0, 0)
	camera.position = camera.transform.basis.z * 30.0
	camera.v_offset = -0.1        # tahta skor kurdelesiyle tezgah arasında ortalansın
	camera.near = 0.1
	camera.far = 100.0
	world.add_child(camera)

	var tray := TRAY_SCENE.instantiate()
	world.add_child(tray)
	board_node = tray.get_node("CandyTray")
	tray_mesh = board_node as MeshInstance3D
	# Tahta sabit durur: tepsi ve hücre animasyonları bilerek kullanılmıyor.
	(tray.get_node("AnimationPlayer") as AnimationPlayer).stop()

	for y in BoardModel.SIZE:
		for x in BoardModel.SIZE:
			var c := CELL_SCENE.instantiate()
			board_node.add_child(c)
			c.position = _cell_pos(Vector2i(x, y), 0.0)
			var mi: MeshInstance3D = c.get_node("EmptyCell")
			var mat := mi.get_active_material(0).duplicate() as StandardMaterial3D
			mi.material_override = mat
			cell_nodes.append(c)
			cell_mats.append(mat)
	block_nodes.resize(BoardModel.SIZE * BoardModel.SIZE)


# ================================================================ Oyun akışı

func new_game() -> void:
	ui.close_overlay()
	for b in block_nodes:
		if is_instance_valid(b):
			b.queue_free()
	block_nodes.fill(null)
	for s in slots:
		if s:
			s.node.queue_free()
	slots = [null, null, null]
	model.reset()
	score = 0
	streak = 0
	moves_since_clear = 0
	hand_no = 0
	last_hand = []
	is_over = false
	best_at_start = data.best
	_dragging = -1
	_drag_touch = -1
	_set_hover(NONE, null)
	ui.set_score(0, false)
	ui.set_best(data.best)
	ui.set_combo(0, 0)
	_idle_time = 0.0
	_sleeping = false
	_apply_theme(0, false)
	sound.duck(false)
	_deal()


func _deal() -> void:
	var hand := PieceShapes.deal(rng, model, {"hand_no": hand_no, "dry": moves_since_clear, "last": last_hand})
	hand_no += 1
	last_hand = hand.map(func(h: Dictionary) -> Array: return h.shape)
	for i in 3:
		var s: Dictionary = hand[i]
		var node := _make_piece(s.shape, s.color, &"spawn")
		world.add_child(node)
		s.node = node
		s.home = _slot_home(i)
		node.position = s.home
		node.scale = Vector3.ONE * TRAY_SCALE
		node.visible = false
		slots[i] = s
		# Lambda düğümü değil kimliğini tutar: beklerken parça yerleştirilip silinirse hata olmasın.
		var id := node.get_instance_id()
		get_tree().create_timer(0.08 * i).timeout.connect(func() -> void:
			var n := instance_from_id(id) as Node3D
			if n:
				n.visible = true
				sound.play(&"spawn")
				for b in n.get_children():
					b.play_anim(&"spawn"))


func _place(slot_i: int, origin: Vector2i) -> void:
	var s: Dictionary = slots[slot_i]
	slots[slot_i] = null
	s.node.queue_free()
	model.place(s.shape, origin, s.color)
	for c: Vector2i in s.shape:
		var p := origin + c
		var b := _make_block(s.color, &"place")
		board_node.add_child(b)
		b.position = _cell_pos(p, BLOCK_Y)
		block_nodes[BoardModel.index(p)] = b
	sound.play(&"place")
	_vibrate(20)

	var gained: int = s.shape.size()
	var lines := model.full_lines()
	var n := BoardModel.line_count(lines)
	if n > 0:
		streak += 1
		moves_since_clear = 0
		var line_pts := BoardModel.line_points(n, streak)
		gained += line_pts
		var cleared := model.clear_lines(lines)
		var center := Vector2(origin) + Vector2(PieceShapes.size_of(s.shape)) * 0.5
		_play_clear(cleared, center, s.color)
		var board_clear := model.is_empty_board()
		if board_clear:
			gained += BoardModel.CLEAR_BOARD_BONUS
		var at := camera.unproject_position(Vector3(center.x - 4.0, BLOCK_Y, center.y - 4.0))
		_announce(n, board_clear, line_pts, at)
	else:
		moves_since_clear += 1
		if moves_since_clear >= STREAK_GRACE:
			streak = 0
	ui.set_combo(streak, STREAK_GRACE - moves_since_clear)

	score += gained
	ui.set_score(score)
	if score > data.best:
		data.best = score
		ui.set_best(score)

	if slots.all(func(x: Variant) -> bool: return x == null):
		_deal()
	_check_game_over()


func _play_clear(cleared: Array[Vector2i], center: Vector2, piece_color: int) -> void:
	# Kombo büyüdükçe silme sesi birer tam ton tizleşir.
	var pitch := pow(2.0, mini(streak - 1, 8) * 2.0 / 12.0)
	get_tree().create_timer(0.16).timeout.connect(func() -> void: sound.play(&"clear", pitch))
	# Önce yeni blok yere otursun, sonra dalga halinde patlasın.
	for p in cleared:
		var i := BoardModel.index(p)
		var id: int = block_nodes[i].get_instance_id()
		block_nodes[i] = null
		var delay := 0.16 + 0.035 * (Vector2(p) + Vector2(0.5, 0.5)).distance_to(center)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			var b := instance_from_id(id) as Node3D
			if b:
				var sp := camera.unproject_position(b.global_position)
				fx.block_burst(sp, theme.colors[b.flavor])
				b.play_anim(&"clear")
			)
	# Silinen çizgilerin komşusu olan küpler sevinir.
	var cleared_set := {}
	for p in cleared:
		cleared_set[p] = true
	var cheered := {}
	for p in cleared:
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p + d
			if q.x < 0 or q.y < 0 or q.x >= BoardModel.SIZE or q.y >= BoardModel.SIZE:
				continue
			if cleared_set.has(q) or cheered.has(q):
				continue
			var nb: Variant = block_nodes[BoardModel.index(q)]
			if nb != null and is_instance_valid(nb):
				cheered[q] = true
				var nid: int = nb.get_instance_id()
				get_tree().create_timer(0.3 + randf() * 0.15).timeout.connect(func() -> void:
					var c := instance_from_id(nid) as Node3D
					if c:
						c.cheer())


## Puan yazısı, övgü (Süper/Harika/Muhteşem/Efsane/Tertemiz), "COMBO n!" ve 10'da bir tema geçişi.
func _announce(lines: int, board_clear: bool, points: int, at: Vector2) -> void:
	var y := camera.unproject_position(Vector3(0, BLOCK_Y, 0)).y
	ui.show_points(points, streak, at - Vector2(0, 40))
	var praise := ""
	if lines >= 5:
		praise = "Efsane!"
	elif lines == 4:
		praise = "Muhteşem!"
	elif lines == 3:
		praise = "Harika!"
	elif lines == 2:
		praise = "Süper!"
	var praise_color := Color.WHITE
	if board_clear:
		praise = "Tertemiz! +%d" % BoardModel.CLEAR_BOARD_BONUS
		praise_color = Color("#2EC4B6")
	var combo_delay := 0.0
	if praise != "":
		var snd := &"board_clear" if board_clear else &"praise"
		get_tree().create_timer(0.22).timeout.connect(func() -> void: sound.play(snd))
		ui.show_combo(praise, y, true, praise_color)
		fx.celebrate(Vector2(_vp().x * 0.5, y))
		_vibrate(45)
		combo_delay = 0.25
	if streak >= 2:
		ui.show_combo("COMBO %d!" % streak, y - (160.0 if praise != "" else 0.0), praise == "" and streak >= 5,
				GameUI.combo_color(streak), combo_delay)
	if streak > 0 and streak % THEME_EVERY == 0 and Themes.available().size() > 1:
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if not is_over:
				_apply_theme(theme_index + 1, true)
				sound.play(&"theme")
				ui.show_combo("Yeni tema: %s!" % theme.name, y - 160.0, true)
				fx.celebrate(Vector2(_vp().x * 0.5, y)))


func _go_menu() -> void:
	new_game()
	ui.show_menu(data.best, theme)


func _check_game_over() -> void:
	if is_over:
		return
	var any_piece := false
	for s in slots:
		if s:
			any_piece = true
			if model.can_fit_anywhere(s.shape):
				return
	if not any_piece:
		return
	is_over = true
	SaveData.save_all(data)
	await get_tree().create_timer(0.6).timeout
	if not is_over:
		return
	for b in _all_cubes():
		b.sad()
	sound.play(&"game_over")
	sound.duck(true)
	_vibrate(60)
	await get_tree().create_timer(0.9).timeout
	if is_over:
		var record := score > best_at_start and score > 0
		ui.show_game_over(score, data.best, record, theme)
		if record:
			fx.celebrate(Vector2(_vp().x * 0.5, _vp().y * 0.35))
			get_tree().create_timer(1.3).timeout.connect(func() -> void: sound.play(&"record"))


# ================================================================ Girdi

func _unhandled_input(e: InputEvent) -> void:
	if is_over or ui.is_blocking():
		return
	# Geliştirme kısayolu: T = sonraki tema (dışa aktarılan sürümde çalışmaz)
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_T:
		_apply_theme(theme_index + 1, true)
		sound.play(&"theme")
		ui.show_combo("Yeni tema: %s!" % theme.name, camera.unproject_position(Vector3.ZERO).y - 160.0, true)
		return
	if e is InputEventScreenTouch:
		_wake()
		if e.pressed and _dragging < 0:
			_try_pick(e.position, e.index)
		elif not e.pressed and e.index == _drag_touch:
			_drop(e.position)
	elif e is InputEventScreenDrag and e.index == _drag_touch:
		_drag_to(e.position)


func _try_pick(pos: Vector2, touch: int) -> void:
	if pos.y < _tray_top_y():
		return
	var pick := -1
	var best_d := _vp().x / 6.0
	for i in 3:
		if slots[i]:
			var d := absf(camera.unproject_position(slots[i].home).x - pos.x)
			if d < best_d:
				best_d = d
				pick = i
	if pick < 0:
		return
	_dragging = pick
	_drag_touch = touch
	var node: Node3D = slots[pick].node
	node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT)
	sound.play(&"pickup")
	for b in node.get_children():
		b.play_anim(&"pickup")
	_drag_to(pos)


func _drag_to(pos: Vector2) -> void:
	var s: Dictionary = slots[_dragging]
	var sz := PieceShapes.size_of(s.shape)
	var lift := DRAG_LIFT_PX + sz.y * CELL_LIFT_PX
	var w := _screen_to_plane(pos - Vector2(0, lift), BLOCK_Y + 0.3)
	s.node.position = w
	var o := Vector2i(roundi(w.x - (sz.x - 1) * 0.5 + 3.5), roundi(w.z - (sz.y - 1) * 0.5 + 3.5))
	if model.can_place(s.shape, o):
		_set_hover(o, s)
	else:
		_set_hover(NONE, null)


func _drop(pos: Vector2) -> void:
	var i := _dragging
	_dragging = -1
	_drag_touch = -1
	var o := _hover_origin
	_set_hover(NONE, null)
	var s: Dictionary = slots[i]
	if o != NONE and model.can_place(s.shape, o):
		_place(i, o)
		return
	# Geri dön
	var node: Node3D = s.node
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "position", s.home, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector3.ONE * TRAY_SCALE, 0.22)
	if pos.y < _tray_top_y():
		sound.play(&"invalid")
		for b in node.get_children():
			b.play_anim(&"invalid")
		_vibrate(15)
	else:
		for b in node.get_children():
			b.relax()


## Sürüklenen parçanın gölgesi ve silinecek çizgilerin önizlemesi.
func _set_hover(o: Vector2i, s: Variant) -> void:
	if s != null and o == _hover_origin:
		return
	for i: int in _hover_cells:
		cell_mats[i].albedo_color = theme.cell
	for b in _hover_blocks:
		if is_instance_valid(b):
			b.set_preview(-1)
	_hover_cells.clear()
	_hover_blocks.clear()
	_hover_origin = NONE if s == null else o
	if s == null:
		return
	var col: Color = theme.colors[s.color]
	for c: Vector2i in s.shape:
		var i := BoardModel.index(o + c)
		cell_mats[i].albedo_color = col.lerp(theme.cell, 0.45)
		_hover_cells.append(i)
	var lines := model.lines_if_placed(s.shape, o)
	for p in model.cells_of_lines(lines):
		var b: Variant = block_nodes[BoardModel.index(p)]
		if b != null and is_instance_valid(b):
			b.set_preview(s.color)
			_hover_blocks.append(b)


# ================================================================ Tema

## Temayı uygular. animate = oyun içi geçiş: küpler dalga halinde yeni temayla yeniden doğar.
func _apply_theme(index: int, animate: bool) -> void:
	var list := Themes.available()
	theme_index = index % list.size()
	theme = list[theme_index]
	block_scene = load(theme.scene)
	_set_hover(NONE, null)
	for k in 2:  # 0 = çerçeve, 1 = taban
		var m := (tray_mesh.mesh.surface_get_material(k) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = theme.frame if k == 0 else theme.floor
		if k == 0 and theme.get("frame_painted", false):
			# Pastel temalar: ahşap damarı yok, düz boyalı şeker çerçeve (hafif parlak).
			m.albedo_texture = null
			m.roughness = 0.45
		tray_mesh.set_surface_override_material(k, m)
	for m in cell_mats:
		m.albedo_color = theme.cell
	_set_background(animate)
	if not animate:
		return
	for idx in block_nodes.size():
		var old: Variant = block_nodes[idx]
		if old == null or not is_instance_valid(old):
			continue
		var nb := _make_block(old.flavor, &"spawn")
		nb.visible = false
		board_node.add_child(nb)
		nb.position = old.position
		block_nodes[idx] = nb
		var d: float = 0.03 * Vector2(old.position.x, old.position.z).length()
		var old_id: int = old.get_instance_id()
		var new_id := nb.get_instance_id()
		get_tree().create_timer(d).timeout.connect(func() -> void:
			var o := instance_from_id(old_id) as Node
			if o:
				o.queue_free()
			var n := instance_from_id(new_id) as Node3D
			if n:
				n.visible = true)
	for i in 3:
		var s: Variant = slots[i]
		if s == null or i == _dragging:
			continue
		var node := _make_piece(s.shape, s.color, &"spawn")
		world.add_child(node)
		node.position = s.node.position
		node.scale = s.node.scale
		s.node.queue_free()
		s.node = node


# ================================================================ Yardımcılar

func _all_cubes() -> Array:
	var out: Array = []
	for b in block_nodes:
		if b != null and is_instance_valid(b):
			out.append(b)
	for s in slots:
		if s:
			out.append_array(s.node.get_children())
	return out


func _wake() -> void:
	_idle_time = 0.0
	if _sleeping:
		_sleeping = false
		for b in _all_cubes():
			b.set_sleepy(false)


func _make_block(color: int, anim: StringName) -> Node3D:
	var b := block_scene.instantiate()
	b.set_script(CUBE_SCRIPT)
	b.theme = theme
	b.flavor = color
	b.start_anim = anim
	return b


func _make_piece(shape: Array, color: int, anim: StringName) -> Node3D:
	var node := Node3D.new()
	var sz := PieceShapes.size_of(shape)
	for c: Vector2i in shape:
		var b := _make_block(color, anim)
		node.add_child(b)
		b.position = Vector3(c.x - (sz.x - 1) * 0.5, 0, c.y - (sz.y - 1) * 0.5)
	return node


func _cell_pos(p: Vector2i, h: float) -> Vector3:
	return Vector3(p.x - 3.5, h, p.y - 3.5)


func _screen_to_plane(p: Vector2, h: float) -> Vector3:
	var o := camera.project_ray_origin(p)
	var d := camera.project_ray_normal(p)
	return o + d * ((h - o.y) / d.y)


func _tray_top_y() -> float:
	return camera.unproject_position(Vector3(0, 0, 4.4)).y + 10.0


func _slot_home(i: int) -> Vector3:
	var vp := _vp()
	var y := (_tray_top_y() + vp.y) * 0.5 - 40.0
	return _screen_to_plane(Vector2(vp.x * (1 + 2 * i) / 6.0, y), BLOCK_Y)


func _vibrate(ms: int) -> void:
	if data.get("vibration", true):
		Input.vibrate_handheld(ms)


func _vp() -> Vector2:
	return get_viewport().get_visible_rect().size
