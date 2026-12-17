extends SceneTree
## Pause/resume/restart/OS-background regression on real game scene.
func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    for n in range(3):
        await process_frame
    assert(scene.ui.pause_layer != null and not scene.ui.pause_layer.visible,
        "Pause dialog must start hidden")
    scene.start_race("Grip Tape")
    scene.countdown = 0.02
    for n in range(6):
        await process_frame
    assert(scene.race_state == "RACING", "Race did not start")
    var pad = scene.ui.touch_controls
    var saved_hand: bool = pad.left_handed
    var bounds: Vector2 = pad.get_viewport_rect().size
    # Earlier CI checks persist hand and sensitivity settings. Exercise
    # both mirrored layouts without assuming or overwriting saved controls.
    for left_handed in [saved_hand,not saved_hand]:
        pad.left_handed = left_handed
        var steer_at := bounds*Vector2(0.84 if left_handed else 0.16,0.81)
        var turbo_at := bounds*Vector2(pad.boost_center_fraction(),0.81)
        _thumb_down(7,steer_at)
        var drag := InputEventScreenDrag.new()
        drag.index = 7
        drag.position = steer_at+Vector2(pad.steering_radius()*0.9,0)
        root.push_input(drag,true)
        _thumb_down(8,turbo_at)
        assert(pad.joystick_finger == 7 and pad.boost_finger == 8 and
            scene.boosting and scene.steer_target > 0.3,
            "The two touches must steer and boost before focus loss in either layout")
        root.focus_exited.emit()
        assert(not paused and scene.race_state == "RACING" and not scene.ui.pause_layer.visible,
            "An overlay that only takes focus must not pause the game")
        assert(pad.joystick_finger == -1 and pad.boost_finger == -1 and
            not scene.boosting and is_zero_approx(scene.steer_target),
            "Lost focus must neutralize controls even without touch-up events")
        scene.ui.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
        root.push_input(drag,true)
        assert(pad.joystick_finger == -1 and is_zero_approx(scene.steer_target),
            "A stale drag must never recapture steering after focus returns")
        _thumb_up(7,drag.position)
        _thumb_up(8,turbo_at)
    pad.left_handed = true
    var camera := scene.ui.hud_layer.find_child("RaceCamera",true,false) as Button
    for button: Button in [camera,scene.ui.pause_button_ref]:
        var at := button.get_global_rect().get_center()
        _thumb_down(9,at)
        var sweep := InputEventScreenDrag.new()
        sweep.index = 9
        sweep.position = at-Vector2(pad.steering_radius(),0.0)
        root.push_input(sweep,true)
        assert(pad.joystick_finger == -1 and is_zero_approx(scene.steer_target),
            "Camera and Pause must not capture the left-handed steering thumb")
        var outside := bounds*Vector2(0.80,0.82)
        _thumb_down(10,outside)
        assert(pad.joystick_finger == 10,"A separate touch still owns real steering")
        _thumb_up(9,sweep.position)
        assert(pad.joystick_finger == 10,"Releasing the button does not release the other thumb")
        _thumb_up(10,outside)
    pad.left_handed = saved_hand
    scene.ui.touch_controls._set_steer(0.8)
    scene.ui.touch_controls._set_boost(true)
    assert(scene.boosting and scene.steer_target > 0.0, "Controls failed before pause")
    scene.ui.label_timer = 0.25
    scene.ui.update_hud()
    assert(scene.ui.place_label.text.ends_with(" / %d" % scene.MARBLE_COUNT))
    scene.ui.pause_race()
    assert(paused, "SceneTree must pause on user pause")
    assert(scene.ui.pause_rank.is_visible_in_tree() and
        scene.ui.pause_rank.text.ends_with(" / %d" % scene.MARBLE_COUNT),
        "The paused standings must show the full race size")
    assert(scene.ui.pause_layer.visible, "Pause menu must show")
    assert(not scene.boosting and absf(scene.steer_target) < 0.001,
        "Pause must release both controls")
    var perk_caption: String = "BANDE ADHÉRENTE" if scene.ui.race_ui_fr else "GRIP TAPE"
    assert(scene.ui.pause_details.text.contains(perk_caption),
        "Pause overlay must show current perk")
    var frozen_time: float = scene.race_time
    for n in range(5):
        await process_frame
    assert(is_equal_approx(scene.race_time,frozen_time),
        "Paused gameplay time must not advance")
    var prior_motion: bool = scene.ui.reduced_motion
    var held_player: Node3D = scene.player
    var camera_button: Button = scene.ui.pause_motion_button
    assert(camera_button.is_visible_in_tree() and camera_button.size.y >= 48.0)
    camera_button.pressed.emit()
    assert(scene.ui.reduced_motion != prior_motion and paused and held_player == scene.player and
        is_equal_approx(scene.race_time,frozen_time), "Camera preference must not restart or unpause")
    assert(camera_button.text == scene.ui.reduced_motion_button.text and
        camera_button.accessibility_name == camera_button.text)
    var settings := ConfigFile.new()
    assert(settings.load("user://marble_settings.cfg") == OK and
        bool(settings.get_value("controls","reduced_motion",false)) != prior_motion,
        "A camera preference adjusted from pause must persist")
    camera_button.pressed.emit()
    assert(scene.ui.reduced_motion == prior_motion)
    scene.ui.resume_race()
    assert(not paused and not scene.ui.pause_layer.visible, "Resume should unpause")
    assert(not quit_on_go_back,"Android Back is routed through the HUD, not application exit")
    root.go_back_requested.emit()
    assert(paused and scene.ui.pause_layer.visible,"Back requests local race pause")
    root.go_back_requested.emit()
    assert(not paused and not scene.ui.pause_layer.visible and scene.race_state == "RACING",
        "Back resumes the same paused race")
    scene.ui.pause_race()
    assert(paused, "Pause should be repeatable")
    var previous_board: Node3D = scene.board
    var previous_layout: int = scene.built_variation
    scene.ui._restart_from_pause()
    assert(scene.board == previous_board and scene.built_variation == previous_layout,
        "Restart from pause must replay the selected layout")
    assert(is_zero_approx(scene.kinetic_time), "Retry must reset the course mechanism clock")
    assert(not paused and scene.race_state == "COUNTDOWN",
        "Restart must rebuild a live race")
    assert(scene.racers.size() == scene.MARBLE_COUNT and not scene.ui.pause_layer.visible,
        "Restart should preserve all racers and hide pause menu")
    scene.countdown = 0.02
    for n in range(5):
        await process_frame
    scene.ui.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
    assert(paused and scene.ui.pause_layer.visible,
        "Android background must pause active race")
    scene.ui._leave_from_pause()
    assert(not paused and scene.race_state == "MENU", "Exit should return to menu")
    assert(not scene.ui.pause_layer.visible and not scene.ui.touch_controls.boost_pressed,
        "Leaving paused race must clear overlays and controls")
    scene.net.role = "client"
    scene.net.connected = true
    scene.start_race("Grip Tape")
    scene.race_state = "RACING"
    scene.ui.touch_controls._set_steer(-0.8)
    scene.ui.touch_controls._set_boost(true)
    scene.ui.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
    assert(scene.net.is_active() and not paused and scene.race_state == "RACING" and
        not scene.boosting and is_zero_approx(scene.steer_target),
        "Online overlay focus loss must release input without leaving the room")
    scene.ui.touch_controls._set_steer(-0.8)
    scene.ui.touch_controls._set_boost(true)
    scene.ui.pause_button_ref.pressed.emit()
    assert(scene.ui.online_leave_layer.visible and not paused and scene.net.is_active())
    assert(not scene.ui.touch_controls.enabled and not scene.boosting and scene.steer_target == 0.0)
    scene.ui.online_stay_button.pressed.emit()
    assert(not scene.ui.online_leave_layer.visible and scene.ui.touch_controls.enabled and scene.net.is_active())
    scene.ui.pause_button_ref.pressed.emit()
    var leave := scene.ui.online_leave_layer.find_child("ConfirmLeaveRace", true, false) as Button
    leave.pressed.emit()
    assert(scene.race_state == "MENU" and not scene.net.is_active() and scene.ui.touch_controls.enabled)
    print("PAUSE_LIFECYCLE_PASS: race-time freeze, controls, resume, restart, Android background, menu")
    scene.queue_free()
    for n in range(4):
        await process_frame
    quit(0)

func _thumb_down(id: int, position: Vector2) -> void:
    var touch := InputEventScreenTouch.new()
    touch.index = id
    touch.position = position
    touch.pressed = true
    root.push_input(touch,true)

func _thumb_up(id: int, position: Vector2) -> void:
    var touch := InputEventScreenTouch.new()
    touch.index = id
    touch.position = position
    root.push_input(touch,true)
