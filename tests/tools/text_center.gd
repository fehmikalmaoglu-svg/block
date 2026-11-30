extends SceneTree
## Yazı ortalama ölçümü: Rubik yazılarını düz zemine çizip mürekkebin kutu merkezinden sapmasını yazar.
##   godot --path . --resolution 1080x1920 -s tests/tools/text_center.gd -- <çıktı.png>

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var ui := GameUI.new()
	root.add_child(ui)
	await process_frame
	ui.hud.visible = false
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.root.add_child(bg)
	var tests := [["2789", 150], ["COMBO ×4", 42], ["Devam Et", 58], ["Oyna", 76], ["EN İYİ", 34], ["Harika!", 104], ["Oyun Bitti", 76], ["Süper!", 104], ["538", 150]]
	var rects := []
	for i in tests.size():
		var l: Label = ui._label(tests[i][0], ui.f800, tests[i][1], Color.WHITE, 0)
		l.position = Vector2(40, 20 + i * 205)
		l.size = Vector2(1000, 190)
		ui.root.add_child(l)
		rects.append(Rect2(l.position, l.size))
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OS.get_cmdline_user_args()[0])
	var out := []
	for i in tests.size():
		var r: Rect2 = rects[i]
		out.append([tests[i][0], r.position.x / 1080.0, r.position.y / 1920.0, r.end.x / 1080.0, r.end.y / 1920.0])
	print("RECTS ", JSON.stringify(out))
	var f := ui.f800
	print("ascent ", f.get_ascent(100), " descent ", f.get_descent(100), " height ", f.get_height(100))
	quit()
