extends SceneTree
## Audio mix guard: with the loop stems mastered around -16..-19 LUFS, the
## shared mixer trims must keep the background bed (world score, wind,
## rolling, drum stem) audible beside the one-shot effects in a race, while
## the saved mute still silences the music. Guards the historical defect
## where those stems played 20-40 dB below full scale, leaving only impacts.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://test_audio_mix_career.cfg"
    stage.set_process(false)
    stage.set_physics_process(false)
    var sound = stage.audio
    assert(sound.MUSIC_TRIM_DB >= 12.0 and sound.AIR_TRIM_DB >= 12.0 and
        sound.ROLL_TRIM_DB >= 8.0 and sound.PERC_TRIM_DB >= 8.0,
        "Loop stems are mastered around -16..-19 LUFS, so the mixer must lift them into phone range")
    sound.enabled = true

    # Menu score settles inside an audible window after its fade completes.
    sound.menu_music()
    for frame in range(40):
        sound._process(0.10)
    assert(sound.music.volume_db > -26.0 and sound.music.volume_db < 0.01,
        "Menu score must be audible, not 30 dB below full scale (got %.1f dB)" % sound.music.volume_db)

    # Race: rolling fast with the player en route keeps every background layer
    # present instead of buried under the impact pool.
    stage.set_track(0)
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    sound.begin_race()
    stage.player.global_position = Vector3(0.0,stage.height_at(-6.0)+0.45,-6.0)
    stage.player.linear_velocity = Vector3(0,0,-18)
    for frame in range(45):
        sound._process(0.10)
    assert(sound.music.volume_db > -24.0, "World score must stay audible under effects (got %.1f dB)" % sound.music.volume_db)
    assert(sound.air.volume_db > -32.0 and sound.air.volume_db <= 0.0,
        "High-speed wind bed must be audible without clipping past the mastered ceiling (got %.1f dB)" % sound.air.volume_db)
    assert(sound.rolling.volume_db > -30.0, "Rolling loop must be audible at speed (got %.1f dB)" % sound.rolling.volume_db)
    assert(sound.percussion.volume_db > -34.0, "Adaptive drum stem must support the score at speed (got %.1f dB)" % sound.percussion.volume_db)

    # A saved mute still silences both music players even after the trim lift.
    sound.enabled = false
    sound._process(0.10)
    assert(sound.music.volume_db <= -80.0 and sound.music_previous.volume_db <= -80.0,
        "Persisted mute must silence the soundtrack at every mix level")
    sound.enabled = true
    sound._process(0.10)
    print("AUDIO_MIX_PASS: mastered stems, shared trims, audible bed and mute guard")
    stage.queue_free()
    await process_frame
    quit(0)
