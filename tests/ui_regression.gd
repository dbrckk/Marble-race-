extends SceneTree
## End-user flows that headless physics checks cannot cover by themselves.
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
    var game=load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path="user://test_ui_career.cfg"
    game.career.starts=0
    game.career.finishes=0
    game.career.victories=0
    game.career.podiums=0
    game.career.unlocked=1
    game.career.track_best[0]=0
    game.ui.show_menu()
    game.ui._refresh_career_menu()
    assert(game.ui.track_buttons.size()==3,"Expected three selectable courses")
    assert(not game.ui.track_buttons[0].disabled)
    assert(game.ui.track_buttons[1].disabled)
    assert(game.ui.track_buttons[2].disabled)
    await process_frame
    var picker: PanelContainer = game.ui.menu_layer.get_node("CircuitPicker")
    var options: GridContainer = game.ui.menu_layer.get_node("MenuOptions")
    var skins: Button = options.get_node("ExclusiveTemporarySkins")
    var backup: Button = options.get_node("SaveRestore")
    var bounds: Rect2 = game.ui.menu_layer.get_global_rect()
    var launch: Rect2 = game.ui.menu_quick_race.get_global_rect()
    assert(bounds.encloses(launch) and launch.size.y >= 64.0)
    assert(game.ui.menu_quick_race.icon != null)
    assert(game.ui.menu_world_flavor.autowrap_mode == TextServer.AUTOWRAP_OFF,
        "Track flavor must never squeeze the launch card into letter-by-letter wrapping")

    for button: Button in options.get_children():
        assert(button.get_global_rect().size.y >= 51.0 and bounds.encloses(button.get_global_rect()))
        assert(not button.get_global_rect().intersects(picker.get_global_rect()),
            "Circuit picker must not intercept any menu option")
    for button: Button in [skins,backup]:
        var click := InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.position = button.get_global_rect().get_center()
        var hover := InputEventMouseMotion.new()
        hover.position = click.position
        root.push_input(hover,true)
        click.pressed = true
        root.push_input(click,true)
        click = click.duplicate()
        click.pressed = false
        root.push_input(click,true)
        await process_frame
        assert(not game.ui.menu_layer.visible,"%s must receive actual clicks" % button.name)
        game.ui.show_menu()
        await process_frame
    game.ui._select_track(2)
    assert(game.selected_track==0,"Locked course must not be selectable")
    game.career.unlocked=3
    game.ui._refresh_career_menu()
    assert(not game.ui.track_buttons[2].disabled)
    game.ui._select_track(1)
    assert(game.selected_track==1 and game.board.get_meta("track_index")==1)
    game.start_race("Grip Tape")
    game.countdown=0.01
    for i in range(10):
        await physics_frame
        await process_frame
    assert(game.ui.hud_layer.visible)
    assert(game.ui.remaining_label.text.contains("SWITCHBACK"),"Course label missing")
    assert(game.ui.touch_controls.is_visible_in_tree())
    var hud: CanvasLayer = game.ui
    var console: Panel = hud.race_console_frame
    var course: Panel = hud.race_course_frame
    assert(console.visible and course.visible and hud.race_console_badge.texture != null)
    assert(hud.touch_controls.visual_theme == 1 and hud.race_console_theme == 1)
    assert(console.mouse_filter == Control.MOUSE_FILTER_IGNORE and
        course.mouse_filter == Control.MOUSE_FILTER_IGNORE)
    for instrument: Label in [hud.clock_label,hud.place_label,hud.speed_label,
            hud.remaining_label,hud.leaderboard]:
        assert(instrument.is_visible_in_tree() and instrument.get_global_rect().size.y >= 18.0,
            "The live instrumentation text must never collapse to a one-pixel row")
        assert(not instrument.text.is_empty() and instrument.mouse_filter == Control.MOUSE_FILTER_IGNORE)
    assert(not hud.place_label.get_global_rect().intersects(hud.speed_label.get_global_rect()))
    assert(course.get_global_rect().encloses(hud.remaining_label.get_global_rect()))
    assert(hud.race_radar.course_ink == hud.CONSOLE_RIMS[1])
    game.set_graphics_quality(0)
    assert(hud.touch_controls.visual_quality == 0 and hud.race_console_badge.is_visible_in_tree())
    game.set_graphics_quality(2)
    assert(hud.touch_controls.visual_quality == 2 and hud.touch_controls.visual_theme == 1)
    print("RACE_CONSOLE_PASS: real timer/rank/speed geometry, themed radar, touch-safe layout")
    game.player.finished=true
    game.player.finish_time=game.race_time
    game._end_race()
    assert(game.race_state=="RESULTS")
    assert(game.ui.results_layer.visible)
    assert(game.ui.result_header.text.contains("SWITCHBACK"))
    assert(game.career.finishes==1)
    game.return_to_menu()
    assert(game.ui.menu_layer.visible)
    assert(not game.ui.touch_controls.is_visible_in_tree())
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ui_career.cfg"))
    print("UI_PASS: locked selection, course change, race HUD, results, offline career")
    game.queue_free()
    for i in range(4): await process_frame
    quit(0)
