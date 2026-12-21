extends SceneTree
## Android back button: close dialogs/menus, pause and resume a race, return
## to the main menu from results, and never quit on desktop test runs.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_back_nav_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui

    hud.show_menu()
    assert(hud.menu_layer.visible, "Menu must be the starting screen")
    hud.show_backup_dialog()
    assert(hud.backup_layer.visible, "Backup dialog must open")
    _back(hud)
    assert(hud.menu_layer.visible and not hud.backup_layer.visible,
        "Back must close the save/restore dialog and return to the menu")
    await process_frame

    hud.show_skin_shop()
    assert(hud.skin_shop_layer.visible, "Skin shop must open")
    _back(hud)
    assert(hud.menu_layer.visible and not hud.skin_shop_layer.visible,
        "Back must close the skin shop and return to the menu")
    await process_frame

    hud.show_perks()
    assert(hud.perks_layer.visible, "Perks screen must open")
    _back(hud)
    assert(hud.menu_layer.visible and not hud.perks_layer.visible,
        "Back must close the perks screen and return to the menu")
    await process_frame

    stage.set_track(0)
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    stage.race_time = 10.0
    _back(hud)
    assert(hud.pause_layer.visible and paused,
        "Back during a race must open the pause menu")
    await process_frame
    _back(hud)
    assert(not hud.pause_layer.visible and not paused,
        "Back while paused must resume the race")
    await process_frame

    stage.race_state = "RESULTS"
    hud.results_layer.visible = true
    _back(hud)
    assert(hud.menu_layer.visible and not hud.results_layer.visible,
        "Back from results must return to the main menu")
    await process_frame

    hud.show_menu()
    _back(hud)
    assert(hud.menu_layer.visible,
        "Back on the main menu must not quit the desktop test session")

    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_back_nav_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("BACK_NAVIGATION_PASS: dialogs, perks, shop, race pause/resume, results and menu handle Android back")

func _back(hud: Node) -> void:
    hud.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
