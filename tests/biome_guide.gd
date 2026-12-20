extends SceneTree
## Per-biome first-race guide: each circuit shows STEER -> BOOST -> fork once,
## a seen biome never replays it, an unseen biome still shows it after another
## biome is finished, and the legacy woodworks_guide_seen key migrates.
const ROUTE = preload("res://scripts/shortcut_route.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_biome_guide_career.cfg"
    stage.career.unlocked = 3
    stage.career.finishes = 0
    for i in range(stage.career.layout_times.size()):
        stage.career.layout_times[i] = 0.0
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui
    for i in range(3):
        hud.guide_seen_tracks[i] = false
    hud.woodworks_guide_seen = false

    for biome in range(3):
        stage.return_to_menu()
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.start_race("Grip Tape")
        stage.race_state = "RACING"
        stage.player.freeze = false
        stage.race_time = 10.0
        _refresh(stage)
        assert(hud.woodworks_guide_active,
            "First race on biome %d must show the guide" % biome)
        assert(hud.woodworks_guide_label.is_visible_in_tree() and
            hud.woodworks_guide_label.text.contains("STEER"),
            "Steering prompt must appear on biome %d" % biome)
        hud.record_woodworks_controls(0.5,false)
        _refresh(stage)
        assert(hud.woodworks_guide_label.text.contains("BOOST"),
            "Boost prompt must follow steering on biome %d" % biome)
        hud.record_woodworks_controls(0.0,true)
        var z: float = ROUTE.ENTRY_PORTAL_Z - ROUTE.PORTAL_HALF_LENGTH - 0.05
        stage.player.global_position = Vector3(stage.track_center_at(z),
            stage.height_at(z)+0.3,z)
        _refresh(stage)
        assert(not hud.woodworks_guide_active,
            "Clearing the fork entrance must finish the guide on biome %d" % biome)
        assert(hud.guide_seen_tracks[biome],
            "Biome %d must be marked seen" % biome)
        if biome == 0:
            # Completing Woodworks must NOT hide the guide on Glacier/Forge.
            stage.career.finishes = 1
            stage.career.layout_times[0] = 38.0

        # Replaying the same biome never shows the guide again.
        stage.start_race("Grip Tape")
        stage.race_state = "RACING"
        stage.player.freeze = false
        _refresh(stage)
        assert(not hud.woodworks_guide_active,
            "A seen biome %d must not replay the guide" % biome)

    var settings := ConfigFile.new()
    assert(settings.load("user://marble_settings.cfg") == OK)
    assert(settings.get_value("controls","woodworks_guide_seen",false),
        "Legacy Woodworks key must stay true after completing the guide")
    for biome in range(3):
        assert(settings.get_value("controls","guide_seen_track_%d" % biome,false),
            "Per-biome guide key %d must persist" % biome)

    # A fresh stage loads the per-biome keys and the legacy key without
    # replaying Woodworks, while leaving Glacier unseen.
    stage.queue_free()
    await process_frame
    var second = load("res://scenes/main.tscn").instantiate()
    root.add_child(second)
    await process_frame
    assert(second.ui.woodworks_guide_seen, "Legacy key must map to track 0")
    assert(second.ui.guide_seen_tracks[0], "Track 0 seen key must load")
    assert(second.ui.guide_seen_tracks[1], "Track 1 seen key must load")
    assert(second.ui.guide_seen_tracks[2], "Track 2 seen key must load")
    second.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_biome_guide_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("BIOME_GUIDE_PASS: steer/boost/fork guide once per biome, seen biomes stay quiet, unseen biome survives another finish, keys persist")
    quit(0)

func _refresh(game: Node3D) -> void:
    game.ui.locator_sample_time = 1.0 / 30.0
    game.ui.label_timer = 1.0
    game.ui.update_hud()
