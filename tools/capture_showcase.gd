extends SceneTree
## Renders real gameplay frames to user://captures for art direction review
## and Play Store screenshots. Run with a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##         --script res://tools/capture_showcase.gd

const OUT_DIR := "user://captures"

func _initialize() -> void:
	call_deferred("_capture")

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s.png" % [dir, name])
	print("CAPTURE %s %s" % [name, img.get_size()])

func _capture() -> void:
	var stage = load("res://scenes/main.tscn").instantiate()
	root.add_child(stage)
	for i in range(10):
		await process_frame
	# Rich mid-game save state for representative menu screenshots.
	stage.career.unlocked = 3
	stage.career.starts = 34
	stage.career.victories = 9
	stage.career.finishes = 22
	stage.career.track_best.assign([1, 2, 0])
	stage.career.track_time.assign([58.4, 61.2, 0.0])
	stage.career.stars.assign([3, 2, 0])
	stage.ui._refresh_career_menu()
	for i in range(6):
		await process_frame
	await _save("menu_woodworks")
	if stage.has_method("set_track") and stage.set_track(1):
		stage.ui._refresh_career_menu()
		for i in range(6):
			await process_frame
		await _save("menu_glacier")
		stage.set_track(2)
		stage.ui._refresh_career_menu()
		for i in range(6):
			await process_frame
		await _save("menu_forge")
		stage.set_track(0)
	# Perk / briefing screen.
	stage.ui.show_perks()
	for i in range(6):
		await process_frame
	await _save("perks")
	if OS.get_environment("CAPTURE_RACES") == "":
		stage.queue_free()
		await process_frame
		print("CAPTURE_DONE")
		quit(0)
		return
	# Race frames per world.
	var fast: bool = OS.get_environment("CAPTURE_RACES") == "fast"
	for t in range(3):
		stage.set_track(t)
		stage.start_race("Aerodynamic")
		stage.countdown = 0.01
		# Let the countdown clear and the pack spread out.
		for i in range(100 if fast else 150):
			await process_frame
		await _save("race_%d_a" % t)
		# Clean frame with the HUD and in-world labels hidden for the Play
		# feature graphic. Freeze processing while capturing so cue scripts
		# cannot re-show a label between the hide and the screenshot.
		stage.ui.visible = false
		var hidden_labels: Array[Node] = []
		for node in stage.find_children("*", "Label3D", true, false):
			if node.is_visible_in_tree():
				node.visible = false
				hidden_labels.append(node)
		var previous_mode: int = stage.process_mode
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		await process_frame
		await _save("race_%d_clean" % t)
		stage.process_mode = previous_mode
		for node in hidden_labels:
			if is_instance_valid(node):
				node.visible = true
		stage.ui.visible = true
		for i in range(2):
			await process_frame
		for i in range(120 if fast else 240):
			await process_frame
		await _save("race_%d_b" % t)
		stage.return_to_menu()
		for i in range(4):
			await process_frame
	# Results screen with a scripted first-place finish for layout review.
	stage.set_track(0)
	stage.start_race("Grip Tape")
	stage.countdown = 0.01
	for i in range(40):
		await process_frame
	stage.race_state = "RACING"
	stage.player.finished = true
	stage.player.finish_time = stage.race_time + 58.42
	stage._end_race()
	for i in range(20):
		await process_frame
	await _save("results")
	stage.queue_free()
	await process_frame
	print("CAPTURE_DONE")
	quit(0)
