extends Node
# This autoload is added only to the two APKs built by the emulator workflow.
const FINISH_TIME := 45.25
const PERK := "Grip Tape"
const DUEL_BEST_MS := 46250
const DUEL = preload("res://scripts/race_challenge.gd")
const SHARE = preload("res://scripts/android_duel_share.gd")
const CARD = preload("res://scripts/duel_card.gd")
const CARD_SAVE = preload("res://scripts/duel_card_save.gd")

var tracing_home := false

func _notification(what: int) -> void:
    if tracing_home and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED or
        what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
        print("ANDROID_HOME_TRACE: notification=%s ms=%s" % [what, Time.get_ticks_msec()])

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
        if OS.has_feature("android") and not await _verify_career_backup_ui(game):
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
    var shipped_url := FileAccess.get_file_as_string("res://config/online_server.txt").strip_edges()
    if not shipped_url.begins_with("wss://") or game.net.online_url() != shipped_url:
        push_error("ONLINE_DEFAULT_QA: clean Android install did not load the packaged online address")
        return false
    print("ANDROID_PACKAGED_ONLINE_PASS: clean install loaded the shipped default address without network access")
    var launch: Button = game.ui.menu_quick_race
    if not launch.is_visible_in_tree() or launch.size.y < 48.0:
        push_error("FIRST_RACE_QA: the launch button is not visible or too small")
        return false
    if not _offer_tap(launch,"first-race"):
        return false
    var deadline := Time.get_ticks_msec()+75000
    while game.race_state == "MENU" and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    if game.race_state not in ["COUNTDOWN","RACING"] or (
        game.built_variation != 0 or game.selected_perk != PERK or game.racers.size() != 30):
        push_error("FIRST_RACE_QA: tap did not launch Woodworks with the default perk")
        return false
    print("ANDROID_FIRST_RACE_PASS: one launcher tap opened Woodworks with 30 racers")
    if not await _await_android_resume(game) or not await _await_android_system_back(game):
        return false
    # Drive only presentation; leave all save files to the existing seed.
    var hud: CanvasLayer = game.ui
    game.race_state = "RESULTS"
    game.last_result = {"finished":false,"outcome":"OFF TRACK"}
    hud.show_results(0,12.0,[])
    await get_tree().process_frame
    await get_tree().process_frame
    if not hud.result_focus.is_visible_in_tree() or hud.results_scroll.visible or (
        not hud.result_next_hint.text.contains("between the rails")):
        push_error("RACE_RECAP_QA: expected off-track coaching in the compact recap")
        return false
    if not _offer_tap(hud.result_details_button,"race-details"):
        return false
    deadline = Time.get_ticks_msec()+75000
    while not hud.results_scroll.visible and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    await get_tree().process_frame
    var card: Rect2 = hud.results_card.get_global_rect()
    if not hud.results_scroll.is_visible_in_tree() or hud.result_focus.visible or (
        not hud.replay_button_ref.is_visible_in_tree()) or (
        not card.encloses(hud.replay_button_ref.get_global_rect())):
        push_error("RACE_RECAP_QA: detail tap must leave retry in view")
        return false
    var before_layout: int = game.built_variation
    var before_track: int = game.selected_track
    var before_perk: String = game.selected_perk
    if not _offer_tap(hud.replay_button_ref,"same-layout-retry"):
        return false
    deadline = Time.get_ticks_msec()+35000
    while game.race_state == "RESULTS" and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    if game.race_state not in ["COUNTDOWN","RACING"] or (
        game.built_variation != before_layout or game.selected_track != before_track or
        game.selected_perk != before_perk or hud.results_layer.visible):
        push_error("RACE_RECAP_QA: retry did not start the same circuit, layout and perk")
        return false
    game.return_to_menu()
    print("ANDROID_RACE_RECAP_PASS: real details and retry taps restarted the same circuit, layout and perk")
    return true

