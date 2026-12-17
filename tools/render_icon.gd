extends SceneTree
## Renders a close-up hero frame of the real marble glass shader and track
## for a Play Store icon candidate. Run with a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1024x1024 \
##         --fixed-fps 60 --script res://tools/render_icon.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var stage = load("res://scenes/main.tscn").instantiate()
	root.add_child(stage)
	for i in range(8):
		await process_frame
	stage.ui.visible = false
	stage.set_track(0)
	stage.start_race("Aerodynamic")
	stage.countdown = 0.01
	for i in range(70):
		await process_frame
	# Freeze the simulation so the hero framing is stable.
	stage.set_process(false)
	stage.set_physics_process(false)
	stage.ui.visible = false
	for m in stage.racers:
		if is_instance_valid(m):
			pass
	var player: Node3D = stage.player
	var p: Vector3 = player.global_position
	var cam := Camera3D.new()
	cam.name = "IconCamera"
	cam.fov = 34.0
	cam.near = 0.08
	stage.add_child(cam)
	cam.global_position = p + Vector3(0.42, 0.34, 0.86)
	cam.look_at(p + Vector3(0.0, 0.02, -0.35), Vector3.UP)
	cam.current = true
	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("user://icon_hero_render.png")
	img.save_png(out)
	print("ICON_RENDER ", out, " ", img.get_size())
	quit(0)
