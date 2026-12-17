extends SceneTree
## Daily Dash regression: deterministic daily selection, local streak rules,
## isolated progression, save migration, real race integration and menu entry.
const D = preload("res://scripts/daily_dash.gd")
const Career = preload("res://scripts/career.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Same calendar day -> identical event on every call and every platform.
	var a: Dictionary = D.info_for_date(2026, 12, 17)
	var b: Dictionary = D.info_for_date(2026, 12, 17)
	assert(a == b, "Daily selection must be deterministic")
	assert(a["key"] == "2026-12-17" and a["weekday"] == "THU" and a["label"] == "DEC 17")
	assert(D.day_from_key(str(a["key"])) == int(a["day"]))
	var seen := {}
	var tracks := [0, 0, 0]
	for offset in range(365):
		var info: Dictionary = D.info_from_day(int(a["day"]) + offset)
		assert(info["perk"] in D.PERK_NAMES)
		seen["%d:%d" % [info["track"], info["layout"]]] = true
		tracks[int(info["track"])] += 1
	assert(seen.size() == 9, "A year must cover every circuit/layout combination")
	assert(tracks[0] > 90 and tracks[1] > 90 and tracks[2] > 90, str(tracks))
	assert(D.day_from_key("nope") == -1 and D.day_from_key("2026-00-10") == -1)

	# Career streak rules on an isolated save.
	var path := "user://test_daily_career.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var c = Career.new()
	c.save_path = path
	c.load_save()
	var day: int = int(a["day"])
	var r: Dictionary = c.record_daily(day, "2026-12-17", 4, 61.5, true)
	assert(r["finished"] and r["first"] and r["streak"] == 1 and r["place"] == 4)
	assert(c.daily_time == 61.5 and c.daily_total == 1)
	# Same day: slower run is ignored, faster run improves the best only.
	r = c.record_daily(day, "2026-12-17", 2, 63.0, true)
	assert(r["finished"] and not r["improved"] and r["place"] == 4 and c.daily_time == 61.5)
	r = c.record_daily(day, "2026-12-17", 2, 60.25, true)
	assert(r["improved"] and c.daily_time == 60.25 and c.daily_place == 2 and r["streak"] == 1)
	assert(c.daily_total == 1, "Same-day retries must not inflate the lifetime total")
	# A failed run never counts and never breaks an earned streak.
	r = c.record_daily(day, "2026-12-17", 0, 20.0, false)
	assert(not r["finished"] and c.daily_streak == 1 and c.daily_time == 60.25)
	# Yesterday -> streak 2; skipped day -> reset to 1; backwards clock is safe.
	r = c.record_daily(day + 1, "next", 3, 59.9, true)
	assert(r["streak"] == 2 and c.daily_streak == 2 and c.daily_total == 2)
	r = c.record_daily(day + 3, "later", 5, 62.0, true)
	assert(r["streak"] == 1 and c.daily_streak == 1 and c.daily_total == 3)
	r = c.record_daily(day + 2, "past", 5, 62.0, true)
	assert(c.daily_last_day == day + 3 and c.daily_total == 3, "Clock rollback must not grant days")
	assert(c.daily_streak_for(day + 4) == 1 and c.daily_streak_for(day + 5) == 0,
		"A streak expires after a missed day")
	# Progression is untouched by daily records.
	assert(c.starts == 0 and c.finishes == 0 and c.track_best == [0, 0, 0])
	assert(c.mastery_count() == 0 and c.league_points == 0 and c.unlocked == 1)
	# Persistence round trip, plus legacy saves without a [daily] section.
	var restored = Career.new()
	restored.save_path = path
	restored.load_save()
	assert(restored.daily_streak == 1 and restored.daily_last_day == day + 3 and restored.daily_total == 3)
	assert(restored.daily_day == day + 2 and restored.daily_time == 62.0)
	var legacy := ConfigFile.new()
	legacy.set_value("career", "starts", 7)
	legacy.set_value("career", "best_0", 5)
	legacy.save(path)
	var old = Career.new()
	old.save_path = path
	old.load_save()
	assert(old.starts == 7 and old.daily_streak == 0 and old.daily_last_day == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	# Real scene integration.
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.career.save_path = "user://test_daily_scene.cfg"
	game.career.starts = 0
	game.career.finishes = 0
	game.career.victories = 0
	game.career.unlocked = 1
	game.career.track_best.assign([0, 0, 0])
	game.career.track_time.assign([0.0, 0.0, 0.0])
	game.career.layout_times.fill(0.0)
	game.career.layout_places.assign([0,0,0,0,0,0,0,0,0])
	game.career.mastery_flags.assign([0, 0, 0])
	game.career.league_points = 0
	game.career.daily_day = 0
	game.career.daily_key = ""
	game.career.daily_time = 0.0
	game.career.daily_place = 0
	game.career.daily_streak = 0
	game.career.daily_last_day = 0
	game.career.daily_total = 0
	game.ui.show_menu()
	game.ui._refresh_career_menu()
	await process_frame
	assert(game.ui.daily_button.text.contains("DAILY DASH"), "Menu must advertise the daily")
	assert(game.ui.daily_button.text.contains(game.TRACK_NAMES[int(D.today()["track"])].to_upper()),
		"The daily card must name today's circuit")
	# Starting a daily works even when that circuit is still locked in solo.
	assert(not game.career.is_unlocked(int(D.today()["track"])) or int(D.today()["track"]) == 0)
	game.ui.daily_button.pressed.emit()
	await process_frame
	assert(game.daily_mode, "Menu card must start Daily Dash mode")
	assert(game.race_state == "COUNTDOWN")
	var info: Dictionary = game.daily_info
	assert(game.selected_track == int(info["track"]))
	assert(game.built_variation == int(info["layout"]) and game.race_variation == int(info["layout"]))
	assert(game.selected_perk == str(info["perk"]))
	assert(game.career.starts == 0, "Entering a daily must not write career starts")
	# Finish the race as the player: only the daily record and streak change.
	game.countdown = 0.01
	game.race_state = "RACING"
	game.player.finished = true
	game.player.finish_time = game.race_time + 55.5
	game._end_race()
	assert(game.race_state == "RESULTS")
	assert(bool(game.last_result.get("daily", false)), "Daily result must be flagged as daily")
	assert(int(game.last_result.get("daily_streak", 0)) == 1)
	assert(game.career.daily_streak == 1 and absf(game.career.daily_time - 55.5) < 0.001)
	assert(game.career.finishes == 0 and game.career.starts == 0 and game.career.unlocked == 1,
		"Daily races must never touch career progression or unlocks")
	assert(game.career.track_best[game.selected_track] == 0)
	assert(game.ui.results_layer.visible)
	assert(game.ui.result_header.text.contains("DAILY DASH"), "Results must identify the daily")
	assert(game.ui.results_layer.find_child("Summary", true, false).text.contains("STREAK"),
		"Results must show the daily streak")
	assert(not game.ui.next_layout_button.visible, "The daily layout is fixed for the day")
	assert(game.ui.replay_button_ref.text == "RETRY DAILY")
	# Share summary is copyable and carries the daily identity.
	game.ui._copy_result()
	assert(game.ui.share_button.text.contains("COPIED"))
	# Returning to the menu restores the player's own circuit selection.
	game.return_to_menu()
	await process_frame
	assert(not game.daily_mode and game.selected_track == 0)
	assert(game.ui.menu_layer.visible)
	assert(game.ui.daily_button.text.contains("CLEARED"), "Menu should show today's cleared time")
	# Retrying the daily keeps the same forced layout and perk.
	game.ui._start_daily()
	await process_frame
	assert(game.daily_mode and game.built_variation == int(info["layout"]) and game.selected_perk == str(info["perk"]))
	game.return_to_menu()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_daily_scene.cfg"))
	print("DAILY_DASH_PASS: deterministic event, streak rules, isolated progression, save, menu, race and share")
	game.queue_free()
	for i in range(4):
		await process_frame
	quit(0)