func _await_android_resume(game: Node3D) -> bool:
    var tree := get_tree()
    var started := Time.get_ticks_msec()
    var initial_countdown: float = game.countdown
    var deadline := started + 30000
    var frames := 0
    var paused_frames := 0
    var unfocused_frames := 0
    var last_progress_at := started
    var last_countdown := initial_countdown
    var extended := false
    while game.race_state == "COUNTDOWN":
        var now := Time.get_ticks_msec()
        if now >= deadline:
            # Software-rendered CI can take just over 30 wall seconds to
            # simulate the genuine 3.3-second countdown. Only an observed,
            # focused countdown already near GO can earn one short extension.
            if extended or paused_frames != 0 or unfocused_frames != 0 or (
                    tree.paused or not tree.root.has_focus() or now-last_progress_at > 3000 or (
                    not is_finite(last_countdown) or last_countdown <= 0.0 or last_countdown > 0.75 or
                    initial_countdown-last_countdown < 2.0)):
                break
            extended = true
            deadline += 15000
            print("ANDROID_QA_COUNTDOWN_PROGRESS: extending a live near-finish emulator countdown")
        await tree.process_frame
        frames += 1
        paused_frames += int(tree.paused)
        unfocused_frames += int(not tree.root.has_focus())
        if is_finite(game.countdown) and float(game.countdown) < last_countdown:
            last_countdown = game.countdown
            last_progress_at = Time.get_ticks_msec()
    if game.race_state != "RACING":
        var wall_ms := Time.get_ticks_msec() - started
        var progressed := maxf(0.0,initial_countdown-float(game.countdown))
        print("ANDROID_UPGRADE_COUNTDOWN_DIAG wall_ms=%d simulated_s=%.3f remaining_s=%.3f phase=%s frames=%d wall_fps=%.2f engine_fps=%.2f paused=%s focused=%s paused_frames=%d unfocused_frames=%d" % [
            wall_ms,progressed,game.countdown,game.race_state,frames,
            1000.0*frames/maxi(1,wall_ms),Engine.get_frames_per_second(),
            tree.paused,tree.root.has_focus(),paused_frames,unfocused_frames])
        push_error("LIFECYCLE_QA: race did not enter the running state")
        return false
    var guide: Label = game.ui.woodworks_guide_label
    deadline = Time.get_ticks_msec()+1500
    while not guide.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    var steer_name := "JOYSTICK" if game.ui.race_ui_fr else "STICK"
    if not guide.is_visible_in_tree() or not guide.text.contains(steer_name):
        push_error("FIRST_RACE_QA: first live mobile guidance must name the visible stick")
        return false
    print("ANDROID_FIRST_CONTROLS_PASS: live first-race instruction names the touch stick")
    var pad: Control = game.ui.touch_controls
    var bounds := pad.get_viewport_rect().size
    var steer_at := bounds*Vector2(0.84 if pad.left_handed else 0.16,0.81)
    var turbo_at := bounds*Vector2(pad.boost_center_fraction(),0.81)
    _push_touch(7,steer_at,true)
    var drag := InputEventScreenDrag.new()
    drag.index = 7
    drag.position = steer_at+Vector2(pad.steering_radius()*0.9,0.0)
    tree.root.push_input(drag,true)
    _push_touch(8,turbo_at,true)
    if pad.joystick_finger != 7 or pad.boost_finger != 8 or not game.boosting or game.steer_target < 0.3:
        push_error("LIFECYCLE_QA: did not capture both injected viewport touches")
        return false
    var armed := FileAccess.open("user://android-lifecycle-armed.txt",FileAccess.WRITE)
    if armed == null:
        return false
    tracing_home = true
    armed.store_string("armed")
    armed.close()
    # The driver sends a real Android HOME and relaunches the same activity.
    # No pause/focus notification is synthesized by this script.
    deadline = Time.get_ticks_msec()+65000
    while not tree.paused and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    if not tree.paused or not game.ui.pause_layer.is_visible_in_tree() or game.race_state != "RACING":
        push_error("LIFECYCLE_QA: returning to the app did not leave the live race safely paused")
        return false
    if pad.joystick_finger != -1 or pad.boost_finger != -1 or game.boosting or not is_zero_approx(game.steer_target):
        push_error("LIFECYCLE_QA: Android background left a control captured")
        return false
    print("ANDROID_HOME_TRACE: live race paused with both controls neutral")
    var frozen: float = game.race_time
    for frame in range(5):
        await tree.process_frame
    if not is_equal_approx(game.race_time,frozen):
        push_error("LIFECYCLE_QA: the race clock advanced while paused")
        return false
    var hud: CanvasLayer = game.ui
    var same_player: Node3D = game.player
    var same_track: int = game.selected_track
    var same_layout: int = game.built_variation
    var camera_button: Button = hud.pause_motion_button
    if hud.reduced_motion or not is_instance_valid(camera_button) or camera_button.size.y < 48.0 or (
        not hud.pause_layer.find_child("PauseDashboard",true,false).get_global_rect().encloses(
            camera_button.get_global_rect())) or not _offer_tap(camera_button,"pause-camera"):
        push_error("PAUSE_CAMERA_QA: fresh preference or camera action in pause is invalid")
        return false
    deadline = Time.get_ticks_msec()+35000
    while not hud.reduced_motion and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    var settings := ConfigFile.new()
    if not hud.reduced_motion or not tree.paused or game.player != same_player or (
        game.selected_track != same_track or game.built_variation != same_layout or
        not is_equal_approx(game.race_time,frozen)) or (
        settings.load("user://marble_settings.cfg") != OK or
        not bool(settings.get_value("controls","reduced_motion",false))):
        push_error("PAUSE_CAMERA_QA: camera tap must persist without resuming or replacing the race")
        return false
    print("ANDROID_PAUSE_CAMERA_PASS: real tap saved stable camera with the same race and frozen clock")
    if not _offer_tap(game.ui.pause_resume_button,"lifecycle-resume"):
        return false
    deadline = Time.get_ticks_msec()+35000
    while tree.paused and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    if tree.paused or game.ui.pause_layer.visible or game.race_state != "RACING":
        push_error("LIFECYCLE_QA: tapping Resume did not resume the same race")
        return false
    tree.root.push_input(drag,true)
    if pad.joystick_finger != -1 or not is_zero_approx(game.steer_target):
        push_error("LIFECYCLE_QA: a stale drag was recaptured after resuming")
        return false
    _push_touch(7,drag.position,false)
    _push_touch(8,turbo_at,false)
    tracing_home = false
    print("ANDROID_HOME_RESUME_PASS: two held controls released, clock frozen, explicit Resume restored the same race")
    return true

