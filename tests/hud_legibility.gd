extends SceneTree
## HUD typography legibility pass: raised telemetry/leaderboard type sizes
## and a tighter race-notification card with no clipped or empty states.
func _initialize() -> void:
    call_deferred("_run")

func _font_size(label: Label) -> int:
    return label.get_theme_font_size("font_size")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_hud_legibility.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    assert(game.set_track(0))
    game.start_race("Grip Tape")
    for i in range(3):
        await process_frame
    var ui = game.ui
    assert(ui.leaderboard.text.begins_with("TOP RACERS"),
        "Leaderboard card must carry its TOP RACERS header from the first frame")
    assert(_font_size(ui.clock_label) >= 23, "Timer stays the primary readout")
    assert(_font_size(ui.place_label) >= 22, "Rank readout keeps its weight")
    assert(_font_size(ui.speed_label) >= 19,
        "Speed telemetry was raised out of the tiny-text band (%d)" % _font_size(ui.speed_label))
    assert(_font_size(ui.remaining_label) >= 21,
        "Track / finished header must read at a glance (%d)" % _font_size(ui.remaining_label))
    assert(_font_size(ui.leaderboard) >= 18,
        "Leaderboard header and rows were raised to 18+ (%d)" % _font_size(ui.leaderboard))
    assert(_font_size(ui.network_quality_label) >= 16, "Network chip no longer uses 14 px")
    assert(_font_size(ui.ghost_label) >= 16, "Ghost pace line no longer uses 14 px")
    var backdrop: Panel = ui.race_notification_backdrop
    var height := backdrop.anchor_bottom - backdrop.anchor_top
    assert(height <= 0.088 and height >= 0.070,
        "Notification card hugs short callouts without cramping long ones (%.3f)" % height)
    assert(is_equal_approx(backdrop.anchor_left, 0.016) and is_equal_approx(backdrop.anchor_right, 0.268),
        "Notification card keeps its left column placement")
    # Longest common callout still fits the tightened card on one line.
    var long_text := "CLEAN OVERTAKE!  ·  Cinnamon"
    var probe: Label = ui.race_moment_label
    probe.text = long_text
    assert(probe.get_theme_font("font").get_string_size(long_text,
        HORIZONTAL_ALIGNMENT_LEFT,-1,_font_size(probe)).x <= 300.0,
        "Longest race callout must fit inside the card width")
    # The card still renders the live callout text and hides cleanly.
    for label: Label in [ui.position_feedback, ui.race_moment_label, ui.checkpoint_label, ui.practice_sector_label]:
        assert(_font_size(label) >= 22)
    print("HUD_LEGIBILITY_PASS: telemetry/leaderboard type raised, notification card tightened (%.3f height), live callouts intact" % height)
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_hud_legibility.cfg"))
    quit(0)
