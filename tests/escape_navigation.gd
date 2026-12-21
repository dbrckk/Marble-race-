extends SceneTree
## Escape / ui_cancel follows the Android back navigation path, and a same-frame
## ui_cancel + Android back notification only toggles pause once.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_escape_nav_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui

    hud.show_menu()
    hud.show_backup_dialog()
    assert(hud.backup_layer.visible, "Backup dialog must open")
    _cancel(hud)
    assert(hud.menu_layer.visible and not hud.backup_layer.visible,
        "Escape must close the save/restore dialog")
    await process_frame

    hud.show_skin_shop()
    assert(hud.skin_shop_layer.visible, "Skin shop must open")
    _cancel(hud)
    assert(hud.menu_layer.visible and not hud.skin_shop_layer.visible,
        "Escape must close the skin shop")
    await process_frame

    hud.show_perks()
    assert(hud.perks_layer.visible, "Perks screen must open")
    _cancel(hud)
    assert(hud.menu_layer.visible and not hud.perks_layer.visible,
        "Escape must close the perks screen")
    await process_frame

    stage.set_track(0)
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    stage.race_time = 10.0
    _cancel(hud)
    assert(hud.pause_layer.visible and paused,
        "Escape during a race must open the pause menu")
    await process_frame
    _cancel(hud)
    assert(not hud.pause_layer.visible and not paused,
        "Escape while paused must resume the race")
    await process_frame

    # A single Android back press may emit ui_cancel and the system
    # notification in the same frame: it must pause once, not pause+resume.
    stage.race_state = "RACING"
    _cancel(hud)
    hud.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
    assert(hud.pause_layer.visible and paused,
        "Same-frame ui_cancel + Android back must pause only once")
    await process_frame
    hud.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
    assert(not hud.pause_layer.visible and not paused,
        "Android back on a later frame must resume the race")
    await process_frame

    stage.race_state = "RESULTS"
    hud.results_layer.visible = true
    _cancel(hud)
    assert(hud.menu_layer.visible and not hud.results_layer.visible,
        "Escape from results must return to the main menu")
    await process_frame

    hud.show_menu()
    _cancel(hud)
    assert(hud.menu_layer.visible,
        "Escape on the main menu must not quit the desktop test session")

    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_escape_nav_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("ESCAPE_NAVIGATION_PASS: Escape closes dialogs/perks/shop, pauses and resumes, returns from results, and same-frame Android back is deduplicated")

func _cancel(hud: Node) -> void:
    var event := InputEventAction.new()
    event.action = "ui_cancel"
    event.pressed = true
    hud._unhandled_input(event)