func _await_android_system_back(game: Node3D) -> bool:
    var tree := get_tree()
    var same_player: Node3D = game.player
    var same_board: Node3D = game.board
    var armed := FileAccess.open("user://android-system-back.txt",FileAccess.WRITE)
    if armed == null:
        return false
    armed.store_string("armed")
    armed.close()
    # The driver sends a real KEYCODE_BACK to the Android activity.
    var deadline := Time.get_ticks_msec()+35000
    while not tree.paused and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    if not tree.paused or not game.ui.pause_layer.is_visible_in_tree() or game.race_state != "RACING" or (
        game.board != same_board or game.player != same_player):
        push_error("SYSTEM_BACK_QA: system Back must pause the original running race")
        return false
    var frozen: float = game.race_time
    for i in range(5):
        await tree.process_frame
    if not is_equal_approx(game.race_time,frozen) or not _offer_tap(game.ui.pause_resume_button,"back-resume"):
        push_error("SYSTEM_BACK_QA: Back did not leave the race safely paused")
        return false
    deadline = Time.get_ticks_msec()+35000
    while tree.paused and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    if tree.paused or game.race_state != "RACING" or game.board != same_board or game.player != same_player:
        push_error("SYSTEM_BACK_QA: resume must keep the original race")
        return false
    print("ANDROID_SYSTEM_BACK_PASS: actual Android Back paused the same race; Resume kept player and track")
    return true

func _push_touch(id: int, position: Vector2, down: bool) -> void:
    var touch := InputEventScreenTouch.new()
    touch.index = id
    touch.position = position
    touch.pressed = down
    get_tree().root.push_input(touch,true)

