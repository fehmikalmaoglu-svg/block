extends SceneTree
## Bir temanın küpünü oyun kamerası açısıyla (83°) 7 renkte ve 7 ifadede çizer.
##   godot --path . --resolution 1400x560 -s tests/tools/cube_render.gd -- <tema_id> <çıktı.png>
## Üst sıra: 7 renk (idle). Alt sıra: idle, held, idle_sleepy, pickup, invalid, happy, sad.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var theme: Dictionary = Themes.LIST.filter(func(t: Dictionary) -> bool: return t.id == args[0])[0]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = theme.floor
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1E6")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.15
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 8.4
	cam.rotation_degrees = Vector3(-83, 0, 0)
	cam.position = cam.transform.basis.z * 30.0
	root.add_child(cam)
	var ps: PackedScene = load(theme.scene)
	var poses := [["idle", 0.5], ["held", 0.5], ["idle_sleepy", 1.5], ["pickup", 0.12], ["invalid", 0.17], ["happy", 0.3], ["sad", 0.79]]
	for row in 2:
		for i in 7:
			var c := ps.instantiate()
			c.set_script(preload("res://scripts/cube.gd"))
			c.theme = theme
			c.flavor = i if row == 0 else 0
			root.add_child(c)
			c.set_process(false)  # rastgele göz kırpma pozu bozmasın
			c.position = Vector3(i * 1.15 - 3.45, 0, row * 1.5 - 0.75)
			var ap: AnimationPlayer = c.get_node("AnimationPlayer")
			var p: Array = poses[i] if row == 1 else ["idle", 0.3]
			ap.play(p[0])
			ap.seek(p[1], true)
			ap.pause()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("ok ", args[1])
	quit()
