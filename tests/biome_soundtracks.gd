extends SceneTree
## Three genuinely different original soundtrack scores, orchestrated with
## the GeneralUser GS soundfont (Ogg Vorbis, 44.1 kHz stereo) — not the same
## backing OGG slowed down or sped up. Every score is a sample-exact 24-bar
## 112 BPM loop rendered by tools/render_orchestral_soundtracks.py, so the
## adaptive percussion stem stays in phase.
const AUDIO = preload("res://scripts/audio.gd")
const NOTE_BPM := 112
const BARS := 24
const LOOP_SECONDS := 24.0 * 4.0 * 60.0 / 112.0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    assert(AUDIO.THEME_SCORES.size() == 3)
    assert(AUDIO.THEME_TITLES.size() == 3)
    var fingerprints: Dictionary = {}
    var max_total_bytes := 0
    for index in range(3):
        var resource: AudioStream = AUDIO.THEME_SCORES[index]
        assert(resource is AudioStreamOggVorbis,
            "Every world needs an orchestrated, streamed Ogg Vorbis score")
        var track := resource as AudioStreamOggVorbis
        # The import default may be loop=false on a fresh CI checkout; the
        # mixer sets loop=true at setup, asserted on the shared resource below.
        assert(absf(track.get_length()-LOOP_SECONDS) < 0.06,
            "Twenty-four orchestrated bars must align with the adaptive 112 BPM rhythm (got %.3f s)" % track.get_length())
        var bytes := FileAccess.get_file_as_bytes(track.resource_path)
        assert(bytes.size() > 500000 and bytes.size() < 1500000,
            "Compact stereo Vorbis score must stay inside the mobile size budget (%d B)" % bytes.size())
        max_total_bytes += bytes.size()
        var fingerprint: int = 0
        for pos in range(0,bytes.size(),101):
            fingerprint = posmod(fingerprint*31+int(bytes[pos]),1000000007)
        assert(not fingerprints.has(fingerprint),
            "The same audio master must never be reused across biomes")
        fingerprints[fingerprint] = true
    assert(max_total_bytes < 4000000,"Three orchestral Ogg scores should cost under 4 MB on disk")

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
        var score: AudioStreamOggVorbis = AUDIO.THEME_SCORES[index]
        assert(stage.audio.track_theme == index and player.stream == score)
        assert(score.loop and absf(score.get_length()-LOOP_SECONDS) < 0.06,
            "The mixer must arm the full-stream loop on every orchestral score")
        assert(is_equal_approx(player.pitch_scale,1.0) and
            is_equal_approx(stage.audio.percussion.pitch_scale,1.0),
            "Both orchestrated melodies and their drum stems must be in sync")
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
    stage.queue_free()
    for n in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://qa_original_music_career.cfg"))
    print("BIOME_SCORES_PASS: three orchestrated 24-bar Ogg scores, 112 BPM alignment, stream looping, crossfades and 30 marbles")
    quit(0)
