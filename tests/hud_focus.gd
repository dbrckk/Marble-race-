extends SceneTree
## Focus HUD preference: menu toggle, pause-menu toggle, immediate race
## effect, restoration and persistence; essential race panels stay visible.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_hud_focus_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui
    hud.hud_focus = false
    assert(is_instance_valid(hud.hud_button), "Menu must expose a HUD focus preference")
    assert(hud.hud_button.text == "HUD: FULL",
        "HUD focus must start as FULL when disabled")
    hud.hud_button.pressed.emit()
    assert(hud.hud_focus and hud.hud_button.text == "HUD: FOCUS",
        "Pressing the menu option must enable FOCUS")
    var cfg := ConfigFile.new()
    assert(cfg.load("user://marble_settings.cfg") == OK)
    assert(bool(cfg.get_value("controls","hud_focus",false)),
        "Enabling FOCUS must persist controls/hud_focus")

    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    stage.race_time = 10.0
    hud._hide_opening_grid()
    _refresh(stage)
    assert(not hud.leaderboard.get_parent().visible,
        "FOCUS must hide the TOP RACERS panel")
    assert(not hud.speed_label.get_parent().visible,
        "FOCUS must hide the speed panel")
    assert(hud.clock_label.get_parent().visible and hud.place_label.get_parent().visible,
        "FOCUS must keep the timer and place panels")
    assert(hud.race_radar.visible and hud.course_progress.visible,
        "FOCUS must keep the 30-marble radar and course progress")
    assert(hud.remaining_label.get_parent().visible,
        "FOCUS must keep the track/layout header")

    # The pause menu can switch HUD density without leaving the race.
    hud.pause_race()
    assert(hud.pause_layer.visible, "Pause must open while racing")
    assert(is_instance_valid(hud.pause_hud_button),
        "Pause menu must expose a HUD focus preference")
    assert(hud.pause_hud_button.text == "HUD: FOCUS",
        "Pause button must reflect the active FOCUS mode")
    hud.pause_hud_button.pressed.emit()
    assert(not hud.hud_focus and hud.hud_button.text == "HUD: FULL" and
        hud.pause_hud_button.text == "HUD: FULL",
        "Pause toggle must return to FULL and sync the main menu label")
    assert(hud.leaderboard.get_parent().visible and hud.speed_label.get_parent().visible,
        "Pause toggle to FULL must restore the hidden panels immediately")
    hud.resume_race()
    assert(not hud.pause_layer.visible and not paused,
        "Resume must close the pause menu")
    stage.race_state = "RACING"
    _refresh(stage)

    hud._toggle_hud_focus()
    assert(hud.hud_focus and hud.hud_button.text == "HUD: FOCUS",
        "Second toggle must enable FOCUS again")
    _refresh(stage)
    assert(not hud.leaderboard.get_parent().visible and
        not hud.speed_label.get_parent().visible,
        "Enabling FOCUS again must hide the secondary panels")
    hud._toggle_hud_focus()
    assert(not hud.hud_focus and hud.hud_button.text == "HUD: FULL",
        "Toggling again must return to FULL")
    _refresh(stage)
    assert(hud.leaderboard.get_parent().visible and hud.speed_label.get_parent().visible,
        "Returning to FULL must restore the hidden panels")

    hud._toggle_hud_focus()
    assert(hud.hud_focus, "Third toggle must enable FOCUS again")
    hud.hud_focus = false
    hud._load_controls_config()
    assert(hud.hud_focus and hud.hud_button.text == "HUD: FOCUS",
        "A saved FOCUS preference must reload from marble_settings.cfg")
    _refresh(stage)
    assert(not hud.leaderboard.get_parent().visible,
        "Reloaded FOCUS must still hide secondary panels in race")

    hud._toggle_hud_focus()
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_hud_focus_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("HUD_FOCUS_PASS: menu and pause toggles, immediate hide/restore of TOP RACERS and speed, essential panels kept, persisted preference reloaded")

func _refresh(game: Node3D) -> void:
    game.ui.locator_sample_time = 1.0 / 30.0
    game.ui.label_timer = 1.0
    game.ui.update_hud()
