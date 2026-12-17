extends SceneTree
## Race feel regression: pure camera math, real scene, audio contacts and HUD.
const RaceFeedback = preload("res://scripts/race_feedback.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var ground := StaticBody3D.new()
    ground.name = "StaticBody3D"
    var wall := StaticBody3D.new()
    wall.name = "AntiEdgeBaffle_Test"
    var peg := StaticBody3D.new()
    peg.name = "ToyPeg"
    var hammer := AnimatableBody3D.new()
    hammer.name = "SwingHammer_Test"
    var opponent := RigidBody3D.new()
    opponent.linear_velocity = Vector3(0.0,0.0,-12.0)
    assert(RaceFeedback.collision_kind(ground) == "surface")
    assert(RaceFeedback.collision_kind(wall) == "bumper")
    assert(RaceFeedback.collision_kind(peg) == "bumper")
    var vane := StaticBody3D.new()
    vane.name = "AngledReboundVane_13"
    assert(RaceFeedback.collision_kind(vane) == "bumper")
    vane.free()
    assert(RaceFeedback.impact_axis(Vector3(2,0,0)) == Vector3.RIGHT)
    assert(RaceFeedback.impact_axis(Vector3(-2,0,0)) == Vector3.LEFT)
    assert(RaceFeedback.impact_axis(Vector3(NAN,0,0)) == Vector3.ZERO)
    var surge := RaceFeedback.pickup_lens_surge(4,0.38,1.0,0.0,0.0)
    assert(surge > 1.0 and surge <= 1.65)
    assert(RaceFeedback.pickup_lens_surge(4,0.38,1.0,1.0,0.0) < surge*0.25)
    assert(RaceFeedback.pickup_lens_surge(4,0.38,1.0,0.0,1.0) == 0.0)
    assert(RaceFeedback.pickup_lens_surge(5,0.38,1.0,0.0,0.0) == 0.0)
    assert(RaceFeedback.pickup_lens_surge(0,0.0,1.0,0.0,0.0) == 0.0)
    assert(RaceFeedback.collision_kind(hammer) == "mechanism")
    assert(RaceFeedback.collision_kind(opponent) == "glass")
    var roll := Vector3(0.0,-0.3,-18.0)
    assert(RaceFeedback.impact_intensity(roll,ground) == 0.0,
        "Rolling at speed should not trigger a heavy floor impact")
    assert(RaceFeedback.impact_intensity(Vector3(0,-12,-7),ground) > 0.5,
        "A hard downward landing needs a thump")
    assert(RaceFeedback.impact_intensity(Vector3(0,0,-12),opponent) == 0.0,
        "Racers travelling together should not sound like a hard crash")
    assert(RaceFeedback.impact_intensity(Vector3(0,0,10),opponent) > 0.8,
        "Head-on marble collision needs stronger feedback")
    assert(RaceFeedback.impact_intensity(roll,peg) > 0.7)
    assert(RaceFeedback.impact_intensity(roll,hammer) > 0.7)
    # Banked racing-line perception must remain optical only: no forced
    # marble rotation and no motion in overhead/alternate camera modes.
    assert(RaceFeedback.camera_roll(0.0,0.0,2.0,0) == 0.0)
    assert(RaceFeedback.camera_roll(8.0,19.0,2.4,0) < 0.0)
    assert(RaceFeedback.camera_roll(-8.0,19.0,-2.4,0) > 0.0)
    assert(absf(RaceFeedback.camera_roll(100.0,40.0,12.0,0)) <=
        RaceFeedback.CAMERA_ROLL_LIMIT,
        "Camera-only bank must stay below 2.6 degrees")
    assert(RaceFeedback.camera_roll(8.0,19.0,2.4,1) == 0.0 and
        RaceFeedback.camera_roll(8.0,19.0,2.4,2) == 0.0,
        "Overhead and manual alternate cameras cannot inherit chase roll")
    assert(RaceFeedback.camera_roll(NAN,19.0,2.4,0) == 0.0,
        "Invalid movement readings cannot tilt the Android camera")
    assert(RaceFeedback.feedback_interval(0.9) < RaceFeedback.feedback_interval(0.1))
    assert(RaceFeedback.smooth_factor(0.0,5.0) == 0.0)
    assert(RaceFeedback.smooth_factor(NAN,5.0) == 0.0)
    assert(RaceFeedback.smooth_factor(0.016,-5.0) == 0.0)
    var lens: float = RaceFeedback.speed_lens_target(18.5,18.0,0.03,0.9,1.0,0.0,0.0)
    assert(lens > 1.0 and lens <= 1.8,"Actual acceleration earns a bounded optical accent")
    assert(RaceFeedback.speed_lens_target(18.5,18.0,0.03,0.9,1.0,1.0,0.0) == 0.0)
    assert(RaceFeedback.speed_lens_target(18.5,18.0,0.03,0.9,1.0,0.0,1.0) == 0.0)
    assert(RaceFeedback.speed_lens_target(24.0,0.0,0.016,0.0,1.0,0.0,0.0) == 0.0,
        "An abrupt recovery sample cannot create a fake speed surge")
    assert(RaceFeedback.smooth_factor(1.0,5.0) < 1.0)
    assert(absf(
        (1.0-pow(1.0-RaceFeedback.smooth_factor(1.0/60.0,5.0),60.0))-
        (1.0-pow(1.0-RaceFeedback.smooth_factor(1.0/30.0,5.0),30.0))
    ) < 0.001,"Camera damping must be frame-rate independent")
    # At race pace, the camera must reveal a gate earlier than at slow
    # speed. The horizon is bounded and invalid network/physics readings
    # cannot produce NaN camera transforms.
    assert(RaceFeedback.hazard_preview_weight(24.0,24.0) > 0.0)
    assert(RaceFeedback.hazard_preview_weight(24.0,4.0) == 0.0)
    assert(RaceFeedback.hazard_preview_weight(12.0,18.0) >
        RaceFeedback.hazard_preview_weight(24.0,18.0))
    assert(RaceFeedback.hazard_preview_weight(100.0,24.0) == 0.0)
    assert(RaceFeedback.hazard_preview_weight(-1.0,24.0) == 0.0)
    assert(RaceFeedback.hazard_preview_weight(12.0,NAN) == 0.0)
    assert(RaceFeedback.hazard_preview_weight(NAN,24.0) == 0.0)
    var fast_preview: Dictionary = RaceFeedback.camera_pose(
        Vector3(0,2,-50),Vector3(0,0,-24),0.0,0,false,24.0)
    var slow_preview: Dictionary = RaceFeedback.camera_pose(
        Vector3(0,2,-50),Vector3(0,0,-4),0.0,0,false,24.0)
    assert(float(fast_preview["risk"]) > float(slow_preview["risk"]))
    assert((fast_preview["position"] as Vector3).y >
        (RaceFeedback.camera_pose(
            Vector3(0,2,-50),Vector3(0,0,-24),0.0,0,false,-1.0
        )["position"] as Vector3).y)
    for mode in range(3):
        var idle: Dictionary = RaceFeedback.camera_pose(
            Vector3(0,2,-60),Vector3.ZERO,0.0,mode,false,-1.0)
        var fast: Dictionary = RaceFeedback.camera_pose(
            Vector3(0,2,-60),Vector3(7,0,-22),2.0,mode,true,9.0)
        assert((fast["position"] as Vector3).z > -60.0,
            "Camera always follows behind downhill direction")
        assert(float(fast["fov"]) <= RaceFeedback.FOV_MAX)
        assert(float(idle["fov"]) >= RaceFeedback.FOV_MIN)
        assert(float(fast["fov"]) > float(idle["fov"]),
            "Boosting at speed must convey motion without extreme fish-eye")
        assert(is_finite((fast["focus"] as Vector3).length()))
        if mode == 0:
            assert((fast["position"] as Vector3).y >
                (idle["position"] as Vector3).y,
                "Chase camera should lift over a nearby physical hazard")
    # The new 3D route has hills tall enough to obscure the traditional
    # flat-course lookahead. Preserve the original sightline on descents,
    # but lift it above a real crest without changing racing physics.
    var low := Vector3(2.0,-2.0,-76.0)
    var safe: Vector3 = RaceFeedback.terrain_safe_focus(low,1.45)
    assert(absf(safe.y-(1.45+RaceFeedback.TERRAIN_LOOK_CLEARANCE)) < 0.001,
        "The camera must aim above a physical hill")
    var naturally_high := Vector3(2.0,8.0,-76.0)
    assert(RaceFeedback.terrain_safe_focus(naturally_high,1.45) ==
        naturally_high,"Do not over-raise an already safe focus")
    var camera_low := Vector3(-1.0,0.5,-72.0)
    assert(RaceFeedback.terrain_safe_camera(camera_low,2.1).y >=
        2.1+RaceFeedback.CAMERA_GROUND_CLEARANCE-0.001,
        "Camera may not sink into a hill behind the player")
    assert(RaceFeedback.terrain_safe_camera(naturally_high,1.45) ==
        naturally_high,"Keep high camera poses stable")
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    stage.player.linear_velocity = roll
    stage.feedback_cooldown = 0.0
    stage.camera_shake = 0.0
    stage._camera_bump(ground)
    assert(stage.camera_shake == 0.0 and stage.feedback_cooldown == 0.0,
        "Sliding on wood must not shake the chase camera")
    stage._camera_bump(wall)
    assert(stage.camera_shake > 0.0 and stage.camera_shake <= 0.14,
        "Real wall impacts should be visible, capped and short")
    assert(stage.feedback_cooldown > 0.0)
    stage.feedback_cooldown = 0.0
    stage.audio.collision_delay = 0.0
    stage.audio._on_marble_collision(ground)
    assert(stage.audio.collision_delay == 0.0,
        "Surface rolling must use the looping roll track, not impact Foley")
    stage.audio._on_marble_collision(hammer)
    assert(stage.audio.collision_delay > 0.0,
        "Kinetic obstacles need spatially located impact Foley")
    if not _verify_race_mix(stage,opponent,hammer):
        quit(1)
        return
    if not _verify_drive_transition(stage):
        quit(1)
        return
    var feedback: Node3D = stage.audio
    var motor_a := Node3D.new()
    var motor_b := Node3D.new()
    stage.add_child(motor_a)
    stage.add_child(motor_b)
    var motor_origin: Vector3 = stage.player.global_position
    motor_a.global_position = motor_origin+Vector3(0,0,-10)
    motor_b.global_position = motor_origin+Vector3(0,0,-9)
    motor_a.set_meta("motion_kind","hammer")
    motor_a.set_meta("speed",1.1)
    motor_b.set_meta("motion_kind","spinner")
    motor_b.set_meta("spin_speed",-1.1)
    var motors: Array[Node3D] = [motor_a,motor_b]
    var original_motors: Array[Node3D] = feedback.moving_props.duplicate()
    assert(feedback.mechanism_source_for(motor_origin,motors,null) == motor_b)
    assert(feedback.mechanism_source_for(motor_origin,motors,motor_a) == motor_a,
        "An almost equidistant motor must not steal the active spatial source")
    assert(feedback.mechanism_pitch(motor_a,0) < feedback.mechanism_pitch(motor_b,0))
    assert(feedback.mechanism_source_for(Vector3.INF,motors,null) == null)
    assert(feedback.mechanism_cost(motor_origin,motor_origin+Vector3(0,0,-8)) <
        feedback.mechanism_cost(motor_origin,motor_origin+Vector3(0,0,8)))
    assert(feedback.mechanism_cost(motor_origin,motor_origin+Vector3(0,0,-28)) == INF)
    feedback.bind_mechanisms(motors)
    feedback._update_mechanism_sound()
    for frame in range(12):
        feedback._mix_mechanism_sound(0.05)
    assert(feedback.mechanism_source == motor_b)
    assert(feedback.mechanism.global_position.is_equal_approx(motor_b.global_position))
    motor_b.global_position = motor_origin+Vector3(0,0,-45)
    feedback._update_mechanism_sound()
    feedback._mix_mechanism_sound(0.016)
    assert(feedback.mechanism_source == motor_b and feedback.mechanism_pending == motor_a,
        "An audible motor must fade before the emitter moves")
    for frame in range(12):
        feedback._mix_mechanism_sound(0.05)
    assert(feedback.mechanism_source == motor_a)
    assert(feedback.mechanism.global_position.is_equal_approx(motor_a.global_position))
    var previous_duck: float = feedback.hazard_duck
    var before_warning: float = feedback.mechanism.volume_db
    feedback.hazard_duck = previous_duck+6.0
    feedback._mix_mechanism_sound(0.2)
    assert(feedback.mechanism.volume_db < before_warning)
    feedback.hazard_duck = previous_duck
    motor_a.global_position = motor_origin+Vector3(0,0,-46)
    feedback._update_mechanism_sound()
    for frame in range(12):
        feedback._mix_mechanism_sound(0.05)
    assert(feedback.mechanism_source == null and feedback.mechanism_target_db == -80.0)
    assert(not feedback.mechanism.playing)
    feedback.bind_mechanisms(original_motors)
    assert(feedback.mechanism_pending == null and feedback.mechanism.volume_db == -80.0)
    motor_a.free()
    motor_b.free()
    var old_enabled: bool = feedback.enabled
    var old_haptics: bool = feedback.haptics_enabled
    var old_active: bool = feedback.race_active
    feedback.enabled = true
    feedback.haptics_enabled = true
    feedback.race_active = true
    feedback.haptic_cooldown = 0.0
    var pulses: int = feedback.haptic_events
    assert(feedback.impact_pulse_ms(NAN) == 0 and feedback.impact_pulse_ms(0.35) == 0)
    assert(feedback.impact_pulse_ms(0.55) < feedback.impact_pulse_ms(0.95))
    feedback._collision_haptics(0.95)
    assert(feedback.haptic_events == pulses+1)
    feedback._collision_haptics(1.0)
    assert(feedback.haptic_events == pulses+1,"One shared cooldown prevents vibration spam")
    feedback.haptic_cooldown = 0.0
    feedback.haptics_enabled = false
    feedback._collision_haptics(1.0)
    assert(feedback.haptic_events == pulses+1)
    feedback.haptics_enabled = true
    feedback.race_active = false
    assert(not feedback._haptic_pulse(16,0.42))
    feedback.race_active = old_active
    feedback.enabled = old_enabled
    feedback.haptics_enabled = old_haptics
    feedback.haptic_cooldown = 0.0
    # A finish produces exactly one outcome-specific voice, never a
    # victory fanfare for a player who failed to complete the race.
    for place in [1,2,7,0]:
        var channel: int = stage.audio.current_channel
        stage.audio.finish_fanfare(place)
        assert(stage.audio.current_channel == (channel+1)%stage.audio.channels.size())
        var voice: AudioStreamPlayer = stage.audio.channels[channel]
        assert(voice.stream == (stage.audio.FANFARE if place in [1,2] else stage.audio.TONES["finish"]))
    stage._burst(stage.player.global_position,true,1)
    var confetti := stage.get_node("FinishConfetti") as CPUParticles3D
    assert(confetti.amount <= 100 and confetti.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
    assert(confetti.mesh.material.vertex_color_use_as_albedo)
    assert(confetti.color_ramp.get_color(confetti.color_ramp.get_point_count()-1).a == 0.0)
    confetti.queue_free()
    var strength_before: float = stage.camera_shake
    for mode in range(3):
        stage.cam_mode = mode
        stage._update_camera(0.016,true)
        assert(stage.camera.global_position.is_finite())
        assert(stage.camera.global_transform.basis.is_finite())
        assert(stage.hanging_fixtures.visible == (mode == 0),
            "Cross-track fixtures must be visible in chase and clear both high modes")
        assert(stage.camera.fov >= 60.0 and stage.camera.fov <= 80.0)
        assert(stage.camera_shake <= strength_before)
        strength_before = stage.camera_shake
    assert(stage.showroom_roof.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
        "The overhead camera must see the road through the ceiling while keeping its shadow")
    stage.cam_mode = 0
    stage._update_camera(0.016,true)
    assert(stage.showroom_roof.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
        "The roof should return when switching back to the chase camera")
    var before: Vector3 = stage.camera.global_position
    # Inspect the actual integrated follow camera near the strongest terrain
    # profile: the lookahead must stay above local collidable ground.
    for track in range(3):
        stage.selected_track = track
        stage.player.position = Vector3(stage.track_center_at(-84.0),
            stage.height_at(-84.0)+0.8,-84.0)
        stage.camera_shake = 0.0
        stage._update_camera(0.016,true)
        assert(stage.camera_lookahead.y >=
            stage.height_at(stage.camera_lookahead.z)+
            RaceFeedback.TERRAIN_LOOK_CLEARANCE-0.01,
            "Live camera must look above the actual 3D surface in every biome")
        assert(stage.camera.global_position.y >=
            stage.height_at(stage.camera.global_position.z)+
            RaceFeedback.CAMERA_GROUND_CLEARANCE-0.02,
            "Live camera position must clear the 3D hill in every biome")
    # Restore the original track and camera path before the smooth-follow test.
    stage.selected_track = 0
    stage.player.position = Vector3(0,stage.height_at(-84.0)+0.8,-84.0)
    stage._update_camera(0.016,true)
    before = stage.camera.global_position
    stage.player.position += Vector3(0.7,0.0,-1.0)
    stage._update_camera(0.016,false)
    assert(stage.camera.global_position.distance_to(before) < 1.3,
        "A 60Hz frame should not snap the camera as marbles jostle")
    stage.camera.set_meta("smoothed_bank",0.04)
    stage.camera.set_meta("speed_lens",1.0)
    stage.cam_mode = 1
    stage._update_camera(0.016,false)
    assert(float(stage.camera.get_meta("smoothed_bank")) == 0.0 and
        float(stage.camera.get_meta("speed_lens")) == 0.0,
        "Alternate camera modes immediately drop chase-only roll and lens accents")
    stage.cam_mode = 0
    stage._update_camera(0.016,true)
    assert(RaceFeedback.chase_forward_step(-12.0,1.0/60.0) == 0.0,
        "Recovery teleports must still use normal camera damping")
    stage.player.linear_velocity = Vector3(0,0,-23)
    for fps: int in [30,60]:
        var delta := 1.0/float(fps)
        stage.player.position.z = -64.0
        stage._update_camera(delta,true)
        for frame in fps:
            stage.player.position.z -= 23.0*delta
            stage._update_camera(delta)
        var target: Dictionary = RaceFeedback.camera_pose(stage.player.global_position,
            stage.player.linear_velocity,stage.track_center_at(stage.player.position.z-12.0),
            0,false,float(stage.upcoming_hazard(stage.player.position.z).get("distance",-1.0)))
        var offset: float = stage.camera.global_position.z-target["position"].z
        print("CHASE_DAMPING ",fps,"FPS ",offset,"m")
        assert(absf(offset) < 1.25,"Chase camera must stay near its desired offset at speed")
    var beacon: Dictionary = stage.hazard_beacons[0]
    stage.player.position.z = float(beacon["z"])+8.0
    stage.player.linear_velocity = Vector3(0,0,-18)
    stage.ui.label_timer = 0.5
    stage.ui.update_hud()
    assert(stage.ui.hazard_label.visible and
        stage.ui.hazard_label.text.contains("s"),
        "Time-to-impact hazard hint must be visible before a gate")
    stage.return_to_menu()
    stage.set_graphics_quality(0)
    stage._update_camera(0.1,true)
    var still_menu: Vector3 = stage.camera.global_position
    stage._update_camera(0.1,false)
    assert(stage.camera.global_position.is_equal_approx(still_menu),
        "Economy must not drift the menu camera")
    assert(stage.camera.fov >= 54.0 and stage.camera.fov <= 57.0)
    stage.set_graphics_quality(1)
    stage._update_camera(0.1,true)
    var orbit_start: Vector3 = stage.camera.global_position
    for i in range(10):
        stage._update_camera(0.1,false)
    var orbit_delta: float = stage.camera.global_position.distance_to(orbit_start)
    assert(orbit_delta > 0.02 and orbit_delta < 0.85,
        "An idle menu move must remain gentle and confined to the showroom")
    ground.free()
    wall.free()
    peg.free()
    hammer.free()
    opponent.free()
    stage.queue_free()
    await process_frame
    print("RACE_FEEL_PASS: camera modes, stable damping, impact filtering, spatial Foley, hazard ETA")
    quit()

func _verify_race_mix(stage: Node3D, opponent: RigidBody3D, hammer: Node3D) -> bool:
    var sound: Node3D = stage.audio
    sound._reset_priority_mix()
    var original_theme: int = sound.track_theme
    var original_enabled: bool = sound.enabled
    var original_loudness: float = sound.loudness_offset
    for theme in range(3):
        sound.track_theme = theme
        var landing_channel: int = sound.current_channel
        sound.touchdown("LANDING",3.0)
        var landing: AudioStreamPlayer = sound.channels[landing_channel]
        assert(landing.stream == sound.LANDINGS[theme],
            "A normal landing uses the current biome's actual Foley")
    sound.track_theme = original_theme
    sound.enabled = false
    sound.loudness_offset = 5.0
    sound._process(0.016)
    assert(sound.music.volume_db <= -80.0 and sound.music_previous.volume_db <= -80.0,
        "Persisted mute cannot leak music through a compensated crossfade")
    sound.enabled = original_enabled
    sound.loudness_offset = original_loudness
    sound._reset_priority_mix()
    stage.player.linear_velocity = Vector3(0,0,-18)
    for frame in range(40):
        sound._process(0.10)
    var open_wind: float = sound.air.volume_db
    var board_roll: float = sound.rolling.volume_db
    sound.set_pack_pressure(1.0)
    for frame in range(35):
        sound._process(0.10)
    var crowded_wind: float = sound.air.volume_db
    assert(crowded_wind < open_wind-2.9 and is_equal_approx(sound.rolling.volume_db,board_roll))
    assert(sound.rolling is AudioStreamPlayer and sound.bridge_rolling is AudioStreamPlayer)

    var next_voice: int = (sound.current_channel+1)%sound.channels.size()
    sound.race_moment("overtake")
    assert(sound.current_channel == next_voice,"One clean pass uses one short cue")
    sound._process(0.04)
    assert(sound.air.volume_db < crowded_wind-1.0)
    assert(is_equal_approx(sound.rolling.volume_db,board_roll))

    opponent.linear_velocity = Vector3(0,0,-12.5)
    sound._on_marble_collision(opponent)
    var soft_impact: float = sound.last_impact_intensity
    assert(soft_impact >= 0.14 and soft_impact < 0.25 and sound.collision_duck < 0.1)
    sound._on_marble_collision(hammer)
    assert(sound.last_impact_intensity > soft_impact+0.5,
        "A strong obstacle hit must survive a recent light glass tap")
    sound._process(0.05)
    assert(sound.air.volume_db < crowded_wind-3.0)

    sound.warn_timed_gate(0,true)
    next_voice = sound.current_channel
    sound.race_moment("overtake")
    assert(sound.current_channel == next_voice,"Predictive warnings have priority over pass cues")
    sound._process(0.05)
    assert(sound.air.volume_db < crowded_wind-3.5)
    for frame in range(20):
        sound._process(0.10)
    assert(absf(sound.air.volume_db-crowded_wind) < 0.1 and sound.pass_mix_seconds == 0.0)
    sound.set_pack_pressure(0.0)
    assert(stage.player.linear_velocity == Vector3(0,0,-18))
    _verify_muted_impact(stage,hammer)
    return true

func _verify_muted_impact(stage: Node3D, hammer: Node3D) -> void:
    var sound: Node3D = stage.audio
    var old_music: int = sound.music_percent
    var old_effects: int = sound.effects_percent
    var old_haptics: bool = sound.haptics_enabled
    var score: float = sound.music.volume_db
    var haptic_before: int = sound.haptic_events
    sound.haptics_enabled = true
    sound.haptic_cooldown = 0.0
    sound.set_audio_levels(60,0)
    sound._on_marble_collision(hammer)
    assert(sound.last_impact_intensity > 0.8 and sound.collision_duck > 2.0 and
        sound.haptic_events == haptic_before+1, "Muted effects must not drop physical or haptic feedback")
    sound._process(0.10)
    assert(is_equal_approx(sound.music.volume_db,score), "A muted hit cannot duck audible music")
    sound.set_audio_levels(old_music,old_effects)
    sound._process(0.10)
    assert(is_equal_approx(sound.music.volume_db,score), "An old muted impact cannot revive after unmute")
    for voice: AudioStreamPlayer3D in sound.spatial_channels:
        assert(not voice.playing,"Old spatial audio cannot leak after re-enabling effects")
    sound._reset_priority_mix()
    sound.haptics_enabled = old_haptics
    sound.haptic_cooldown = 0.0
    print("MUSIC_ONLY_IMPACT_PASS: hit and haptic kept, no duck or stale sound")

func _verify_drive_transition(stage: Node3D) -> bool:
    var sound: Node3D = stage.audio
    sound.begin_race()
    stage.player.global_position = Vector3(0,stage.height_at(-6.0)+0.45,-6.0)
    stage.player.linear_velocity = Vector3(0,0,-19)
    for frame in range(40):
        sound._process(0.10)
    var clean_wind: float = sound.air.volume_db
    var rotation_roll: float = sound.rolling.volume_db
    var channel: int = sound.current_channel
    stage.change_boost(true)
    assert(sound.current_channel == channel,"Dispatch turbo after the HUD decides warning priority")
    stage._process(0.016)
    var ignition: AudioStreamPlayer = sound.channels[channel]
    assert(ignition.stream == sound.TONES["boost"] and ignition.playing)
    for frame in range(18):
        sound._process(0.05)
    assert(sound.air.volume_db > clean_wind+2.0)
    sound.set_drive_context(true,1.0)
    for frame in range(18):
        sound._process(0.05)
    assert(sound.air.volume_db < clean_wind-3.0 and sound.rolling.volume_db > rotation_roll+1.9)
    var pre_warning_music: float = sound.music.volume_db
    var pre_warning_air: float = sound.air.volume_db
    var warning_channel: int = sound.current_channel
    sound.warn_timed_gate(1,true)
    assert(sound.music.volume_db <= pre_warning_music-2.7 and sound.air.volume_db <= pre_warning_air-3.9,
        "An accepted warning needs headroom in the onset buffer, before the next process tick")
    assert(is_equal_approx(sound.channels[warning_channel].volume_db,-14.0),
        "The original alert level is unchanged")
    var held_air: float = sound.air.volume_db
    var held_music: float = sound.music.volume_db
    sound.warn_timed_gate(1,true)
    assert(sound.air.volume_db == held_air and sound.music.volume_db == held_music,
        "Duplicate warnings cannot stack attenuation")
    assert(ignition.volume_db <= sound.WARNED_BOOST_DB,"Warnings lower any turbo sound already playing")
    sound._process(0.05)
    assert(sound.air.volume_db < clean_wind-5.0)
    channel = sound.current_channel
    sound.item_pickup("turbo")
    assert(sound.channels[channel].volume_db <= sound.WARNED_BOOST_DB)
    var cues: Array[AudioStreamWAV] = []
    for kind in ["turbo","spring","pulse","stabilizer"]:
        channel = sound.current_channel
        sound.item_pickup(kind)
        var cue := sound.channels[channel].stream as AudioStreamWAV
        assert(cue == sound.pickup_cues[kind] and cue.get_length() <= 0.31 and not cues.has(cue))
        assert(sound.channels[channel].volume_db <= sound.WARNED_BOOST_DB)
        cues.append(cue)
    stage.change_boost(false)
    sound.set_drive_context(false,0.0)
    for frame in range(20):
        sound._process(0.10)
    stage.change_boost(true)
    sound.warn_timed_gate(2,true)
    channel = sound.current_channel
    stage._process(0.016)
    assert(sound.current_channel == channel and stage.boosting,
        "A simultaneous warning takes the sound priority while turbo still engages")
    stage.change_boost(false)
    sound.set_drive_context(false,0.0)
    for frame in range(20):
        sound._process(0.10)
    assert(absf(sound.air.volume_db-clean_wind) < 0.1 and sound.turbo_mix < 0.01)
    channel = sound.current_channel
    var wind_pitch: float = sound.air.pitch_scale
    sound.set_drive_context(false,0.0,1.0)
    for frame in range(8):
        sound._process(0.05)
    assert(sound.current_channel == channel and sound.air.volume_db > clean_wind+2.5 and (
        sound.air.pitch_scale > wind_pitch+0.045))
    sound.warn_timed_gate(0,true)
    sound._process(0.05)
    assert(sound.air.volume_db < clean_wind and is_equal_approx(sound.air.pitch_scale,wind_pitch),
        "An active obstacle warning overrides the speed release")
    print("WARNING_MIX_ONSET_PASS: immediate music and wind headroom, unchanged cue gain, duplicate suppression")
    return true