func _offer_tap(button: Button, key: String) -> bool:
    var center := button.get_screen_transform() * (button.size*0.5)
    if not button.is_visible_in_tree() or not center.is_finite():
        return false
    var proof := FileAccess.open("user://android-%s-tap.txt" % key,FileAccess.WRITE)
    if proof == null:
        return false
    proof.store_string("%d %d" % [roundi(center.x),roundi(center.y)])
    proof.close()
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

func _verify_career_backup_ui(game: Node3D) -> bool:
    var hud: CanvasLayer = game.ui
    hud.show_backup_dialog()
    await get_tree().process_frame
    var copy: Button = hud.backup_layer.find_child("CopyCareerCode",true,false)
    if not is_instance_valid(copy) or not copy.is_visible_in_tree() or not DisplayServer.has_feature(
            DisplayServer.FEATURE_CLIPBOARD):
        push_error("CAREER_BACKUP_QA: copy button or Android clipboard unavailable")
        return false
    copy.pressed.emit()
    var deadline := Time.get_ticks_msec()+4000
    while not hud.backup_status.text.begins_with("CODE COPIED.") and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    var code := DisplayServer.clipboard_get()
    if not hud.backup_status.text.begins_with("CODE COPIED.") or not code.begins_with("MARBLE-CAREER-V1."):
        push_error("CAREER_BACKUP_QA: copying was not confirmed by the Android clipboard")
        return false
    # Reading an initially empty editor must show and validate the same
    # code. Editing it must revoke the destructive confirmation.
    var before := FileAccess.get_file_as_bytes(game.career.save_path)
    hud._check_backup_code()
    if hud.backup_input.text != code or hud.backup_confirm_button.disabled:
        push_error("CAREER_BACKUP_QA: the exact copied code was not previewed")
        return false
    hud.backup_input.text = "other text"
    hud.backup_input.text_changed.emit()
    hud._confirm_restore_backup()
    if not hud.backup_confirm_button.disabled or not hud.pending_backup_code.is_empty() or (
            FileAccess.get_file_as_bytes(game.career.save_path) != before):
        push_error("CAREER_BACKUP_QA: editing the preview did not revoke restore safely")
        return false
    hud.show_menu()
    print("ANDROID_CAREER_BACKUP_PASS: clipboard read-back and edited-preview protection")
    return true

