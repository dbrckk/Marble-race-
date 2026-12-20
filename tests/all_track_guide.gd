extends SceneTree
## The first-race control guide now covers all three circuits: steering and
## boost prompts appear on the first solo finish-less race, the short fork
## choice stays until the entrance is cleared, and the seen flag persists.
const ROUTE = preload("res://scripts/shortcut_route.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_all_track_guide_career.cfg"
    stage.career.unlocked = 3
    stage.career.finishes = 0
    for i in range(stage.career.layout_times.size()):
        stage.career.layout_times[i] = 0.0
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui

    for biome in range(3):
        stage.return_to_menu()
        hud.woodworks_guide_seen = false
        for i in range(3):
            hud.guide_seen_tracks[i] = false
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.start_race("Grip Tape")
        stage.race_state = "RACING"
        stage.player.freeze = false
        stage.race_time = 10.0
        _refresh(stage)
        assert(hud.woodworks_guide_active,
            "First solo race must show the guide on biome %d" % biome)
        assert(hud.woodworks_guide_label.is_visible_in_tree() and
            hud.woodworks_guide_label.text.contains("STEER"),
            "Steering prompt must appear on biome %d" % biome)
        hud.record_woodworks_controls(0.5,false)
        _refresh(stage)
        assert(hud.woodworks_guide_label.text.contains("BOOST"),
            "Boost prompt must follow steering on biome %d" % biome)
        hud.record_woodworks_controls(0.0,true)
        _refresh(stage)
        var z: float = ROUTE.ENTRY_PORTAL_Z - ROUTE.PORTAL_HALF_LENGTH - 0.05
        stage.player.global_position = Vector3(stage.track_center_at(z),
            stage.height_at(z)+0.3,z)
        _refresh(stage)
        assert(not hud.woodworks_guide_active and hud.guide_seen_tracks[biome],
            "Clearing the fork entrance must finish the guide on biome %d" % biome)

    hud.woodworks_guide_seen = false
    stage.career.finishes = 1
    stage.career.layout_times[0] = 42.0
    stage.set_track(0)
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    _refresh(stage)
    assert(not hud.woodworks_guide_active,
        "The guide must never reappear after the first finish")

    print("ALL_TRACK_GUIDE_PASS: first-race steer/boost/fork guide active on Woodworks, Glacier and Forge and retires after a completed layout")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_all_track_guide_career.cfg"))
    quit(0)

func _refresh(game: Node3D) -> void:
    game.ui.locator_sample_time = 1.0 / 30.0
    game.ui.label_timer = 1.0
    game.ui.update_hud()
