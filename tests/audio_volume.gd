extends SceneTree
## Master volume preference: default NORMAL leaves the bus untouched, the
## menu cycles LOW -> NORMAL -> HIGH, saves audio/volume_index, and a fresh
## stage reloads the saved level and label.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_audio_volume_career.cfg"
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui
    var audio = stage.audio
    var master := AudioServer.get_bus_index("Master")
    assert(master >= 0, "Master bus must exist")
    assert(audio.volume_index == 1,
        "Fresh settings must default to NORMAL volume")
    assert(is_instance_valid(hud.volume_button),
        "Menu must expose a volume preference")
    assert(hud.volume_button.text == "VOLUME: NORMAL",
        "Menu volume label must start at NORMAL")
    assert(absf(AudioServer.get_bus_volume_db(master)) < 0.01,
        "Default NORMAL must leave the Master bus at 0 dB")

    hud.volume_button.pressed.emit()
    assert(audio.volume_index == 2 and hud.volume_button.text == "VOLUME: HIGH",
        "First press must cycle NORMAL -> HIGH and update the label")
    assert(absf(AudioServer.get_bus_volume_db(master) - 2.0) < 0.01,
        "HIGH must set Master to +2 dB")
    var cfg := ConfigFile.new()
    assert(cfg.load("user://marble_settings.cfg") == OK)
    assert(int(cfg.get_value("audio","volume_index",-1)) == 2,
        "HIGH must persist audio/volume_index=2")

    hud.volume_button.pressed.emit()
    assert(audio.volume_index == 0 and hud.volume_button.text == "VOLUME: LOW",
        "Second press must cycle HIGH -> LOW and update the label")
    assert(absf(AudioServer.get_bus_volume_db(master) + 8.0) < 0.01,
        "LOW must set Master to -8 dB")

    hud.volume_button.pressed.emit()
    assert(audio.volume_index == 1 and hud.volume_button.text == "VOLUME: NORMAL",
        "Third press must cycle LOW -> NORMAL")
    hud.volume_button.pressed.emit()
    assert(audio.volume_index == 2, "Fourth press must leave HIGH selected")

    # A fresh scene loads the persisted HIGH preference and shows it.
    stage.queue_free()
    await process_frame
    var second = load("res://scenes/main.tscn").instantiate()
    root.add_child(second)
    await process_frame
    assert(second.audio.volume_index == 2,
        "Saved audio/volume_index=2 must load on a new scene")
    assert(second.ui.volume_button.text == "VOLUME: HIGH",
        "Reloaded volume label must match the saved level")
    assert(absf(AudioServer.get_bus_volume_db(master) - 2.0) < 0.01,
        "Reloaded HIGH must reapply +2 dB to Master")
    second.queue_free()
    for i in range(3):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_audio_volume_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("AUDIO_VOLUME_PASS: NORMAL default at 0 dB, LOW/HIGH cycle, Master bus and label update immediately, audio/volume_index persists and reloads")
