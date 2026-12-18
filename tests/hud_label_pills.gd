extends SceneTree
## Floating HUD labels that used to sit raw over the 3D scene (the drafting
## DRAFT tag and the closest-rival callout) carry a matching dark navy pill
## behind them, tracked to the label rect and ignored by touch input.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_hud_pills_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    assert(game.set_track(0))
    game.start_race("Grip Tape")
    for i in range(3):
        await process_frame
    game.ui.set_process(false)
    for spec in [["boost_label", game.ui.boost_label], ["duel_label", game.ui.duel_label]]:
        var label: Label = spec[1]
        assert(label != null, "Missing HUD label %s" % spec[0])
        var pill := label.get_node_or_null("LabelPill") as Panel
        assert(pill != null, "%s needs its dark pill backdrop" % spec[0])
        assert(pill.show_behind_parent, "Pill must draw behind its label text")
        assert(pill.mouse_filter == Control.MOUSE_FILTER_IGNORE,
            "Pill must never intercept steering or boost touches")
        var style := pill.get_theme_stylebox("panel") as StyleBoxFlat
        assert(style != null, "Pill uses a flat navy stylebox")
        assert(style.bg_color.a >= 0.75 and style.bg_color.get_luminance() < 0.2,
            "Pill fill must be a dark navy panel matching the HUD family")
        assert(style.border_color.a >= 0.4 and style.corner_radius_top_left >= 6,
            "Pill carries a rounded accent border")
        assert(pill.offset_left <= -8.0 and pill.offset_right >= 8.0,
            "Pill extends past the label rect like the other cue chips")
        assert(pill.anchor_left == 0.0 and pill.anchor_right == 1.0 and
            pill.anchor_top == 0.0 and pill.anchor_bottom == 1.0,
            "Pill tracks the label rect")
    var outline: int = game.ui.boost_label.get_theme_constant("outline_size")
    assert(outline >= 2, "Boost label keeps a readable dark outline inside the pill")
    # Using the real label still satisfies the slipstream wording contract.
    game.ui.boost_label.visible = true
    assert(game.ui.boost_label.text.contains("DRAFT"))
    print("HUD_LABEL_PILLS_PASS: DRAFT and closest-rival floating labels now sit on tracked navy accent pills that ignore touch input")
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_hud_pills_career.cfg"))
    quit(0)
