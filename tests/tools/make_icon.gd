extends SceneTree
## Uygulama simgesi: mutlu bir jöle küpü, saydam zeminde, 3/4 açıdan.
##   godot --path . --resolution 512x512 -s tests/tools/make_icon.gd -- icon.png
## Ardından: python tests/tools/make_ico.py icon.png icon.ico

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var theme: Dictionary = Themes.LIST[0]
	root.transparent_bg = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1E6")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.95
	cam.rotation_degrees = Vector3(-38, 35, 0)
	cam.position = cam.transform.basis.z * 10.0 + Vector3(0, 0.02, 0)
	root.add_child(cam)
	var c: Node3D = (load(theme.scene) as PackedScene).instantiate()
	c.set_script(preload("res://scripts/cube.gd"))
	c.theme = theme
	c.flavor = 0
	root.add_child(c)
	c.set_process(false)
	c.rotation_degrees.y = 0
	var ap: AnimationPlayer = c.get_node("AnimationPlayer")
	ap.play("happy")
	ap.seek(0.3, true)
	ap.pause()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("ok ", out)
	quit()
