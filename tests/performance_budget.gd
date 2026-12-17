extends SceneTree
## Real-device frame telemetry plus broad-phase work budgets without
## changing any authoritative physics, finishes or rewards.
const Budget = preload("res://scripts/performance_budget.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var model = Budget.new()
    assert(Budget.percentile_95(PackedFloat32Array()) == 0.0)
    assert(is_equal_approx(Budget.percentile_95(
        PackedFloat32Array([11.0,13.0,30.0,19.0])),30.0))
    assert(Budget.slow_frame_fraction(PackedFloat32Array()) == 0.0)
    assert(is_equal_approx(Budget.slow_frame_fraction(
        PackedFloat32Array([16.0,17.0,34.0,50.0])),0.5),
        "Two out of four slow frames must yield 50 percent")
    for i in range(240):
        model.tick(1.0/60.0)
    assert(model.frame_ms.size() == Budget.HISTORY_FRAMES,
        "Opt-in telemetry must cap memory at 120 frames")
    assert(model.sample_count == 240 and not model.report.is_empty(),
        "Runtime monitor sampling should accumulate measured frames")
    assert(model.report.has("physics_ms") and model.report.has("draw_calls"))
    assert(float(model.report["slow_pct"]) == 0.0,
        "Stable 60 FPS must not be reported as stuttering")
    assert(absf(float(model.report["p95_ms"])-1000.0/60.0) < 0.03,
        "Measured 60 Hz frame pacing must be about 16.7 ms")
    var before: int = model.sample_count
    model.tick(0.9)
    model.tick(-1.0)
    model.tick(NAN)
    assert(model.sample_count == before,
        "Background spikes and invalid time must never corrupt a report")
    model.reset()
    assert(model.frame_ms.is_empty() and model.report.is_empty() and model.cursor == 0,
        "Each race needs a clean isolated performance window")
    assert(model.race_summary().is_empty())
    assert(Budget.focus_at(4.99,5.0,-104.0) == Budget.Focus.LAUNCH)
    assert(Budget.focus_at(5.0,5.0,-104.0) == Budget.Focus.NONE)
    assert(Budget.focus_at(12.0,-96.0,-104.0) == Budget.Focus.BRIDGE_RETURN)
    assert(Budget.focus_at(12.0,-112.0,-104.0) == Budget.Focus.BRIDGE_RETURN)
    assert(Budget.focus_at(12.0,-112.01,-104.0) == Budget.Focus.NONE)
    model.record_frame(0,0,Budget.Focus.LAUNCH)
    model.record_frame(16667,1)
    model.record_frame(56667,1,Budget.Focus.BRIDGE_RETURN)
    model.suspend()
    model.record_frame(10000000,2,Budget.Focus.BRIDGE_RETURN)
    model.record_frame(10400000,2)
    var measurements: String = model.race_summary()
    assert(measurements.contains("START | 1 frames | P95 17 ms | >33.3 ms 0.0%"))
    assert(measurements.contains("MID-RACE | 1 frames | P95 40 ms | >33.3 ms 100.0%"))
    assert(measurements.contains("FINAL SECTOR | 1 frames | P95 250+ ms | >33.3 ms 100.0%"),
        "A real slow foreground frame counts, while the pause interval is skipped")
    assert(measurements.contains("FIRST 5s | 1 frames | P95 17 ms"))
    assert(measurements.contains("BRIDGE RETURN ±8 m | 1 frames | P95 250+ ms"),
        "Only the preceding frame's window receives the interval")
    assert(model.focus_windows[Budget.Focus.BRIDGE_RETURN].monitor_samples == 1,
        "Short windows get a monitor sample even between periodic reports")
    assert(Budget.near_first_obstacle(-10.0,-6.0))
    assert(not Budget.near_first_obstacle(-10.01,-6.0))
    assert(not Budget.near_first_obstacle(0.0,INF))
    model.reset()
    model.record_frame(0,-1,Budget.Focus.GRID,Budget.Focus.NONE,0)
    model.record_frame(32000,-1,Budget.Focus.GRID,Budget.Focus.NONE,1)
    model.record_frame(48000,0,Budget.Focus.LAUNCH,Budget.Focus.FIRST_OBSTACLE,1)
    model.record_frame(95000,0,Budget.Focus.LAUNCH,Budget.Focus.NONE,1)
    model.record_frame(110000,0)
    measurements = model.race_summary()
    assert(measurements.contains("GRID LAST 1.15s | 2 frames | P95 32 ms"))
    assert(measurements.contains("FIRST OBSTACLE ±4 m | 1 frames | P95 47 ms"))
    assert(measurements.contains("FIRST 5s | 2 frames | P95 47 ms") and
        measurements.contains("START | 2 frames | P95 47 ms"),
        "Grid stays separate and the obstacle window overlaps the launch")
    var rows := measurements.split("\n")
    assert(rows[0].ends_with("PROFILE BALANCED") and rows[3].ends_with("PROFILE BALANCED") and
        rows[5].ends_with("PROFILE MIXED (ECONOMY / BALANCED)"),
        "Each overlapping timing window must describe the profiles that actually rendered its intervals")
    assert(not measurements.contains("GAUNTLET BRIDGE JUMP"))
    assert(model.race_summary(true).contains("GAUNTLET BRIDGE JUMP | NO SAMPLES"))
    model.record_frame(125000,1,Budget.Focus.NONE,Budget.Focus.FORGE_BRIDGE_JUMP)
    model.record_frame(165000,1)
    assert(model.race_summary(true).contains("GAUNTLET BRIDGE JUMP | 1 frames | P95 40 ms"))
    assert(model.focus_windows[Budget.Focus.FORGE_BRIDGE_JUMP].monitor_samples == 1)

    # Fixed 30 FPS has normal timer rounding across the nominal budget.
    # This trace must show zero serious stalls, not fail a handset audit.
    model.reset()
    var now := 0
    for i in range(61):
        model.record_frame(now,0,Budget.Focus.LAUNCH,Budget.Focus.NONE,0,true)
        now += 33334 if i%3 == 2 else 33333
    assert(model.focus_windows[Budget.Focus.LAUNCH].frames == 60 and
        model.focus_windows[Budget.Focus.BRIDGE_RETURN].frames == 60,
        "An overlapping launch and merge sample must serve both windows once")
    var capped_report: String = model.race_summary()
    assert(capped_report.contains(">33.3 ms 33.3%") and
        capped_report.contains(">50 ms 0/60 (0.0%)"),
        "Nominal-cap jitter is not a long foreground stall")
    assert(capped_report.contains("NO SAMPLES") and not capped_report.contains("BRIEF WINDOW"))
    model.reset()
    model.record_frame(0,0,Budget.Focus.LAUNCH)
    model.record_frame(50000,0,Budget.Focus.LAUNCH)
    model.record_frame(100001,0,Budget.Focus.LAUNCH)
    model.record_frame(550001,0,Budget.Focus.LAUNCH)
    model.suspend()
    model.suspend()
    model.record_frame(10000000,1,Budget.Focus.BRIDGE_RETURN)
    model.record_frame(10016000,1)
    var stalls: String = model.race_summary()
    assert(stalls.contains(">50 ms 2/3 (66.7%) | MAX 450.0 ms") and
        stalls.contains("BRIEF WINDOW") and stalls.contains("SAMPLING GAPS 1"),
        "Keep foreground hitches, exact threshold, thin samples and excluded gaps separate")
    assert(stalls.contains("BRIDGE RETURN ±8 m | 1 frames | P95 16 ms"),
        "A pause does not contaminate the next sampled window")

    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    # Exercise the actual mobile quality controller with measured frame
    # durations, not the host machine's headless FPS estimate.
    var original_quality: int = game.graphics_setting
    game.set_graphics_quality(3)
    assert(game.android_frame_cap() == 60)
    for window in range(13):
        for frame in range(24):
            game._accumulate_auto_frame(1.0/24.0)
    assert(game.graphics_quality == 0,"Sustained low frame delivery selects Economy")
    assert(game.android_frame_cap() == 60,
        "An Auto fallback must not cap its own recovery evidence at 30 FPS")
    game.set_graphics_quality(0)
    assert(game.android_frame_cap() == 30,"Manual Economy remains the low-power setting")
    game.set_graphics_quality(3)
    game._auto_quality_sample(25.0,12.0,0.3)
    assert(game.graphics_quality == 0)
    for frame in range(60*29):
        game._accumulate_auto_frame(1.0/60.0)
    assert(game.graphics_quality == 1,"Sustained smooth delivery restores Balanced")
    # Fast average FPS can conceal a quarter of frames exceeding 33 ms.
    for block in range(190):
        for frame in range(3):
            game._accumulate_auto_frame(0.010)
        game._accumulate_auto_frame(0.040)
    assert(game.graphics_quality == 0,"Repeated stutter must trigger Economy even with high mean FPS")
    game.set_graphics_quality(3)
    var wall_us := 1000000
    game._observe_auto_frame(wall_us)
    game._observe_auto_frame(wall_us+9000000)
    assert(game.graphics_quality == 1 and game.auto_slow_seconds <= 1.0,
        "A single foreground hitch cannot stand in for sustained load")
    game.suspend_frame_sampling()
    wall_us += 40000000
    game._observe_auto_frame(wall_us)
    assert(game.auto_frame_count == 0 and game.auto_slow_seconds == 0.0,
        "The first frame after a real pause must discard background time")
    for block in range(25):
        wall_us += 500000
        game._observe_auto_frame(wall_us)
        for frame in range(12):
            wall_us += 16667
            game._observe_auto_frame(wall_us)
    assert(game.graphics_quality == 0,
        "Recurring slow foreground frames must never erase the downgrade evidence")
    game.set_graphics_quality(original_quality)
    var originally_visible: bool = game.show_fps
    if not game.show_fps:
        game.toggle_fps_overlay()
    assert(game.ui.performance_label != null and
        game.ui.performance_label.get_parent().visible,
        "Phone can reveal performance telemetry through existing FPS toggle")
    assert(game.ui.performance_label.mouse_filter == Control.MOUSE_FILTER_IGNORE and
        game.ui.performance_label.get_parent().mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "The P95 diagnostics must never steal Android touch input")
    game.start_race("Grip Tape")
    assert(game.racers.size() == game.MARBLE_COUNT, "Maintain all configured real rigid-body marbles")
    assert(game.performance_budget.frame_ms.is_empty(),
        "New races reset frame pacing samples")
    var entry: MeshInstance3D = game.board.find_child("OpeningObstacleArt",true,false)
    assert(is_equal_approx(game.first_obstacle_entry_z,entry.entry_z))
    game.countdown = 0.70
    game._process(1.0/60.0)
    game._process(1.0/60.0)
    game.race_state = "RACING"
    var grid_position: Vector3 = game.player.global_position
    game.player.global_position = Vector3(game.track_center_at(entry.entry_z),
        game.height_at(entry.entry_z)+0.65,entry.entry_z)
    game._process(1.0/60.0)
    game._process(1.0/60.0)
    assert(game.performance_budget.focus_windows[Budget.Focus.GRID].frames == 2 and
        game.performance_budget.focus_windows[Budget.Focus.FIRST_OBSTACLE].frames == 1)
    game.player.global_position = grid_position
    game.performance_budget.reset()
    for i in range(120):
        game.performance_budget.tick(1.0/60.0)
    game.ui.label_timer = 0.5
    game.ui.update_hud()
    assert(game.ui.performance_label.text.contains("SLOW >50") and
        game.ui.performance_label.text.contains("P95") and
        game.ui.performance_label.text.contains("PHYS") and
        game.ui.performance_label.text.contains("DRAW"),
        "Android overlay must expose actionable frame, physics and draw cost")
    var route: Node3D = game.shortcut_route
    var approach_z: float = route.JUMP_Z[2]+route.FORGE_JUMP_TIMING_APPROACH
    var landing_z: float = route.BRIDGE_POST_Z.back()-route.FORGE_JUMP_TIMING_LANDING
    assert(not route.in_forge_jump_timing_window(route.point_at(approach_z)+Vector3.UP),
        "A bridge in a different biome does not count as Gauntlet's jump")
    assert(route.inside_effect_window(-48.0) and
        route.inside_effect_window(-79.0))
    for launch_z in route.JUMP_Z:
        assert(route.inside_effect_window(float(launch_z)+1.5) and
            route.inside_effect_window(float(launch_z)-1.5),
            "Broad phase must cover every physically rewarded launch pad")
    assert(not route.inside_effect_window(8.0) and
        not route.inside_effect_window(-125.0),
        "Outside the fork no expensive reward geometry is needed")
    for marble in game.racers:
        marble.global_position = Vector3(0.0,game.height_at(8.0)+0.7,8.0)
    route.tick(0.016,game.racers,game.net)
    assert(route.effect_candidates_last_tick == 0,
        "30 marbles on an unrelated track section must skip all route samples")
    var rival: RigidBody3D = game.racers[0]
    assert(rival != game.player)
    # The harness stops the countdown and scene physics, so manually
    # unfreeze the one contender whose route eligibility is being measured.
    rival.freeze = false
    rival.global_position = Vector3(0,game.height_at(-50.0)+0.7,-50.0)
    var original_position: Vector3 = rival.position
    route.tick(0.016,game.racers,game.net)
    assert(route.effect_candidates_last_tick == 1,
        "Exactly the one marble on the fork must enter detailed route checks")
    assert(rival.position.is_equal_approx(original_position),
        "Broad-phase filtering must never teleport or reposition marbles")
    game.race_items.tick(0.016,game.racers,game.net)
    assert(game.race_items.eligible_collectors.size() == 1 and
        game.race_items.eligible_collectors[0] == game.player,
        "Only the genuine local player should receive pickup collision tests")
    game.player.finished = true
    game.race_items.tick(0.016,game.racers,game.net)
    assert(game.race_items.eligible_collectors.is_empty(),
        "Finished players cannot farm arcade items")
    game.player.finished = false
    game.set_graphics_quality(1)
    var previous_layout: int = game.built_variation
    var previous_perk: String = game.selected_perk
    # The report should show both profiles when rendering changed. Do
    # not count a profile if it was selected but never measured.
    game.performance_budget.record_frame(1000,0,Budget.Focus.NONE,Budget.Focus.NONE,0)
    game.performance_budget.record_frame(17667,0,Budget.Focus.NONE,Budget.Focus.NONE,1)
    game.suspend_frame_sampling()
    game.performance_budget.record_frame(10017667,0,Budget.Focus.NONE,Budget.Focus.NONE,1)
    game.performance_budget.record_frame(10034334,0,Budget.Focus.NONE,Budget.Focus.NONE,2)
    game._end_race()
    assert(game.ui.performance_actions.is_visible_in_tree() and
        game.ui.performance_text.contains("MODE BALANCED | RENDERED ECONOMY / BALANCED") and
        game.ui.performance_text.contains("START | 2 frames") and
        game.ui.performance_text.contains("FINAL SECTOR | NO SAMPLES") and
        game.ui.performance_text.contains("BRIDGE RETURN ±8 m | NO SAMPLES"),
        "Results identify the measured profile and distinguish an unreached phase")
    var report: String = game.ui.performance_text
    game.ui._show_fps_report(report)
    await process_frame
    assert(game.ui.performance_report_dialog.visible and
        game.ui.performance_report_input.text == report and
        not game.ui.performance_report_input.editable,
        "The fallback exposes the complete report without changing its contents")
    game.ui.compare_performance.pressed.emit()
    assert(not game.ui.performance_report_dialog.visible,
        "An old report must close when a new race begins")
    assert(game.race_state == "COUNTDOWN" and game.built_variation == previous_layout and
        game.selected_perk == previous_perk and game.graphics_setting == 0 and
        game.performance_budget.race_summary().is_empty(),
        "Compare switches profiles and starts a fresh capture on the same layout and perk")
    game.toggle_fps_overlay()
    game._end_race()
    assert(not game.ui.performance_actions.is_visible_in_tree(),
        "Performance actions must stay hidden when metrics are disabled")
    game.toggle_fps_overlay()
    await _check_forge_jump_report(game,approach_z,landing_z)
    if not originally_visible:
        game.toggle_fps_overlay()
    game.return_to_menu()
    game.queue_free()
    for i in range(3):
        await process_frame
    print("PERFORMANCE_BUDGET_PASS: bounded P95, phone metrics, zero-touch HUD, " +
        "30-marble spatial culling and authorized human-only collisions")
    quit(0)

func _check_forge_jump_report(game: Node3D, approach_z: float, landing_z: float) -> void:
    game.selected_track = 2
    for layout in range(3):
        game.race_variation = layout
        game.start_race("Grip Tape")
        assert(game.built_variation == layout)
        game.race_state = "RACING"
        game.race_time = 12.0
        var route: Node3D = game.shortcut_route
        var gate_z: float = route.BRIDGE_POST_Z.back()
        var main := Vector3(game.track_center_at(gate_z),game.height_at(gate_z)+0.65,gate_z)
        assert(not route.in_forge_jump_timing_window(main))
        assert(not route.in_forge_jump_timing_window(route.point_at(approach_z+0.01)+Vector3.UP))
        assert(not route.in_forge_jump_timing_window(route.point_at(landing_z-0.01)+Vector3.UP))
        assert(route.in_forge_jump_timing_window(route.point_at(approach_z)+Vector3.UP*0.55))
        assert(route.in_forge_jump_timing_window(route.point_at(landing_z)+Vector3.UP*0.55))
        game.player.global_position = main
        for frame in range(2):
            game._process(1.0/60.0)
            await process_frame
        assert(game.performance_budget.focus_windows[Budget.Focus.FORGE_BRIDGE_JUMP].frames == 0)
        game.player.global_position = route.point_at(gate_z)+Vector3.UP*1.85
        for frame in range(2):
            game._process(1.0/60.0)
            await process_frame
        game._end_race()
        assert(game.ui.performance_text.contains("GAUNTLET BRIDGE JUMP | 1 frames | P95"),
            "Gauntlet results capture the flight separately from the road below")
