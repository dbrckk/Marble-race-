extends SceneTree
## Results hero: rank medallion, star row and hero note add a clear reward
## hierarchy without moving the Summary label, its scroll container or any
## action button; Economy shows the finished result immediately.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_results_hero_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    stage.start_race("Grip Tape")
    stage.racers[0].finished = true
    stage.racers[0].finish_time = 38.25
    stage.last_result = {"finished": true, "stars": 3, "record": false}
    stage.ui.show_results(2, 43.0, stage.get_rankings())
    assert(stage.ui.results_layer.visible)
    var medal: PanelContainer = stage.ui.results_layer.find_child("ResultMedal", true, false) as PanelContainer
    var medal_label: Label = stage.ui.results_layer.find_child("ResultMedalLabel", true, false) as Label
    var medal_caption: Label = stage.ui.results_layer.find_child("ResultMedalCaption", true, false) as Label
    var stars: Label = stage.ui.results_layer.find_child("ResultStars", true, false) as Label
    var note: Label = stage.ui.results_layer.find_child("ResultHeroNote", true, false) as Label
    assert(medal != null and medal.is_visible_in_tree(),
        "The results medal must exist above the summary")
    assert(medal_label != null and medal_label.text == "02",
        "Podium rank must appear in the medallion")
    assert(medal_caption != null and medal_caption.text == "PLACE")
    assert(stars != null and stars.text == "★★★",
        "A podium finish must show three filled stars")
    assert(note != null and note.text == "PODIUM FINISH")

    # Existing report contracts stay intact.
    var summary: Label = stage.ui.results_layer.find_child("Summary", true, false) as Label
    var scroll: ScrollContainer = stage.ui.results_layer.find_child(
        "RaceResultsScroll", true, false) as ScrollContainer
    assert(summary != null and scroll != null and summary.get_parent() == scroll,
        "Summary must remain a direct child of the results scroll")
    assert(stage.ui.replay_button_ref.visible, "Replay must stay reachable")

    # Victory, then DNF variants.
    stage.last_result = {"finished": true, "stars": 3, "record": false}
    stage.ui.show_results(1, 41.0, stage.get_rankings())
    assert(medal_label.text == "01" and note.text == "VICTORY")
    stage.last_result = {"finished": false, "outcome": "OFF TRACK"}
    stage.ui.show_results(0, 0.0, stage.get_rankings())
    assert(medal_label.text == "DNF", "DNF must replace the numeric rank")
    assert(medal_caption.text == "STATUS")
    assert(stars.text == "", "DNF must not show performance stars")
    assert(note.text == "OFF TRACK")

    # Economy: result is readable immediately, without a reveal alpha.
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    stage.last_result = {"finished": true, "stars": 3, "record": false}
    stage.ui.show_results(3, 50.0, stage.get_rankings())
    assert(medal.modulate == Color.WHITE and stars.modulate == Color.WHITE and
        note.modulate == Color.WHITE, "Economy must show the hero immediately")

    print("RESULTS_HERO_PASS: rank medallion, star row and hero note layer over the results while preserving summary/scroll/buttons")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_results_hero_career.cfg"))
    quit(0)
