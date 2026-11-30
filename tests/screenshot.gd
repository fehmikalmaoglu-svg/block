extends SceneTree
## Görsel kontrol: oyunu pencerede açar, birkaç durumun ekran görüntüsünü alır.
##   godot --path . -s tests/screenshot.gd -- <çıktı_klasörü>
## Kayıt kapalıdır; gerçek rekor etkilenmez.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveData.enabled = false
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.start_with_menu = false
	root.add_child(main)
	main.rng.seed = 7
	main.new_game()
	await create_timer(0.8).timeout

	# Tahtayı biraz doldur: sol alt köşe ve neredeyse dolu bir satır
	var demo := [
		[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], Vector2i(0, 7), 5],
		[[Vector2i(0, 0), Vector2i(0, 1)], Vector2i(0, 5), 4],
		[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], Vector2i(3, 6), 2],
		[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], Vector2i(0, 4), 0],
		[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], Vector2i(5, 4), 6],
		[[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], Vector2i(7, 0), 1],
		[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], Vector2i(5, 6), 3],
	]
	for d in demo:
		main.model.place(d[0], d[1], d[2])
		for c: Vector2i in d[0]:
			var p: Vector2i = d[1] + c
			var b: Node3D = main._make_block(d[2], &"place")
			main.board_node.add_child(b)
			b.position = main._cell_pos(p, main.BLOCK_Y)
			main.block_nodes[BoardModel.index(p)] = b
	main.score = 2789
	main.ui.set_score(2789, false)
	main.ui.set_best(2983)
	main.ui.set_combo(4, 2)
	await create_timer(0.8).timeout
	await _shot(out + "/shot_1_tahta.png")

	# Sürükleme: ilk parçayı tut, tahtanın ortasına taşı (gölge + önizleme)
	# Bir çizgiyi tamamlayan parça + konum ara (yoksa sığdığı ilk yer)
	var pick := 0
	var origin := Vector2i(-1, -1)
	for i in 3:
		for y in 8:
			for x in 8:
				var o := Vector2i(x, y)
				if main.model.can_place(main.slots[i].shape, o):
					if origin.x < 0 or BoardModel.line_count(main.model.lines_if_placed(main.slots[i].shape, o)) > 0:
						if origin.x < 0 or BoardModel.line_count(main.model.lines_if_placed(main.slots[pick].shape, origin)) == 0:
							pick = i
							origin = o
	var s: Dictionary = main.slots[pick]
	var start: Vector2 = main.camera.unproject_position(s.home)
	main._try_pick(start, 0)
	var sz := PieceShapes.size_of(s.shape)
	var lift: float = main.DRAG_LIFT_PX + sz.y * main.CELL_LIFT_PX
	var center: Vector3 = main._cell_pos(origin, main.BLOCK_Y + 0.3) + Vector3((sz.x - 1) * 0.5, 0, (sz.y - 1) * 0.5)
	var target: Vector2 = main.camera.unproject_position(center) + Vector2(0, lift)
	for k in range(1, 9):
		main._drag_to(start.lerp(target, k / 8.0))
		await process_frame
	print("sürükleme: parça ", pick, " -> ", origin, " gölge: ", main._hover_origin)
	await create_timer(0.4).timeout
	await _shot(out + "/shot_2_surukle.png")
	main._drop(start)
	await create_timer(0.5).timeout

	# Kombo yazısı + efekt
	var cy: float = main.camera.unproject_position(Vector3(0, 0.5, 0)).y
	main.ui.show_combo("Harika!", cy, true)
	main.ui.show_combo("COMBO 4!", cy - 160.0, false, GameUI.combo_color(4), 0.0)
	main.ui.show_points(120, 4, main.camera.unproject_position(Vector3(-1.5, 0.5, 2.0)))
	main.fx.celebrate(Vector2(540, 900))
	for i in 4:
		main.fx.block_burst(main.camera.unproject_position(Vector3(-3.5 + i, 0.5, 1.5)), Color("#E8334A"))
	await create_timer(0.25).timeout
	await _shot(out + "/shot_3_kombo.png")
	await create_timer(1.2).timeout

	# Tema geçişleri: modeli olan her tema için bir görüntü (shot_7_tema2, tema3...)
	var n_themes := Themes.available().size()
	for ti in range(1, n_themes):
		main._apply_theme(ti, true)
		await create_timer(1.0).timeout
		await _shot(out + "/shot_7_tema%d.png" % (ti + 1))
	if n_themes > 1:
		main._apply_theme(0, false)
		await create_timer(0.3).timeout

	main.ui.show_pause()
	await create_timer(0.8).timeout
	await _shot(out + "/shot_4_ayarlar.png")
	main.ui.close_overlay()

	main.ui.show_game_over(538, 731, false, main.theme)
	await create_timer(2.0).timeout
	await _shot(out + "/shot_5_oyun_sonu.png")
	main.ui.close_overlay()
	main.ui.show_game_over(2789, 2789, true, main.theme)
	await create_timer(2.2).timeout
	await _shot(out + "/shot_6_rekor.png")
	main._go_menu()
	await create_timer(1.5).timeout
	await _shot(out + "/shot_8_menu.png")
	main.queue_free()  # ses sunucusu çalan müziği bıraksın
	await create_timer(0.3).timeout
	quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("kaydedildi: ", path)