func _seed(game: Node3D) -> bool:
    if game.career.finishes != 0 or FileAccess.file_exists(game.best_ghost.save_path) or (
            FileAccess.file_exists(game.best_ghost.LEGACY_SAVE_PATH)):
        push_error("The first APK requires fresh emulator app data")
        return false
    game.career.starts = 1
    var result: Dictionary = game.career.complete(0,1,FINISH_TIME,true)
    if not result.get("record",false) or not FileAccess.file_exists(game.career.save_path):
        push_error("Could not persist a first career result")
        return false
    # Seed the old file format as a faster pre-collision-fix record. This
    # fixture does not export obsolete gameplay in either test APK.
    var legacy := ConfigFile.new()
    var legacy_key: String = game.best_ghost.legacy_storage_key(0,0,PERK)
    legacy.set_value(legacy_key,"best_time",30.0)
    var legacy_points := PackedVector3Array()
    for i in range(300):
        legacy_points.append(Vector3(0,1,-float(i)*0.45))
    legacy.set_value(legacy_key,"points",legacy_points)
    legacy.set_value(legacy_key,"checkpoints",PackedFloat64Array([8.0,16.0,24.0]))
    if legacy.save(game.best_ghost.LEGACY_SAVE_PATH) != OK:
        push_error("Could not seed the historical ghost storage")
        return false
    var legacy_before := FileAccess.get_file_as_bytes(game.best_ghost.LEGACY_SAVE_PATH)
    game.best_ghost.begin(0,0,PERK,true)
    if game.best_ghost.replay_available or not is_nan(game.best_ghost.crossing_delta(1,22.0)) or (
        not is_equal_approx(game.best_ghost.historical_best_time,30.0)):
        push_error("Outdated ghosts must not become the race target")
        return false
    for i in range(452):
        var z := -float(i)*0.45
        game.best_ghost.tick(float(i)*0.101,
            Vector3(game.track_center_at(z),game.height_at(z)+0.39,z),0)
    if not game.best_ghost.finish(FINISH_TIME,true,PackedFloat64Array([10.0,21.0,33.0])):
        push_error("Could not persist a slower but compatible personal ghost")
        return false
    if FileAccess.get_file_as_bytes(game.best_ghost.LEGACY_SAVE_PATH) != legacy_before:
        push_error("Creating a compatible ghost changed the historical file")
        return false
    game.set_graphics_quality(0)
    game.toggle_fps_overlay()
    game.ui._hand_pressed()
    var first := DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME)
    var second := DUEL.make(1,1,PERK,[11.0,22.0,34.0],49.0)
    if not game.friend_duel_slot.accept(first) or not game.friend_duel_slot.record(DUEL_BEST_MS) or (
        not game.friend_duel_slot.accept(second) or not game.friend_duel_slot.record(48511) or
        not game.friend_duel_slot.accept(first) or game.friend_duel_slot.best_ms != DUEL_BEST_MS or
        not FileAccess.file_exists(game.friend_duel_slot.path)):
        push_error("Could not save and reopen the first of two offline duels")
        return false
    # New gameplay no longer creates legacy records. Write one using the
    # existing on-disk archive format to exercise real upgrade compatibility.
    var old := DUEL.make_legacy(2,2,PERK,[12.0,24.0,36.0],52.0)
    var cfg := ConfigFile.new()
    var path: String = game.friend_duel_slot.path
    if old.is_empty() or cfg.load(path) != OK:
        push_error("Could not prepare the historical MR1 duel fixture")
        return false
    cfg.set_value("recent","codes",PackedStringArray([second,old]))
    cfg.set_value("recent","bests",PackedInt32Array([48511,50123]))
    if cfg.save(path) != OK:
        push_error("Could not persist the historical MR1 archive")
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
            not is_equal_approx(game.best_ghost.historical_best_time,30.0) or
            not is_equal_approx(game.best_ghost.crossing_delta(1,22.0),1.0)):
        push_error("Updated game did not keep current and historical ghosts separate")
        return false
    print("ANDROID_GHOST_COMPATIBILITY_PASS: old and compatible times loaded separately after upgrade")
    if game.graphics_setting != 0 or not game.show_fps or not game.ui.touch_controls.left_handed or (
        OS.has_feature("android") and not game.ui.reduced_motion):
        push_error("Updated game did not load the video, touch and camera settings")
        return false
    if game.friend_duel_slot.code != DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME) or (
        game.friend_duel_slot.best_ms != DUEL_BEST_MS):
        push_error("Updated game did not load the last duel and personal time")
        return false
    var archived := DUEL.make(1,1,PERK,[11.0,22.0,34.0],49.0)
    if not game.friend_duel_slot.recent_codes().has(archived) or (
        game.friend_duel_slot.remembered_best(archived) != 48511):
        push_error("Updated game did not load the other duel’s personal time")
        return false
    print("ANDROID_DUEL_HISTORY_PASS: both current duel records survived in-place upgrade")
    var old := DUEL.make_legacy(2,2,PERK,[12.0,24.0,36.0],52.0)
    var before := FileAccess.get_file_as_bytes(game.friend_duel_slot.path)
    if DUEL.parse(old).get("compatibility") != "legacy" or (
            not game.friend_duel_slot.recent_codes().has(old) or
            game.friend_duel_slot.remembered_best(old) != 50123 or
            game.friend_duel_slot.accept(old) or
            FileAccess.get_file_as_bytes(game.friend_duel_slot.path) != before):
        push_error("Updated game did not preserve the MR1 archive without making it writable")
        return false
    print("ANDROID_DUEL_LEGACY_PASS: historical MR1 survived unchanged and cannot become the saved target")
    return true

