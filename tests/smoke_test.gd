extends SceneTree
## Ana sahneyi gerçekten çalıştırır:
##   1) gerçek dokunma olaylarıyla bir parçayı tezgahtan tahtaya sürükler,
##   2) otomatik oyuncuyla oyunu bitene kadar oynar (silme, kombo, oyun sonu).
## Çalıştırma: godot --headless --path . -s tests/smoke_test.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)
	else:
		print("ok: ", msg)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveData.enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.start_with_menu = false
	root.add_child(main)
	await _frames(5)

	check(main.slots.all(func(s: Variant) -> bool: return s != null), "başlangıçta 3 parça dağıtıldı")
	check(main.cell_nodes.size() == 64, "64 hücre kuruldu")

	# --- 1) Gerçek dokunma ile sürükle-bırak
	var s: Dictionary = main.slots[0]
	var target := Vector2i(-1, -1)
	for y in 8:
		for x in 8:
			if target.x < 0 and main.model.can_place(s.shape, Vector2i(x, y)):
				target = Vector2i(x, y)
	var start: Vector2 = main.camera.unproject_position(s.home)
	var sz: Vector2i = PieceShapes.size_of(s.shape)
	var piece_center: Vector3 = main._cell_pos(target, main.BLOCK_Y + 0.3) + Vector3((sz.x - 1) * 0.5, 0, (sz.y - 1) * 0.5)
	var finger: Vector2 = main.camera.unproject_position(piece_center) + Vector2(0, main.DRAG_LIFT_PX + sz.y * main.CELL_LIFT_PX)
	_touch(start, true)
	await _frames(2)
	check(main._dragging == 0, "dokununca parça tutuldu")
	for k in range(1, 11):
		_drag(start.lerp(finger, k / 10.0))
		await _frames(1)
	check(main._hover_origin == target, "gölge doğru hücrede (beklenen %s, bulunan %s)" % [target, main._hover_origin])
	_touch(finger, false)
	await _frames(3)
	check(main.slots[0] == null, "parça tezgahtan kalktı")
	var all_in := true
	for c: Vector2i in s.shape:
		if main.model.get_at(target + c) < 0:
			all_in = false
	check(all_in, "parçanın bütün hücreleri tahtaya yerleşti")
	check(main.score == s.shape.size(), "skor hücre sayısı kadar arttı (%d)" % main.score)

	# --- Geçersiz bırakma geri döner
	var s1: Variant = main.slots[1]
	if s1 != null:
		var st: Vector2 = main.camera.unproject_position(s1.home)
		_touch(st, true)
		await _frames(1)
		_drag(Vector2(st.x, 60))  # ekranın en üstü: tahtanın dışında
		await _frames(1)
		_touch(Vector2(st.x, 60), false)
		await _frames(20)
		check(main.slots[1] != null, "tahta dışına bırakılan parça tezgaha döndü")

	# --- Uyuklama: hamle yoksa küpler uyur, dokununca uyanır
	main._idle_time = main.SLEEP_AFTER + 1.0
	await _frames(3)
	var cubes: Array = main._all_cubes()
	check(cubes.size() > 0 and cubes.all(func(c: Node) -> bool: return c._mood == &"sleepy"), "hamle yokken küpler uyukluyor")
	_touch(Vector2(540, 60), true)
	_touch(Vector2(540, 60), false)
	await _frames(2)
	check(main._all_cubes().all(func(c: Node) -> bool: return c._mood == &"idle"), "dokununca küpler uyandı")

	# --- Tema geçişi: küpler yeni sahneyle yeniden kurulur, tahta mantığı değişmez
	var before_cells: PackedInt32Array = main.model.cells.duplicate()
	main._apply_theme(main.theme_index + 1, true)
	await create_timer(0.6).timeout
	var mismatch := 0
	for i in 64:
		if (main.block_nodes[i] != null) != (main.model.cells[i] != BoardModel.EMPTY):
			mismatch += 1
	check(mismatch == 0 and main.model.cells == before_cells, "tema geçişinden sonra tahta aynı")
	var tray_ok := true
	for sl in main.slots:
		if sl != null and not is_instance_valid(sl.node):
			tray_ok = false
	check(tray_ok, "tema geçişinden sonra tezgah parçaları geçerli")

	# --- 2) Otomatik oyuncu: oyun bitene kadar oyna
	var moves := 0
	var max_lines_seen := 0
	var clears := 0
	while not main.is_over and moves < 400:
		var placed := false
		for i in 3:
			var p: Variant = main.slots[i]
			if p == null:
				continue
			var best_o := Vector2i(-1, -1)
			var best_lines := -1
			for y in 8:
				for x in 8:
					var o := Vector2i(x, y)
					if main.model.can_place(p.shape, o):
						var n := BoardModel.line_count(main.model.lines_if_placed(p.shape, o))
						if n > best_lines:
							best_lines = n
							best_o = o
			if best_o.x >= 0:
				if best_lines > 0:
					clears += 1
					max_lines_seen = maxi(max_lines_seen, best_lines)
				main._place(i, best_o)
				moves += 1
				placed = true
				await _frames(2)
				break
		if not placed:
			break
	await create_timer(2.0).timeout
	print("hamle: %d, silme: %d, en çok tek seferde çizgi: %d, skor: %d" % [moves, clears, max_lines_seen, main.score])
	check(clears > 0, "oyun sırasında çizgi silindi")
	check(main.is_over, "oyun sonu algılandı")
	check(main.ui.is_blocking(), "oyun sonu paneli açıldı")
	var pl: Dictionary = main.sound.played
	print("çalınan sesler: ", pl)
	for k in [&"spawn", &"pickup", &"place", &"clear", &"game_over"]:
		check(pl.get(k, 0) > 0, "ses çalındı: %s" % k)
	var sad_ok: bool = main._all_cubes().all(func(c: Node) -> bool: return c._mood == &"sad" or c._clearing)
	check(sad_ok, "oyun sonunda küpler üzgün")
	var leftover := 0
	for b in main.block_nodes:
		if b != null and not is_instance_valid(b):
			leftover += 1
	check(leftover == 0, "silinmiş bloğa referans kalmadı")
	var filled := 0
	for i in 64:
		var has_block: bool = main.block_nodes[i] != null
		var has_model: bool = main.model.cells[i] != BoardModel.EMPTY
		if has_block != has_model:
			filled += 1
	check(filled == 0, "görsel bloklar ile mantık tahtası birebir aynı")

	# --- Oyun sonu kartında skor sayılırken ses
	await create_timer(2.0).timeout
	check(main.sound.played.get(&"tick", 0) > 0, "skor sayarken tık sesi çaldı (%d kez)" % main.sound.played.get(&"tick", 0))
	check(main.sound.played.get(&"score_done", 0) == 1, "skor durunca bitiş sesi çaldı")

	# --- Yeniden başlat
	main.new_game()
	await _frames(5)
	check(main.model.is_empty_board() and main.score == 0 and not main.is_over, "yeniden başlatma temiz")
	check(not main.ui.is_blocking(), "yeniden başlatınca panel kapandı")

	# --- Duraklat → Ana Menü → Oyna
	main.ui.show_pause()
	await _frames(3)
	check(main.ui.is_blocking(), "duraklat menüsü açıldı")
	_find_button(main.ui.root, "Ana Menü").pressed.emit()
	await _frames(3)
	check(main.ui.is_blocking() and main.model.is_empty_board(), "ana menü açıldı, tahta temiz")
	_find_button(main.ui.root, "Oyna").pressed.emit()
	await _frames(3)
	check(not main.ui.is_blocking(), "Oyna ile oyuna dönüldü")
	main.streak = 3
	main.ui.set_combo(3, 2)
	check(main.ui.combo_label.text == "COMBO ×3", "kombo rozeti güncellendi")

	# Oyunu kapat; ses sunucusu çalan efektleri bıraksın diye birkaç kare bekle.
	main.queue_free()
	await create_timer(0.3).timeout
	print("SONUÇ: %d hata" % failures)
	quit(1 if failures > 0 else 0)


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = pressed
	e.index = 0
	root.push_input(e, true)  # oyun (viewport) koordinatı


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = pos
	e.index = 0
	root.push_input(e, true)  # oyun (viewport) koordinatı


func _find_button(n: Node, text: String) -> Button:
	if n is Button and n.text == text and not n.is_queued_for_deletion():
		return n
	for c in n.get_children():
		var r := _find_button(c, text)
		if r:
			return r
	return null


func _frames(n: int) -> void:
	for i in n:
		await process_frame
