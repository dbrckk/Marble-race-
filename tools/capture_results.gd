extends SceneTree
## Renders a populated solo results screen (scripted finish order) for the
## store screenshot set. Run with a real renderer, see capture_showcase.gd.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var stage = load("res://scenes/main.tscn").instantiate()
	root.add_child(stage)
	for i in range(8):
		await process_frame
	stage.set_track(0)
	stage.start_race("Grip Tape")
	stage.countdown = 0.01
	for i in range(24):
		await process_frame
	stage.race_state = "RACING"
	stage.race_time = 54.0
	var times := [57.12, 57.48, 57.91, 58.42, 58.87, 59.35, 59.92, 60.41]
	var placed := 0
	for m in stage.racers:
		if m == stage.player or placed >= times.size():
			continue
		m.finished = true
		m.finish_time = times[placed]
		placed += 1
	stage.player.finished = true
	stage.player.finish_time = 58.42
	stage._end_race()
	for i in range(16):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("user://captures")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir + "/results.png")
	print("CAPTURE results ", img.get_size())
	quit(0)