func _verify_duel_sharesheet(game: Node3D) -> void:
    var code := DUEL.make(0,0,PERK,[10.0,21.0,33.0],FINISH_TIME)
    var message := DUEL.invitation(code,"WOODWORKS")
    if not code.begins_with("MR2-") or DUEL.extract_code(message) != code:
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
    elif not await _verify_duel_clipboard(game,code):
        push_error("DUEL_SHARE_QA: Android could not confirm and paste the duel invitation")
        preview_ok = false
    elif not await _verify_duel_card(code):
        push_error("DUEL_CARD_QA: card PNG did not reach Android MediaStore")
        preview_ok = false
    elif not SHARE.open_chooser(message):
        push_error("DUEL_SHARE_QA: Android chooser could not be constructed")
        preview_ok = false
    _finish("duel-share",preview_ok)

func _verify_duel_clipboard(game: Node3D, code: String) -> bool:
    # CI-only synthetic recap. Start the already saved exhibition so neither
    # calendar records, the friend best, nor the ghost are rewritten.
    if not game.start_friend_challenge(code):
        return false
    var hud: CanvasLayer = game.ui
    game.race_state = "RESULTS"
    game.checkpoint_splits.assign([10.0,21.0,33.0])
    game.player.finished = true
    game.player.finish_time = FINISH_TIME
    game.last_result = {"finished":true,"duel_valid_time":true,
        "duel_time_ms":45250,"duel_target_ms":45250}
    hud.show_results(1,FINISH_TIME,game.get_rankings())
    hud.duel_share_button.pressed.emit()
    await get_tree().process_frame
    if not hud.duel_dialog.visible or not hud.duel_copy_mode:
        game.return_to_menu()
        return false
    hud.duel_dialog.confirmed.emit()
    var deadline := Time.get_ticks_msec()+2500
    while hud.duel_dialog.get_ok_button().disabled and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    var copied: bool = (hud.duel_caption.text.contains("INVITE COPIED") or (
        hud.duel_caption.text.contains("INVITATION COPIÉE"))) and (
        DUEL.extract_code(DisplayServer.clipboard_get()) == code)
    hud.duel_dialog.hide()
    game.return_to_menu()
    if not copied:
        return false
    await get_tree().process_frame
    hud._open_duel_dialog(false)
    hud.duel_input.clear()
    hud._refresh_duel_preview("")
    hud.duel_dialog.custom_action.emit(&"duel_extra")
    var pasted: bool = hud.duel_input.text == code and not hud.duel_dialog.get_ok_button().disabled
    hud.duel_dialog.hide()
    if pasted:
        print("ANDROID_DUEL_CLIPBOARD_PASS: copied exact invite and pasted the matching MR2 code")
    return pasted

func _verify_duel_card(code: String) -> bool:
    # Sandbox emulator only: create a synthetic public card, reopen its own
    # URI through the platform, then remove this exact generated row.
    var image := await CARD.render(self,code,true)
    var saved := CARD_SAVE.save(image,code)
    if saved.is_empty():
        return false
    var wrapped := Engine.get_singleton("JavaClassWrapper")
    var runtime := Engine.get_singleton("AndroidRuntime")
    var uri_type: Variant = wrapped.wrap("android.net.Uri")
    var bitmap_type: Variant = wrapped.wrap("android.graphics.BitmapFactory")
    var resolver: Variant = runtime.getActivity().getContentResolver()
    var uri: Variant = uri_type.parse(str(saved["uri"]))
    var stream: Variant = resolver.openInputStream(uri)
    var verified := false
    if stream != null:
        var decoded: Variant = bitmap_type.decodeStream(stream)
        if decoded != null:
            verified = int(decoded.getWidth()) == 1080 and int(decoded.getHeight()) == 1920
            decoded.recycle()
        stream.close()
    var removed: Variant = resolver.delete(uri,"",PackedStringArray())
    if verified and removed == 1:
        print("ANDROID_DUEL_CARD_PASS: Android MediaStore wrote and reopened the 1080x1920 PNG")
        return true
    return false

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
