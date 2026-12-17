extends SceneTree
## Three genuinely different original soundtrack masters, not the same
## backing OGG slowed down or sped up. Godot natively imports the WAV
## masters as space-efficient QOA, but the loop uses decoded frames.
## All share the 112 BPM drum grid and bounded decoder/voice costs.
const AUDIO = preload("res://scripts/audio.gd")
const NOTE_SR := 22050
const NOTE_BPM := 112
const BARS := 12

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    assert(AUDIO.THEME_SCORES.size() == 3)
    assert(AUDIO.THEME_TITLES.size() == 3)
    var fingerprints: Dictionary = {}
    var max_total_bytes := 0
    for index in range(3):
        var resource: AudioStream = AUDIO.THEME_SCORES[index]
        assert(resource is AudioStreamWAV,
            "Every world needs an original, offline playable PCM score")
        var track := resource as AudioStreamWAV
        assert(track.mix_rate == NOTE_SR and
            track.format in [AudioStreamWAV.FORMAT_QOA,AudioStreamWAV.FORMAT_16_BITS],
            "Godot should import a valid, offline original WAV/QOA master")
        assert(absf(track.get_length()-float(BARS*4)*60.0/float(NOTE_BPM)) < 0.02,
            "Twelve original bars must align with the adaptive 112 BPM rhythm")
        assert(track.data.size() > 100000 and track.data.size() < 1200000,
            "Compact WAV/QOA score must remain in the mobile memory budget")
        max_total_bytes += track.data.size()
        var fingerprint: int = 0
        for pos in range(0,track.data.size(),101):
            fingerprint = posmod(fingerprint*31+int(track.data[pos]),1000000007)
        assert(not fingerprints.has(fingerprint),
            "The same audio master must never be reused across biomes")
        fingerprints[fingerprint] = true
    assert(max_total_bytes < 3500000,"Three offline soundtracks should cost under 3.5 MB of imported data")

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_original_music_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    assert(stage.audio.channels.size() == 10 and
        stage.audio.spatial_channels.size() == 7,
        "New soundtracks must reuse the original fixed SFX pools")
    for index in range(3):
        assert(stage.set_track(index))
        var player: AudioStreamPlayer = stage.audio.music
        var score: AudioStreamWAV = AUDIO.THEME_SCORES[index]
        assert(stage.audio.track_theme == index and player.stream == score)
        assert(stage.audio.rolling.stream == AUDIO.ROAD_ROLLS[index] and
            stage.audio.mechanism.stream == AUDIO.MECHANISM_LOOPS[index],
            "Main roadway and nearby mechanism must use this biome's own original Foley")
        assert(score.loop_mode == AudioStreamWAV.LOOP_FORWARD and
            score.loop_begin == 0 and
            score.loop_end == int(round(score.get_length()*score.mix_rate)),
            "Seamless original score loop must play to the true sample boundary")
        assert(is_equal_approx(player.pitch_scale,1.0) and
            is_equal_approx(stage.audio.percussion.pitch_scale,1.0),
            "Both independently composed melodies and their drum stems must be in sync")
        if index > 0:
            assert(stage.audio.music_fade < 0.01 and
                stage.audio.music_previous.stream == AUDIO.THEME_SCORES[index-1],
                "Track selection must preserve the old score until a clean crossfade")
        stage.audio._process(0.48)
        assert(stage.audio.music_fade > 0.5,
            "A low-overhead equal-power crossfade must progress")
        stage.audio._process(0.48)
        assert(stage.audio.music_fade == 1.0 and
            not stage.audio.music_previous.playing,
            "A finished transition cannot leave redundant audio voices playing")
        stage.start_race("Grip Tape")
        assert(stage.audio.race_active and
            stage.audio.music.stream == score,
            "The race uses its own world score rather than the shared menu loop")
        assert(stage.racers.size() == stage.MARBLE_COUNT)
        # Reuse the measured-speed envelope, without playing extra voices.
        stage.audio.enabled = true
        stage.audio._sample_acceleration(8.0,0.10)
        stage.audio._sample_acceleration(9.2,0.10)
        assert(stage.audio.acceleration_mix > 0.3,
            "Genuine acceleration must excite the wind envelope")
        stage.audio._sample_acceleration(25.0,0.10)
        assert(is_zero_approx(stage.audio.acceleration_mix),
            "A discontinuous snapshot cannot produce a false speed surge")
        stage.audio._sample_acceleration(NAN,0.10)
        assert(stage.audio.previous_drive_speed < 0.0)
        stage.return_to_menu()
        assert(not stage.audio.race_active,
            "Rematches and menus must reset only audio energy, not track identity")
    _verify_audio_levels(stage)
    stage.queue_free()
    for n in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://qa_original_music_career.cfg"))
    print("BIOME_SCORES_PASS: three original 12-bar masters, 112 BPM alignment, native QOA, decoded-frame looping, crossfades and 30 marbles")
    quit(0)

func _verify_audio_levels(stage: Node3D) -> void:
    var settings_path := "user://marble_settings.cfg"
    var initial := FileAccess.get_file_as_bytes(settings_path)
    var existed := FileAccess.file_exists(settings_path)
    var sound: Node3D = stage.audio
    var hud: CanvasLayer = stage.ui
    var sound_button: Button = hud.find_child("SoundPreference",true,false)
    assert(is_instance_valid(sound_button))
    sound_button.pressed.emit()
    assert(hud.audio_settings_dialog.visible)
    var music_index := AudioServer.get_bus_index(AUDIO.MUSIC_BUS)
    var effects_index := AudioServer.get_bus_index(AUDIO.EFFECTS_BUS)
    assert(music_index > 0 and effects_index > 0 and music_index != effects_index)
    assert(sound.music.bus == AUDIO.MUSIC_BUS and sound.music_previous.bus == AUDIO.MUSIC_BUS and
        sound.percussion.bus == AUDIO.MUSIC_BUS)
    assert(sound.rolling.bus == AUDIO.EFFECTS_BUS and sound.channels[0].bus == AUDIO.EFFECTS_BUS and
        sound.spatial_channels[0].bus == AUDIO.EFFECTS_BUS)
    hud.audio_music_slider.value = 0
    hud.audio_effects_slider.value = 55
    assert(AudioServer.is_bus_mute(music_index) and not AudioServer.is_bus_mute(effects_index))
    assert(is_equal_approx(AudioServer.get_bus_volume_db(effects_index),linear_to_db(0.55)))
    hud.audio_master_button.pressed.emit()
    assert(AudioServer.is_bus_mute(music_index) and AudioServer.is_bus_mute(effects_index))
    hud.audio_master_button.pressed.emit()
    assert(AudioServer.is_bus_mute(music_index) and not AudioServer.is_bus_mute(effects_index))
    hud._system_back()
    assert(not hud.audio_settings_dialog.visible)
    var check := ConfigFile.new()
    assert(check.load(settings_path) == OK and
        int(check.get_value("audio","music_percent",-1)) == 0 and
        int(check.get_value("audio","effects_percent",-1)) == 55)
    if existed:
        var file := FileAccess.open(settings_path,FileAccess.WRITE)
        file.store_buffer(initial)
        file.close()
    else:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
    print("AUDIO_MIX_CONTROLS_PASS: real menu dialog, independent buses, hard master mute, Back and persisted mix")
