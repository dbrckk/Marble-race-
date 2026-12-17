extends SceneTree
const DUEL_QR := preload("res://scripts/duel_qr.gd")
const DUEL := preload("res://scripts/race_challenge.gd")
## Product regression for HUD ranking, medal semantics and scaled celebration FX.
func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://test_visual_polish_career.cfg"
    game.friend_duel_slot.path = "user://test_visual_polish_duels.cfg"
    game.friend_duel_slot.load_slot()
    assert(game.ui.position_feedback != null, "Missing position feedback")
    for profile in range(3):
        game.set_graphics_quality(profile)
        var expected: int = [12,24,45][profile]
        game._burst(Vector3.ZERO,false)
        var fx: CPUParticles3D = null
        for node in game.get_children():
            if node is CPUParticles3D and node.name == "CheckpointGlitter":
                fx = node
        assert(fx != null and fx.amount == expected, "FX profile scaling mismatch")
        fx.emitting = false
        fx.queue_free()
        await process_frame
    game.start_race("Grip Tape")
    game.racers[0].finished = true
    game.racers[0].finish_time = 38.25
    game.racers[1].display_name = "Unfinished Rival"
    game.last_result = {"finished":true,"stars":3,"record":true,
        "unlocked":true,"clean_passes":2}
    game.ui.show_results(2,43.0,game.get_rankings())
    assert("3 STARS" in game.ui.result_header.text,"Gold presentation mismatched")
    assert(game.ui.result_highlight_panel.visible and
        game.ui.result_highlight.text == "NEW CIRCUIT UNLOCKED",
        "Real reward should be visible before the detailed result report")
    assert(game.ui.earned_result_highlight({"finished":true,"layout_first_win":true},false,1)
        == "FIRST LAYOUT VICTORY")
    assert(game.ui.earned_result_highlight({"finished":true,"layout_first_win":true},true,1)
        .is_empty(),"Online cannot claim solo achievements")
    var near_miss_summary: Label = game.ui.results_layer.find_child("Summary",true,false)
    assert("CLEAN PASSES  2 / 3" in near_miss_summary.text,
        "Successful near misses must become a visible replay goal")
    var report_scroll: ScrollContainer = game.ui.results_layer.find_child(
        "RaceResultsScroll",true,false) as ScrollContainer
    assert(report_scroll != null and report_scroll.is_ancestor_of(near_miss_summary),
        "Long mastery/split result reports must scroll without hiding replay")
    assert(game.ui.result_focus.is_visible_in_tree() and not report_scroll.visible)
    game.ui.result_details_button.pressed.emit()
    assert(report_scroll.is_visible_in_tree() and not game.ui.result_focus.visible)
    assert(game.ui.replay_button_ref.visible,
        "Replay button must stay reachable after a detailed race report")
    var summary: Label = game.ui.results_layer.find_child("Summary",true,false)
    assert("CAREER STARS: 3 / 3" in summary.text, "Persistent stars must be visible")
    assert("TOP 5" in summary.text, "Leaderboard header should match five displayed rows")
    assert(summary.text.contains("38.25s") and not summary.text.contains("Unfinished Rival"))
    assert(game.ui.result_context.text.contains("P2 / %d" % game.MARBLE_COUNT) and
        game.ui.result_overview.text == "43.00s")
    var layout: int = game.built_variation
    game.ui.replay_button_ref.pressed.emit()
    assert(game.built_variation == layout and game.race_state == "COUNTDOWN")
    game.race_time = 15.0
    game.player.eliminated = true
    game._end_race()
    assert("DNF" in game.ui.result_header.text,"DNF must not show medals")
    assert(not game.ui.result_highlight_panel.visible and not game.ui.result_photo_finish.visible,
        "An incomplete result may never inherit a reward or photo finish")
    assert(game.ui.result_next_title.text == "NEXT ATTEMPT" and
        game.ui.result_next_hint.text.contains("between the rails"))
    assert(game.ui.result_context.text.contains("OFF TRACK") and
        game.ui.result_overview.text == "ELAPSED 15.00s" and
        not game.ui.result_context.text.contains("P%d" % game.MARBLE_COUNT))
    assert(game.ui.result_attempt.is_visible_in_tree() and is_zero_approx(game.ui.result_attempt_progress.value) and
        not game.ui.next_layout_button.visible and not game.ui.duel_share_button.visible,
        "An incomplete result never presents an official time, unlock or different layout as the next action")
    game.ui.replay_button_ref.pressed.emit()
    assert(game.built_variation == layout and game.race_state == "COUNTDOWN")
    game.race_time = game.current_timeout()
    game._end_race()
    assert(game.ui.result_context.text.contains("TIME OUT"))
    game.ui.show_race_ui()
    game.race_state = "RACING"
    game.ui.last_seen_rank = game.MARBLE_COUNT
    game.ui.update_hud()
    assert(game.ui.position_feedback != null)
    game.return_to_menu()
    var finishes: int = game.career.finishes
    var initial_track: int = game.selected_track
    var initial_layout: int = game.race_variation
    var legacy := DUEL.make_legacy(0,1,"Grip Tape",[10.0,20.0,30.0],40.0)
    var archived := ConfigFile.new()
    archived.set_value("duel","code",legacy)
    archived.set_value("duel","best_ms",37000)
    assert(archived.save(game.friend_duel_slot.path) == OK)
    game.friend_duel_slot.load_slot()
    var old_file := FileAccess.get_file_as_bytes(game.friend_duel_slot.path)
    # Construct a well-formed but incompatible revision; a corrupt
    # checksum and an incompatible ruleset are different user failures.
    var mismatch := "MR2-001008240017810026860034534FFFFFFFF-F7957"
    assert(DUEL.parse(mismatch).get("compatibility") == DUEL.COMPAT_MISMATCH)
    assert(not game.start_friend_challenge(mismatch) and game.race_state == "MENU")
    assert(FileAccess.get_file_as_bytes(game.friend_duel_slot.path) == old_file)
    assert(game.start_friend_challenge(legacy) and not game.is_comparable_friend_challenge())
    assert(game.selected_track == 0 and game.built_variation == 1 and game.selected_perk == "Grip Tape")
    game.checkpoint_splits.assign([9.0,17.0,24.0])
    game.player.finished = true
    game.player.finish_time = 32.0
    game._end_race()
    assert(game.last_result["duel_legacy"] and not game.last_result["duel_valid_time"])
    assert(game.last_result["duel_time_ms"] == 32000 and game.last_result["duel_target_ms"] == 0)
    assert(not game.last_result["duel_new_best"] and game.friend_duel_slot.best_ms == 37000)
    assert(FileAccess.get_file_as_bytes(game.friend_duel_slot.path) == old_file)
    assert(game.friend_challenge_code().is_empty() and not game.ui.duel_share_button.visible and
        game.career.finishes == finishes and not game.ui.result_trophy_well.visible)
    game.return_to_menu()
    assert(game.selected_track == initial_track and game.race_variation == initial_layout)
    var duel := DUEL.make(0,1,"Grip Tape",[10.0,20.0,30.0],40.0)
    assert(duel.begins_with("MR2-") and DUEL.extract_code(DUEL.invitation(duel,"WOODWORKS")) == duel)
    assert(DUEL.extract_code(legacy + " " + duel).is_empty())
    assert(game.start_friend_challenge(duel) and game.is_comparable_friend_challenge())
    game.checkpoint_splits.assign([10.25,22.0,31.0])
    game.player.finished = true
    game.player.finish_time = 40.0
    game._end_race()
    assert(game.ui.result_header.text == "DUEL  •  TIED" and game.ui.result_overview.text == "40.000s")
    assert(game.ui.result_next_title.text == "TARGET  40.000s" and
        game.ui.result_next_hint.text.contains("sector 2 (+1.750s)"))
    assert(not game.ui.result_map_shortcut.visible and game.ui.duel_share_button.visible and
        game.ui.duel_share_button.text == "SHARE YOUR TIME" and
        not game.ui.results_scroll.visible and game.career.finishes == finishes)
    for frame in range(3):
        await process_frame
    var card: Rect2 = game.ui.results_card.get_global_rect()
    var retry: Rect2 = game.ui.replay_button_ref.get_global_rect()
    var exit: Rect2 = game.ui.results_exit_button.get_global_rect()
    assert(card.encloses(retry) and card.encloses(exit),
        "The duel recap must leave retry and exit within the card")
    assert(not game.ui.result_trophy_well.visible and game.ui.result_trophy_art.texture == null)
    assert(game.friend_duel_slot.remembered_best(legacy) == 37000)
    game.ui.replay_button_ref.pressed.emit()
    game.checkpoint_splits.assign([7.0,17.0])
    game.player.finished = true
    game.player.finish_time = 31.0
    game._end_race()
    assert(not game.last_result["duel_valid_time"] and not game.last_result["duel_new_best"] and
        game.friend_challenge_code().is_empty() and game.friend_duel_slot.best_ms == 40000)
    print("DUEL_REVISION_FLOW_PASS: unversioned practice preserved, incompatible refused, exact target tie and missing split")
    game.career.unlocked = 3
    for biome in range(3):
        game.return_to_menu()
        assert(game.set_track(biome))
        game.set_graphics_quality(1)
        game.start_race("Grip Tape")
        game.checkpoint_splits.assign([10.0,20.0,30.0])
        for faster in range(biome):
            game.racers[faster].finished = true
            game.racers[faster].finish_time = 39.0+faster*0.25
        game.player.finished = true
        game.player.finish_time = 40.0
        game._end_race()
        var recap: CanvasLayer = game.ui
        assert(game.player_rank() == biome+1 and recap.result_trophy_well.visible)
        var code: String = game.friend_challenge_code()
        var matrix := DUEL_QR.encode(code)
        assert(matrix.size() == DUEL_QR.SIDE*DUEL_QR.SIDE,
            "Each real finished race with valid splits yields a plain-text QR")
        assert(recap.result_trophy_art.texture.resource_path == recap.RESULT_TROPHY_IMAGES[biome])
        assert(recap.result_trophy_art.texture.get_image().has_mipmaps())
        assert(recap.result_poster_caption.visible and not recap.result_header.visible)
        assert(recap.result_poster_headline.text == ("VICTORY" if biome == 0 else "PODIUM"))
        assert(recap.result_poster_stars.text == "3 STARS")
        assert(recap.result_trophy_well.mouse_filter == Control.MOUSE_FILTER_IGNORE and
            recap.result_trophy_art.mouse_filter == Control.MOUSE_FILTER_IGNORE)
        for frame in range(3):
            await process_frame
        assert(recap.results_card.get_global_rect().encloses(recap.replay_button_ref.get_global_rect()))
        assert(recap.results_card.get_global_rect().encloses(recap.results_exit_button.get_global_rect()))
        assert(root.get_visible_rect().grow(1.0).encloses(recap.results_exit_button.get_global_rect()),
            "A podium ticket must keep the actual exit inside the viewport")
        assert(recap.result_poster_headline.size.x >= recap.result_poster_headline.get_minimum_size().x,
            "The victory headline must not be squeezed into individual letters")
        recap.result_details_button.pressed.emit()
        for frame in range(5):
            await process_frame
        assert(recap.results_scroll.visible and root.get_visible_rect().grow(1.0).encloses(
            recap.results_exit_button.get_global_rect()))
        recap.result_details_button.pressed.emit()
        for frame in range(5):
            await process_frame
        assert(recap.result_focus.visible and root.get_visible_rect().grow(1.0).encloses(
            recap.replay_button_ref.get_global_rect()))
        game.set_graphics_quality(0)
        recap.show_results(biome+1,game.player.finish_time,game.get_rankings())
        assert(not recap.result_trophy_well.visible and recap.result_trophy_art.texture == null)
        assert(recap.result_header.visible and not recap.result_poster_caption.visible)
        game.set_graphics_quality(1)
        recap.show_results(3-biome,game.player.finish_time,game.get_rankings())
        if biome != 1:
            assert(not recap.result_trophy_well.visible,
                "A place that disagrees with the real ranking cannot show a trophy")
    game.return_to_menu()
    assert(not game.ui.result_trophy_well.visible and game.ui.result_trophy_art.texture == null)
    # Fixed independent matrix from python-qrcode 8.2 (version 2-L, mask 1).
    # This catches a mode/correction/format change before Android export.
    var expected := DUEL_QR.encode("MR1-001009420019010030500040768-6D820")
    var digest := HashingContext.new()
    assert(digest.start(HashingContext.HASH_SHA256) == OK and digest.update(expected) == OK)
    assert(digest.finish().hex_encode() ==
        "46e7deb25a0566a9562b468cb96d1e8594f0ef431ee36ff6be8cf0fbabb64cef")
    assert(DUEL_QR.encode("https://example.invalid").is_empty())
    assert(DUEL_QR.encode("MR1-001009420019010030500040768-00000").is_empty())
    print("DUEL_QR_CARD_PASS: real race codes, reference matrix, invalid tokens refused")
    print("RESULT_TROPHY_PASS: three real podiums, legacy Economy, no duel or mismatched place award")
    print("POLISH_PASS: result grades, 5-racer summary, FX profiles, rank feedback")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(game.career.save_path))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(game.friend_duel_slot.path))
    game.queue_free()
    for i in range(4):
        await process_frame
    quit(0)
