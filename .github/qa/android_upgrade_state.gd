extends Node
# This autoload is added only to the two APKs built by the emulator workflow.
const FINISH_TIME := 45.25
const PERK := "Grip Tape"
const DUEL_BEST_MS := 46250
const DUEL = preload("res://scripts/race_challenge.gd")
const SHARE = preload("res://scripts/android_duel_share.gd")

func _ready() -> void:
    await get_tree().process_frame
    if get_tree().current_scene == null:
        await get_tree().scene_changed
    _run()

func _run() -> void:
    var game: Node3D = get_tree().current_scene
    var seed := OS.has_feature("android_upgrade_seed") or "--seed" in OS.get_cmdline_user_args()
    if seed:
        if OS.has_feature("android") and not await _await_first_touch(game):
            _finish("seed",false)
            return
        if OS.has_feature("android") and not _verify_android_pacing_config(game):
            _finish("seed",false)
            return
        if not _seed(game):
            _finish("seed",false)
            return
        _finish("seed",true)
        return
    if OS.has_feature("android_upgrade_verify") or "--verify" in OS.get_cmdline_user_args():
        var verified := _verify(game)
        _finish("verify",verified)
        if verified and OS.has_feature("android"):
            _verify_duel_sharesheet(game)

func _await_first_touch(game: Node3D) -> bool:
    await get_tree().process_frame
    await get_tree().process_frame
    var launch: Button = game.ui.menu_quick_race
    if not launch.is_visible_in_tree() or launch.size.y < 48.0:
        push_error("FIRST_RACE_QA: the launch button is not visible or too small")
        return false
    var center := launch.get_screen_transform()* (launch.size*0.5)
    var proof := FileAccess.open("user://android-first-race-tap.txt",FileAccess.WRITE)
    if proof == null or not center.is_finite():
        return false
    proof.store_string("%d %d" % [roundi(center.x),roundi(center.y)])
    proof.close()
    var deadline := Time.get_ticks_msec()+75000
    while game.race_state == "MENU" and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    if game.race_state not in ["COUNTDOWN","RACING"] or (
        game.built_variation != 0 or game.selected_perk != PERK or game.racers.size() != 30):
        push_error("FIRST_RACE_QA: tap did not launch Woodworks with the default perk")
        return false
    game.return_to_menu()
    print("ANDROID_FIRST_RACE_PASS: one launcher tap opened Woodworks with 30 racers")
    return true

func _verify_android_pacing_config(game: Node3D) -> bool:
    game.set_graphics_quality(0)
    if Engine.max_fps != 30:
        push_error("FRAME_PACING_QA: fixed Economy must be capped at 30 FPS")
        return false
    game.set_graphics_quality(3)
    game._auto_quality_sample(24.0,12.0,0.7)
    if game.graphics_quality != 0 or Engine.max_fps != 60:
        push_error("FRAME_PACING_QA: Auto fallback must observe headroom above 30 FPS")
        return false
    game._auto_quality_sample(59.0,28.0,0.0)
    if game.graphics_quality != 1 or Engine.max_fps != 60:
        push_error("FRAME_PACING_QA: Auto must recover after sustained smooth delivery")
        return false
    print("ANDROID_PACING_CONFIG_PASS: manual Economy cap and Auto recovery (synthetic input)")
    return true

func _seed(game: Node3D) -> bool:
    if game.career.finishes != 0 or FileAccess.file_exists(game.best_ghost.save_path):
        push_error("The first APK requires fresh emulator app data")
        return false
    game.career.starts = 1
    var result: Dictionary = game.career.complete(0,1,FINISH_TIME,true)
    if not result.get("record",false) or not FileAccess.file_exists(game.career.save_path):
        push_error("Could not persist a first career result")
        return false
    game.best_ghost.begin(0,0,PERK,true)
    for i in range(452):
        var z := -float(i)*0.45
        game.best_ghost.tick(float(i)*0.101,
            Vector3(game.track_center_at(z),game.height_at(z)+0.39,z),0)
    if not game.best_ghost.finish(FINISH_TIME,true,PackedFloat64Array([10.0,21.0,33.0])):
        push_error("Could not persist a personal best ghost")
        return false
    game.set_graphics_quality(0)
    game.toggle_fps_overlay()
    game.ui._hand_pressed()
    game.friend_duel_slot.accept(DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME))
    if not game.friend_duel_slot.record(DUEL_BEST_MS) or not FileAccess.file_exists(game.friend_duel_slot.path):
        push_error("Could not save an offline friend duel")
        return false
    return true

func _verify(game: Node3D) -> bool:
    if (game.career.finishes != 1 or game.career.victories != 1 or
            game.career.unlocked != 2 or game.career.track_best[0] != 1 or
            not is_equal_approx(game.career.track_time[0],FINISH_TIME)):
        push_error("Updated game did not load the saved career, unlock or personal best")
        return false
    game.best_ghost.begin(0,0,PERK,true)
    if (not game.best_ghost.replay_available or game.best_ghost.replay_samples.size() < 400 or
            not is_equal_approx(game.best_ghost.best_time,FINISH_TIME) or
            not is_equal_approx(game.best_ghost.crossing_delta(1,22.0),1.0)):
        push_error("Updated game did not load the ghost and its checkpoint data")
        return false
    if game.graphics_setting != 0 or not game.show_fps or not game.ui.touch_controls.left_handed:
        push_error("Updated game did not load the video and touch settings")
        return false
    if game.friend_duel_slot.code != DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME) or (
        game.friend_duel_slot.best_ms != DUEL_BEST_MS):
        push_error("Updated game did not load the last duel and personal time")
        return false
    return true

func _verify_duel_sharesheet(game: Node3D) -> void:
    var code := DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME)
    var message := DUEL.invitation(code,"WOODWORKS")
    if code.is_empty() or DUEL.extract_code(message) != code:
        _finish("duel-share",false)
        return
    # Use the product's actual paste-confirmation path but keep the race
    # unstarted here, to retain byte-identical upgrade save assertions.
    var hud: CanvasLayer = game.ui
    hud._open_duel_dialog(false)
    hud.duel_input.text = message
    hud._refresh_duel_preview(message)
    var preview_ok: bool = not hud.duel_dialog.get_ok_button().disabled and (
        hud.duel_caption.text.contains("45.250"))
    hud.duel_dialog.hide()
    if not preview_ok:
        push_error("DUEL_SHARE_QA: invitation preview rejected")
    elif not SHARE.open_chooser(message):
        push_error("DUEL_SHARE_QA: Android chooser could not be constructed")
        preview_ok = false
    _finish("duel-share",preview_ok)

func _finish(phase: String, passed: bool) -> void:
    var proof := FileAccess.open("user://android-upgrade-%s.txt" % phase,FileAccess.WRITE)
    if proof == null:
        push_error("Could not write Android upgrade test result")
        get_tree().quit(1)
        return
    proof.store_string("pass" if passed else "fail")
    proof.close()
    print("ANDROID_UPGRADE_STATE_",phase.to_upper(),"_", "PASS" if passed else "FAIL")
    if not OS.has_feature("android"):
        get_tree().quit(0 if passed else 1)
