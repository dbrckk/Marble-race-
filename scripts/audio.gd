extends Node3D
## Offline CC0 Foley (Kenney), plus original composed loop and tonal race cues.
## Fixed 2D and 3D voice pools; Music and GameEffects stay independently adjustable.
const RaceFeedback = preload("res://scripts/race_feedback.gd")
const HazardAudio = preload("res://scripts/hazard_audio.gd")
const SCORE = preload("res://assets/audio/music/marble_workshop.ogg")
# Three separately composed and mastered 12-bar scores, rather than the
# same backing track retuned for every world. All three resolve to the
# EXACT tempo/phrase grid of the existing original percussion stem.
const THEME_SCORES = [
    preload("res://assets/audio/music/woodland_overture.wav"),
    preload("res://assets/audio/music/glacier_prism.wav"),
    preload("res://assets/audio/music/forge_velocity.wav")
]
const THEME_TITLES := ["WOODLAND OVERTURE","GLACIER PRISM","FORGE VELOCITY"]
const MUSIC_FADE_SECONDS := 0.92
const MUSIC_BUS := &"Music"
const EFFECTS_BUS := &"GameEffects"
const RESULT_FOCUS_SECONDS := 1.10
const RESULT_FOCUS_DB := 3.8
const ROAD_ROLLS = [
    preload("res://assets/audio/sfx/road_timber_roll.ogg"),
    preload("res://assets/audio/sfx/road_stone_roll.ogg"),
    preload("res://assets/audio/sfx/road_alloy_roll.ogg")
]
const MECHANISM_LOOPS = [
    preload("res://assets/audio/sfx/motor_clockwork.ogg"),
    preload("res://assets/audio/sfx/motor_shutter.ogg"),
    preload("res://assets/audio/sfx/motor_piston.ogg")
]
const BRIDGE_ROLLS := [
    preload("res://assets/audio/sfx/bridge_timber_roll.ogg"),
    preload("res://assets/audio/sfx/bridge_ice_roll.ogg"),
    preload("res://assets/audio/sfx/bridge_steel_roll.ogg")
]
const SURFACE_FADE_SECONDS := 0.22
const ICE_FADE_SECONDS := 0.12
const PASS_MIX_SECONDS := 0.42
const WARNED_BOOST_DB := -29.0
const WARNING_ONSET_SCORE_DB := 2.8
const WARNING_ONSET_WIND_DB := 4.0
static var pickup_cues: Dictionary = {}
const AIR = preload("res://assets/audio/sfx/airrush.ogg")
const PERCUSSION = preload("res://assets/audio/music/pace_percussion.ogg")
const FANFARE = preload("res://assets/audio/sfx/fanfare.ogg")
const UI_CLICK = preload("res://assets/audio/sfx/ui_click.ogg")
const UI_SELECT = preload("res://assets/audio/sfx/ui_select.ogg")
const WOOD_HITS = [
    preload("res://assets/audio/sfx/wood_1.ogg"),
    preload("res://assets/audio/sfx/wood_2.ogg"),
    preload("res://assets/audio/sfx/wood_3.ogg")
]
const BUMPER_HITS = [
    preload("res://assets/audio/sfx/bumper_soft.ogg"),
    preload("res://assets/audio/sfx/bumper_hard.ogg")
]
const METAL_HITS = [
    preload("res://assets/audio/sfx/metal_hit_1.ogg"),
    preload("res://assets/audio/sfx/metal_hit_2.ogg")
]
const GLASS_HITS = [
    preload("res://assets/audio/sfx/glass_1.ogg"),
    preload("res://assets/audio/sfx/glass_2.ogg"),
    preload("res://assets/audio/sfx/glass_3.ogg")
]
const JUMP = preload("res://assets/audio/sfx/jump.ogg")
const LANDINGS = [
    preload("res://assets/audio/sfx/landing_wood.ogg"),
    preload("res://assets/audio/sfx/landing_ice.ogg"),
    preload("res://assets/audio/sfx/landing_metal.ogg")
]
const LANDING_PERFECT = preload("res://assets/audio/sfx/landing_perfect.ogg")
const LANDING_BIG_AIR = preload("res://assets/audio/sfx/landing_big_air.ogg")
const TONES = {
    "count": preload("res://assets/audio/sfx/count.ogg"),
    "start": preload("res://assets/audio/sfx/start.ogg"),
    "checkpoint": preload("res://assets/audio/sfx/checkpoint.ogg"),
    "finish": preload("res://assets/audio/sfx/finish.ogg"),
    "boost": preload("res://assets/audio/sfx/boost.ogg")
}
var music: AudioStreamPlayer
var music_previous: AudioStreamPlayer
var music_fade := 1.0
var rolling: AudioStreamPlayer
var bridge_rolling: AudioStreamPlayer
var roll_level_db := -60.0
var bridge_mix := 0.0
var on_bridge := false
var bridge_grounded := false
var on_ice := false
var ice_grounded := false
var ice_skid_target := 0.0
var ice_skid_mix := 0.0
var ice_entry_mix := 0.0
var control_recovery := 0.0
var exit_speed := 0.0
var replica_roll_speed := -1.0
var air: AudioStreamPlayer
var percussion: AudioStreamPlayer
var race_active := false
var finish_progress := 0.0
var loudness_offset := 0.0
var haptic_cooldown := 0.0
var haptics_enabled := true
var haptic_events := 0
var channels: Array[AudioStreamPlayer] = []
var spatial_channels: Array[AudioStreamPlayer3D] = []
var mechanism: AudioStreamPlayer3D
var moving_props: Array[Node3D] = []
var mechanism_timer := 0.0
var mechanism_source: Node3D
var mechanism_pending: Node3D
var mechanism_target_db := -80.0
var mechanism_target_pitch := 1.0
const MECHANISM_SWITCH_MARGIN := 2.4
const MECHANISM_RANGE := 28.0
var collision_duck := 0.0
var _music_collision_duck := 0.0
var last_impact_intensity := 0.0
var pass_mix_seconds := 0.0
# Play at most one predictive danger cue for each real timed gate per race.
var warned_timed_gates: Dictionary = {}
var warned_vents: Dictionary = {}
var hazard_cues: Array[AudioStreamWAV] = []
var hazard_duck := 0.0
var _warning_mix_audible := false
var hazard_cooldown := 0.0
var hazard_voice: AudioStreamPlayer
var target_marble: RigidBody3D
var enabled := true
var music_percent := 100
var effects_percent := 100
var result_focus := 0.0
var collision_delay := 0.0
var boost_delay := 0.0
var turbo_requested := false
var turbo_mix := 0.0
# Presentation-only envelope from measured planar acceleration.
var previous_drive_speed := -1.0
var acceleration_mix := 0.0
var turn_target := 0.0
var turn_mix := 0.0
var current_channel := 0
var music_target_db := -22.0
var track_theme := 0
var flight_intensity_target := 0.0
var flight_intensity := 0.0
var pack_pressure_target := 0.0
var pack_pressure := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 5721
    if pickup_cues.is_empty():
        pickup_cues = {
            "turbo": HazardAudio.render([[0.0,0.23,420.0,1250.0,0.31],
                [0.10,0.18,650.0,1550.0,0.15]],0.30,"Pickup turbo",false,true),
            "spring": HazardAudio.render([[0.0,0.14,470.0,910.0,0.22],
                [0.105,0.16,1180.0,1440.0,0.30]],0.28,"Pickup jump",true),
            "pulse": HazardAudio.render([[0.0,0.25,560.0,260.0,0.42],
                [0.032,0.15,880.0,370.0,0.24]],0.28,"Pickup shockwave",false,true),
            "stabilizer": HazardAudio.render([[0.0,0.125,980.0,760.0,0.14],
                [0.10,0.17,740.0,740.0,0.18]],0.30,"Pickup steady dash",true),
            "slingshot": HazardAudio.render([[0.0,0.11,340.0,240.0,0.20],
                [0.07,0.23,460.0,1680.0,0.30],[0.15,0.15,820.0,1940.0,0.14]],
                0.32,"Pickup slingshot",false,true),
            "aegis": HazardAudio.render([[0.0,0.16,520.0,1040.0,0.24],
                [0.09,0.24,780.0,1170.0,0.18]],0.34,"Aegis armed",true),
            "aegis_break": HazardAudio.render([[0.0,0.14,1360.0,420.0,0.31],
                [0.07,0.16,720.0,300.0,0.16]],0.25,"Aegis absorbed impact",false,true)
        }
    var cfg=ConfigFile.new()
    if cfg.load("user://marble_settings.cfg") == OK:
        enabled = bool(cfg.get_value("audio","enabled",true))
        haptics_enabled = bool(cfg.get_value("audio","haptics",true))
        music_percent = _read_percent(cfg.get_value("audio","music_percent",100))
        effects_percent = _read_percent(cfg.get_value("audio","effects_percent",100))
    _apply_audio_buses()
    music = AudioStreamPlayer.new()
    music.bus = MUSIC_BUS
    music.name = "OriginalSoundtrack"
    music.stream = SCORE
    if music.stream is AudioStreamOggVorbis:
        (music.stream as AudioStreamOggVorbis).loop = true
    music.volume_db = -24.0 if enabled else -80.0
    add_child(music)
    music.play()
    music_previous = AudioStreamPlayer.new()
    music_previous.bus = MUSIC_BUS
    music_previous.name = "CrossfadePreviousTheme"
    music_previous.volume_db = -80.0
    add_child(music_previous)
    # A WAV loops at its EXACT frame boundary, preserving the 112 BPM
    # percussion phase over long Android play sessions and repeat races.
    for score in THEME_SCORES:
        if score is AudioStreamWAV:
            score.loop_begin = 0
            # Godot imports WAV to QOA on Android by default. Byte size
            # therefore is NOT the PCM sample count: loop against the
            # decoded 12-bar frame boundary, or QOA loops at ~5 seconds.
            score.loop_end = int(round(score.get_length()*score.mix_rate))
            score.loop_mode = AudioStreamWAV.LOOP_FORWARD
    percussion = AudioStreamPlayer.new()
    percussion.bus = MUSIC_BUS
    percussion.name = "AdaptiveRacePercussion"
    percussion.stream = PERCUSSION
    if percussion.stream is AudioStreamOggVorbis:
        (percussion.stream as AudioStreamOggVorbis).loop = true
    percussion.volume_db = -75.0
    add_child(percussion)
    percussion.play()
    air = AudioStreamPlayer.new()
    air.bus = EFFECTS_BUS
    air.name = "WindAtHighSpeed"
    air.stream = AIR
    if air.stream is AudioStreamOggVorbis:
        (air.stream as AudioStreamOggVorbis).loop = true
    air.volume_db = -75.0
    add_child(air)
    air.play()
    # The local player's rolling belongs to the driver. Changing cameras
    # should not move it further from the listener. Impacts stay spatial.
    rolling = AudioStreamPlayer.new()
    rolling.bus = EFFECTS_BUS
    rolling.name = "PlayerMarbleRolling"
    rolling.stream = ROAD_ROLLS[0]
    if rolling.stream is AudioStreamOggVorbis:
        (rolling.stream as AudioStreamOggVorbis).loop = true
    rolling.volume_db = -55
    add_child(rolling)
    bridge_rolling = AudioStreamPlayer.new()
    bridge_rolling.bus = EFFECTS_BUS
    bridge_rolling.name = "BridgeMarbleRolling"
    bridge_rolling.volume_db = -80.0
    add_child(bridge_rolling)
    mechanism = AudioStreamPlayer3D.new()
    mechanism.bus = EFFECTS_BUS
    mechanism.name = "KineticToyMotor"
    mechanism.stream = MECHANISM_LOOPS[0]
    if mechanism.stream is AudioStreamOggVorbis:
        (mechanism.stream as AudioStreamOggVorbis).loop = true
    mechanism.volume_db = -80.0
    mechanism.max_distance = 28.0
    mechanism.unit_size = 4.0
    add_child(mechanism)
    for n in range(7):
        var spatial := AudioStreamPlayer3D.new()
        spatial.bus = EFFECTS_BUS
        spatial.name = "ImpactSpatial_%02d" % n
        spatial.max_distance = 34.0
        spatial.unit_size = 4.0
        spatial.volume_db = -25.0
        add_child(spatial)
        spatial_channels.append(spatial)
    for n in range(10):
        var ch = AudioStreamPlayer.new()
        ch.bus = EFFECTS_BUS
        ch.name = "SFX_%02d" % n
        ch.volume_db = -16
        add_child(ch)
        channels.append(ch)

func bind_mechanisms(props: Array[Node3D]) -> void:
    moving_props = props.duplicate()
    _reset_mechanism_sound()

func bind_marble(marble: RigidBody3D) -> void:
    target_marble = marble
    _reset_mechanism_sound()
    replica_roll_speed = -1.0
    _clear_bridge_roll()
    if rolling.playing:
        rolling.stop()
    rolling.play()

func set_bridge_surface(on_deck: bool, touching: bool, replica_speed := -1.0) -> void:
    on_bridge = on_deck
    bridge_grounded = touching
    replica_roll_speed = replica_speed

func set_ice_feedback(on_surface: bool, touching: bool, skid: float, entry := 0.0) -> void:
    on_ice = on_surface
    ice_grounded = touching
    ice_skid_target = clampf(skid,0.0,1.0) if touching and is_finite(skid) else 0.0
    ice_entry_mix = clampf(entry,0.0,1.0) if touching and is_finite(entry) else 0.0

func play_ice_entry() -> void:
    if race_active and hazard_cooldown <= 0.0 and collision_duck < 1.9:
        _voice(GLASS_HITS[2],-23.0,1.27)

func play_grip_return() -> void:
    if race_active and hazard_cooldown <= 0.0 and collision_duck < 1.9:
        _voice(WOOD_HITS[1],-21.0,1.05)

func play_ice_impact(intensity: float) -> void:
    if not enabled or not race_active:
        return
    _collision_haptics(intensity)
    if hazard_cooldown <= 0.0:
        # Short glass attack, distinct from the brighter entry and the wood
        # contact of regained grip. Allow the next grip cue to stay audible.
        _offer_collision_duck(1.2)
        _voice(GLASS_HITS[0],lerpf(-22.0,-12.0,intensity),0.94)

func play_bank_exit() -> void:
    if race_active and hazard_cooldown <= 0.0 and collision_duck < 1.9:
        _voice([WOOD_HITS[0],GLASS_HITS[1],METAL_HITS[0]][track_theme],-25.0,1.05)

func set_control_recovery(weight: float) -> void:
    control_recovery = clampf(weight,0.0,1.0) if is_finite(weight) else 0.0

func _clear_bridge_roll() -> void:
    set_bridge_surface(false,false)
    bridge_mix = 0.0
    bridge_rolling.volume_db = -80.0
    bridge_rolling.stop()
    set_ice_feedback(false,false,0.0)
    ice_skid_mix = 0.0

static func pack_percussion_lift(pressure: float) -> float:
    return 5.5*clampf(pressure,0.0,1.0) if is_finite(pressure) else 0.0

static func pack_wind_trim(pressure: float) -> float:
    return 3.0*clampf(pressure,0.0,1.0) if is_finite(pressure) else 0.0

func set_pack_pressure(value: float) -> void:
    # Never alters physics, coins, finish positions or a multiplayer result.
    # Only one sampled scalar (0-1) is needed, not forty audio players.
    pack_pressure_target = clampf(value,0.0,1.0) if is_finite(value) else 0.0

func set_flight_intensity(weight: float) -> void:
    flight_intensity_target = clampf(weight,0.0,1.0) if is_finite(weight) else 0.0

func set_drive_context(turbo: bool, turn: float, exit_weight := 0.0) -> void:
    # The HUD has already dispatched its earliest warning for this frame.
    if turbo and not turbo_requested:
        boost()
    turbo_requested = turbo
    turn_target = clampf(turn,0.0,1.0) if is_finite(turn) else 0.0
    exit_speed = clampf(exit_weight,0.0,1.0) if is_finite(exit_weight) else 0.0

func touchdown(grade: String, impact_speed: float) -> void:
    # The input is physical m/s, not a normalized visual shake value.
    # A heavier impact sounds fuller without adding channels or assets.
    impact_speed = clampf(impact_speed,0.0,12.0) if is_finite(impact_speed) else 0.0
    var weight := smoothstep(0.6,6.0,impact_speed)
    if grade == "BIG AIR":
        _voice(LANDING_BIG_AIR,lerpf(-22.0,-16.0,weight))
    elif grade == "PERFECT LANDING":
        _voice(LANDING_PERFECT,lerpf(-24.0,-18.0,weight))
    else:
        _voice(LANDINGS[track_theme],lerpf(-29.0,-16.0,weight),lerpf(1.05,0.92,weight))
    collision_delay = maxf(collision_delay,0.12)
    if grade == "BIG AIR" and impact_speed >= 3.0:
        _haptic_pulse(16,0.42)

func _process(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    # A resumed app still advances musical fades in elapsed time, while
    # short response envelopes and spatial motion use bounded steps.
    var elapsed := delta
    delta = minf(delta,0.20)
    flight_intensity = lerpf(flight_intensity,flight_intensity_target,
        RaceFeedback.smooth_factor(delta,7.0))
    # Exponential smoothing makes the score breathe smoothly even as 40
    # marbles weave past each other or Android oscillates between 30/60 Hz.
    pack_pressure = lerpf(pack_pressure,pack_pressure_target,
        RaceFeedback.smooth_factor(delta,3.7))
    collision_delay = maxf(0.0,collision_delay-elapsed)
    boost_delay = maxf(0.0,boost_delay-elapsed)
    haptic_cooldown = maxf(0.0,haptic_cooldown-elapsed)
    collision_duck = move_toward(collision_duck,0.0,delta*9.0)
    _music_collision_duck = move_toward(_music_collision_duck,0.0,delta*9.0)
    pass_mix_seconds = maxf(0.0,pass_mix_seconds-elapsed)
    hazard_cooldown = maxf(0.0,hazard_cooldown-elapsed)
    # Hold the gap in the mix through both syllables of the alert.
    # Restore the score and Foley gradually after the cue, not on its onset.
    if hazard_cooldown <= 0.12:
        hazard_duck = move_toward(hazard_duck,0.0,delta*19.0)
    var result_duck := RESULT_FOCUS_DB*smoothstep(0.0,0.42,result_focus)
    result_focus = maxf(0.0,result_focus-elapsed)
    var audible_hazard := hazard_duck if _warning_mix_audible else 0.0
    var priority_duck := maxf(maxf(_music_collision_duck,audible_hazard),result_duck) if effects_percent > 0 else 0.0
    var warning_active := hazard_cooldown > 0.0
    var turbo_target := 1.0 if turbo_requested and not warning_active else 0.0
    turbo_mix = lerpf(turbo_mix,turbo_target,RaceFeedback.smooth_factor(delta,9.0))
    turn_mix = lerpf(turn_mix,turn_target,RaceFeedback.smooth_factor(delta,7.0))
    ice_skid_mix = lerpf(ice_skid_mix,ice_skid_target,RaceFeedback.smooth_factor(delta,10.0))
    # A saved mute setting must survive the very first mixer update,
    # including a crossfade and any positive user loudness compensation.
    var music_mix_db := music_target_db+loudness_offset-priority_duck if enabled else -80.0
    if not enabled:
        music.volume_db = -80.0
        music_previous.volume_db = -80.0
    if music_fade < 1.0:
        music_fade = minf(1.0,music_fade+elapsed/MUSIC_FADE_SECONDS)
        # Equal-power fades keep perceived loudness stable even in menu
        # transitions, without an extra music bus or a CPU audio thread.
        var incoming: float = sin(music_fade*PI*0.5)
        var outgoing: float = cos(music_fade*PI*0.5)
        music.volume_db = music_mix_db+linear_to_db(maxf(0.001,incoming))
        if music_previous.playing:
            music_previous.volume_db = music_mix_db+linear_to_db(
                maxf(0.001,outgoing))
        if music_fade >= 1.0:
            music_previous.stop()
    else:
        var attack := 165.0 if warning_active else 55.0
        var music_response := attack if priority_duck > 0.0 and music_mix_db < music.volume_db else 7.0
        music.volume_db = move_toward(music.volume_db,music_mix_db,delta*music_response)
    mechanism_timer -= delta
    if mechanism_timer <= 0.0:
        mechanism_timer = 0.20
        _update_mechanism_sound()
    _mix_mechanism_sound(delta)
    var pace_target := -72.0
    var air_target := -72.0
    var speed := _rolling_speed()
    _sample_acceleration(speed,elapsed)
    if enabled and speed >= 0.0:
        var energy := clampf((speed-3.0)/11.0,0.0,1.0)
        pace_target = -36.0 + energy*14.0 + finish_progress*5.0 + (
            [-1.0,-3.0,2.0][track_theme])+pack_percussion_lift(pack_pressure)
        var wind_duck := maxf(hazard_duck*1.8,collision_duck*2.2)
        wind_duck = maxf(wind_duck,maxf(4.5*pass_mix_seconds/PASS_MIX_SECONDS,3.6*ice_skid_mix))
        wind_duck = maxf(wind_duck,5.0*control_recovery)
        wind_duck = maxf(wind_duck,ice_entry_mix*3.2)
        var corner := turn_mix*(1.0-flight_intensity)
        var thrust := 0.0 if warning_active else turbo_mix
        var release := exit_speed*(1.0-flight_intensity)*(1.0-corner)*(
            1.0-clampf(wind_duck/2.5,0.0,1.0)) if not warning_active and not turbo_requested else 0.0
        air_target = -52.0+energy*25.0+flight_intensity*7.0+thrust*2.6*(1.0-corner)-maxf(
            maxf(pack_wind_trim(pack_pressure)*(1.0-flight_intensity),corner*3.8),wind_duck)
        # Actual acceleration, including earned speed pads and drafting,
        # briefly lifts the wind. Urgent warnings always take precedence.
        var surge := acceleration_mix*(1.0-flight_intensity)*(1.0-0.7*corner)*(
            1.0-clampf(wind_duck/2.5,0.0,1.0)) if not warning_active else 0.0
        air_target += 2.8*release+2.4*surge
        pace_target -= maxf(priority_duck,ice_entry_mix*2.3)
        air.pitch_scale = (lerpf(0.85,1.5,energy)+thrust*0.09+release*0.055+surge*0.045)*(1.0-0.06*corner)*[
            1.0,0.94,1.08][track_theme]
    if not enabled:
        pace_target = -80.0
        air_target = -80.0
    var pace_attack := 130.0 if warning_active else 48.0
    var pace_response := pace_attack if priority_duck > 0.0 and pace_target < percussion.volume_db else 11.0
    percussion.volume_db = move_toward(percussion.volume_db,pace_target,delta*pace_response)
    var wind_response := 110.0 if air_target < air.volume_db else 16.0
    air.volume_db = move_toward(air.volume_db,air_target,delta*wind_response)
    _update_rolling(delta)

func _sample_acceleration(speed: float, delta: float) -> void:
    if not enabled or not is_finite(speed) or speed < 0.0 or (
            not is_finite(delta) or delta <= 0.0 or delta > 0.20):
        previous_drive_speed = -1.0
        acceleration_mix = 0.0
        return
    var target := 0.0
    if previous_drive_speed >= 0.0:
        var change := speed-previous_drive_speed
        # Reject snapshot discontinuities and recovery/respawn speed jumps.
        if absf(change) <= maxf(2.5,delta*30.0):
            target = smoothstep(1.5,12.0,change/delta)*smoothstep(3.0,10.0,speed)
        else:
            acceleration_mix = 0.0
    previous_drive_speed = speed
    acceleration_mix = lerpf(acceleration_mix,target,
        RaceFeedback.smooth_factor(delta,10.0 if target > acceleration_mix else 6.0))

func _rolling_speed() -> float:
    if not race_active or not is_instance_valid(target_marble) or (
            target_marble.finished or target_marble.eliminated):
        return -1.0
    if target_marble.freeze:
        return replica_roll_speed if is_finite(replica_roll_speed) else -1.0
    var velocity := target_marble.linear_velocity
    return Vector2(velocity.x,velocity.z).length() if velocity.is_finite() else -1.0

func _update_rolling(delta: float) -> void:
    if not enabled:
        rolling.volume_db = -80.0
        return
    var speed := _rolling_speed()
    if speed < 0.0:
        roll_level_db = move_toward(roll_level_db,-60.0,delta*45.0)
        rolling.volume_db = roll_level_db
        if bridge_mix > 0.0:
            _clear_bridge_roll()
        return
    var foreground := maxf(hazard_duck*0.56,collision_duck*0.48)
    var corner := turn_mix*(1.0-flight_intensity)
    var corner_roll := corner*2.2*clampf(speed/13.0,0.0,1.0)*(1.0-clampf(foreground/2.0,0.0,1.0))
    var recovery_roll := 2.6*control_recovery*(1.0-clampf(foreground/2.0,0.0,1.0))
    var rolling_target := clampf(-41.0+speed*1.65,-48.0,-17.0)-foreground-flight_intensity*14.0+maxf(corner_roll,recovery_roll)
    var using_surface_loop := on_ice or on_bridge
    var floor_missing := (on_ice and not ice_grounded) or (on_bridge and not bridge_grounded)
    if floor_missing:
        rolling_target = minf(rolling_target,-51.0)
    var response := 26.0
    if using_surface_loop:
        response = 105.0 if floor_missing else 42.0
    if control_recovery > 0.0:
        response = maxf(response,56.0)
    roll_level_db = move_toward(roll_level_db,rolling_target,delta*response)
    rolling.pitch_scale = clampf((0.63+speed*0.06)*[
        1.0,1.035,0.95][track_theme],0.73,1.65)
    var fade_seconds := ICE_FADE_SECONDS if on_ice else SURFACE_FADE_SECONDS
    bridge_mix = move_toward(bridge_mix,float(using_surface_loop),delta/fade_seconds)
    var angle := bridge_mix*PI*0.5
    rolling.volume_db = roll_level_db+linear_to_db(maxf(0.001,cos(angle)))
    if bridge_mix == 0.0:
        if bridge_rolling.playing:
            bridge_rolling.stop()
        return
    bridge_rolling.pitch_scale = rolling.pitch_scale*(1.0+ice_skid_mix*0.08)
    var stream: AudioStreamOggVorbis = BRIDGE_ROLLS[track_theme]
    if bridge_rolling.stream != stream:
        stream.loop = true
        bridge_rolling.stream = stream
    # Match the quiet board loop while keeping a little extra floor detail.
    var entry_lift := 2.4*ice_entry_mix*(1.0-clampf(foreground/1.9,0.0,1.0))
    bridge_rolling.volume_db = roll_level_db-4.0+linear_to_db(maxf(0.001,sin(angle)))+entry_lift
    if not bridge_rolling.playing:
        bridge_rolling.play()

static func mechanism_pitch(prop: Node3D, theme: int) -> float:
    var rate := absf(float(prop.get_meta("spin_speed",prop.get_meta("speed",1.1))))
    if not is_finite(rate):
        rate = 1.1
    var tempo := clampf(rate,0.82,1.3)
    var mechanical_tone := 0.82 if prop.get_meta("motion_kind","") == "hammer" else 1.06
    return clampf(tempo*mechanical_tone*[0.94,1.04,0.97][clampi(theme,0,2)],0.72,1.45)

# The race progresses toward negative Z. Favor upcoming machinery while
# keeping the hard audible radius and hysteresis of the existing scan.
static func mechanism_cost(origin: Vector3, source: Vector3) -> float:
    if not origin.is_finite() or not source.is_finite():
        return INF
    var offset := source-origin
    var distance := offset.length()
    if distance >= MECHANISM_RANGE:
        return INF
    return distance+maxf(offset.z,0.0)*0.45+absf(offset.y)*0.30

static func mechanism_source_for(origin: Vector3, props: Array[Node3D],
        previous: Node3D) -> Node3D:
    if not origin.is_finite():
        return null
    var best_cost := INF
    var nearest: Node3D = null
    for prop in props:
        if not is_instance_valid(prop) or not prop.is_inside_tree():
            continue
        var cost := mechanism_cost(origin,prop.global_position)
        if cost < best_cost:
            best_cost = cost
            nearest = prop
    if is_instance_valid(previous) and previous.is_inside_tree() and props.has(previous):
        var old_cost := mechanism_cost(origin,previous.global_position)
        if is_finite(old_cost) and old_cost <= best_cost+MECHANISM_SWITCH_MARGIN:
            return previous
    return nearest

func _reset_mechanism_sound() -> void:
    mechanism_source = null
    mechanism_pending = null
    mechanism_target_db = -80.0
    mechanism_target_pitch = 1.0
    mechanism_timer = 0.0
    if is_instance_valid(mechanism):
        mechanism.volume_db = -80.0
        mechanism.pitch_scale = 1.0
        mechanism.stop()

func _mechanism_race_active() -> bool:
    return enabled and race_active and is_instance_valid(target_marble) and (
        not target_marble.finished and not target_marble.eliminated)

func _update_mechanism_sound() -> void:
    if not _mechanism_race_active():
        _reset_mechanism_sound()
        return
    mechanism_pending = mechanism_source_for(target_marble.global_position,moving_props,
        mechanism_source)

func _mix_mechanism_sound(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    if not _mechanism_race_active():
        if mechanism.playing or is_instance_valid(mechanism_source) or is_instance_valid(mechanism_pending):
            _reset_mechanism_sound()
        return
    if not is_instance_valid(mechanism_pending) or not mechanism_pending.is_inside_tree():
        mechanism_pending = null
    if not is_instance_valid(mechanism_source) or not mechanism_source.is_inside_tree():
        mechanism_source = null
        mechanism.volume_db = -80.0
    # Fade the actual voice before moving the single spatial emitter.
    # The latest scan can replace the pending destination during the fade.
    if mechanism_source != mechanism_pending:
        mechanism_target_db = -80.0
        mechanism.volume_db = move_toward(mechanism.volume_db,-80.0,delta*240.0)
        if mechanism.volume_db > -65.0:
            return
        mechanism.volume_db = -80.0
        mechanism_source = mechanism_pending
        if is_instance_valid(mechanism_source):
            mechanism_target_pitch = mechanism_pitch(mechanism_source,track_theme)
            mechanism.pitch_scale = mechanism_target_pitch
        else:
            mechanism.stop()
    if not is_instance_valid(mechanism_source):
        mechanism_target_db = -80.0
        mechanism.volume_db = -80.0
        if mechanism.playing:
            mechanism.stop()
        return
    var source := mechanism_source.global_position
    var distance := source.distance_to(target_marble.global_position)
    mechanism_target_db = -80.0
    if source.is_finite() and is_finite(distance) and distance < MECHANISM_RANGE:
        mechanism.global_position = source
        mechanism_target_db = lerpf(-24.0-distance*0.34,-80.0,
            smoothstep(20.0,MECHANISM_RANGE,distance))
        mechanism_target_pitch = mechanism_pitch(mechanism_source,track_theme)
    var motor_db := maxf(-80.0,mechanism_target_db-maxf(hazard_duck*1.6,collision_duck*0.8))
    if mechanism_target_db > -74.0 and not mechanism.playing:
        mechanism.volume_db = -80.0
        mechanism.play()
    mechanism.volume_db = move_toward(mechanism.volume_db,motor_db,delta*100.0)
    mechanism.pitch_scale = lerpf(mechanism.pitch_scale,mechanism_target_pitch,
        RaceFeedback.smooth_factor(delta,6.0))
    if mechanism.volume_db <= -74.0 and mechanism_target_db <= -74.0 and mechanism.playing:
        mechanism.stop()

func _spatial_voice(stream: AudioStream, at: Vector3, loudness: float, pitch: float) -> void:
    if not enabled or effects_percent == 0 or stream == null or not at.is_finite() or (
            not is_finite(loudness) or not is_finite(pitch) or pitch <= 0.0):
        return
    var channel: AudioStreamPlayer3D = null
    var quietest: AudioStreamPlayer3D = null
    for speaker in spatial_channels:
        if not speaker.playing:
            channel = speaker
            break
        if quietest == null or speaker.volume_db < quietest.volume_db:
            quietest = speaker
    if channel == null:
        # Under a saturated seven-voice pool, don't cut a prominent crash
        # for a quieter glass tap. Stronger contact steals the weakest voice.
        if quietest == null or loudness < quietest.volume_db:
            return
        channel = quietest
    channel.global_position = at
    channel.stream = stream
    channel.volume_db = loudness
    channel.pitch_scale = pitch
    channel.play()

func _voice(stream: AudioStream, loudness := -10.0, pitch := 1.0, priority := false) -> void:
    if not enabled or effects_percent == 0 or stream == null or channels.is_empty() or (
            not is_finite(loudness) or not is_finite(pitch) or pitch <= 0.0):
        return
    var p := channels[current_channel]
    current_channel = (current_channel + 1) % channels.size()
    # Protect the short alert from being cut off by a burst of simultaneous
    # collisions/checkpoints. The same pool and total voice count are used.
    if not priority and p == hazard_voice and hazard_cooldown > 0.0 and p.playing:
        if channels.size() < 2:
            return
        p = channels[current_channel]
        current_channel = (current_channel + 1) % channels.size()
    p.stream = stream
    p.pitch_scale = pitch
    p.volume_db = minf(loudness,WARNED_BOOST_DB) if (
        hazard_cooldown > 0.0 and _ducks_for_hazard(stream)) else loudness
    p.play()
    if priority:
        hazard_voice = p
    elif p == hazard_voice:
        hazard_voice = null

func ui_click() -> void:
    _voice(UI_CLICK,-18.0,1.0)

func ui_select() -> void:
    _voice(UI_SELECT,-12.0,1.04)

func tone(key: String) -> void:
    if TONES.has(key):
        _voice(TONES[key],-13.0,1.0)

func play_start_signal(stage: int) -> void:
    if not race_active:
        return
    if stage == 0:
        # The release is the only time this sound plays. The short pulse
        # follows the same settings and event budget as other race feedback.
        _voice(TONES["start"],-12.0)
        _haptic_pulse(18,0.30)
    elif stage >= 1 and stage <= 3:
        # The ascending pitches remain distinguishable on a mono speaker.
        _voice(TONES["count"],-17.0,1.14-0.13*float(stage-1))

func set_track_theme(track: int) -> void:
    track_theme = clampi(track,0,2)
    if is_instance_valid(rolling) and rolling.stream != ROAD_ROLLS[track_theme]:
        var resume_rolling := rolling.playing
        rolling.stop()
        rolling.stream = ROAD_ROLLS[track_theme]
        (rolling.stream as AudioStreamOggVorbis).loop = true
        if resume_rolling:
            rolling.play()
    if is_instance_valid(mechanism) and mechanism.stream != MECHANISM_LOOPS[track_theme]:
        _reset_mechanism_sound()
        mechanism.stream = MECHANISM_LOOPS[track_theme]
        (mechanism.stream as AudioStreamOggVorbis).loop = true
    var next_score: AudioStream = THEME_SCORES[track_theme]
    if is_instance_valid(music) and music.stream != next_score:
        # Keep the old composition phase alive just long enough for a
        # smooth equal-power handover. No per-frame synthesis or downloads.
        if is_instance_valid(music_previous):
            music_previous.stop()
            music_previous.stream = music.stream
            music_previous.pitch_scale = music.pitch_scale
            music_previous.volume_db = music.volume_db
            music_previous.play(music.get_playback_position())
        music.stream = next_score
        music.pitch_scale = 1.0
        music.volume_db = -78.0
        music_fade = 0.0
        music.play()
        if is_instance_valid(percussion):
            # Start the pre-rendered score and the original 112 BPM stem
            # on the same beat after every biome switch.
            percussion.stop()
            percussion.play()
    # All original compositions have the SAME 112 BPM/12-bar musical grid.
    # A retuned percussion stem would drift off the drum hits, so it stays
    # at neutral pitch regardless of track. Wind can remain biome-specific.
    if is_instance_valid(percussion):
        percussion.pitch_scale = 1.0
    if is_instance_valid(air):
        air.pitch_scale = [1.0,0.93,1.10][track_theme]

func begin_race() -> void:
    result_focus = 0.0
    flight_intensity = 0.0
    flight_intensity_target = 0.0
    warned_timed_gates.clear()
    warned_vents.clear()
    if hazard_cues.is_empty() and enabled:
        hazard_cues = HazardAudio.build()
    _reset_priority_mix()
    pack_pressure = 0.0
    pack_pressure_target = 0.0
    music_target_db = ([-20.0,-22.5,-18.5][track_theme]) if enabled else -80.0
    race_active = true
    finish_progress = 0.0

func menu_music() -> void:
    flight_intensity = 0.0
    flight_intensity_target = 0.0
    pack_pressure = 0.0
    pack_pressure_target = 0.0
    music_target_db = -23.0 if enabled else -80.0
    race_active = false
    finish_progress = 0.0
    target_marble = null
    _reset_mechanism_sound()
    _reset_priority_mix()
    _clear_bridge_roll()

func _reset_priority_mix() -> void:
    collision_delay = 0.0
    collision_duck = 0.0
    _music_collision_duck = 0.0
    last_impact_intensity = 0.0
    pass_mix_seconds = 0.0
    if is_instance_valid(hazard_voice):
        hazard_voice.stop()
        hazard_voice = null
    hazard_duck = 0.0
    _warning_mix_audible = false
    hazard_cooldown = 0.0
    turbo_requested = false
    turbo_mix = 0.0
    previous_drive_speed = -1.0
    acceleration_mix = 0.0
    turn_target = 0.0
    turn_mix = 0.0
    boost_delay = 0.0
    control_recovery = 0.0
    exit_speed = 0.0

func update_progress(ratio: float) -> void:
    finish_progress = clampf(ratio,0.0,1.0)

func finish_fanfare(place := 1) -> void:
    # One clear resolution per outcome instead of two competing cues.
    # A non-finisher gets a quiet neutral close, not a victory fanfare.
    if enabled and effects_percent > 0 and place > 0:
        result_focus = RESULT_FOCUS_SECONDS
        var audible_hazard := hazard_duck if _warning_mix_audible else 0.0
        var dip := maxf(0.0,RESULT_FOCUS_DB-maxf(_music_collision_duck,audible_hazard))
        for layer: AudioStreamPlayer in [music,music_previous,percussion]:
            _prime_warning_layer(layer,dip)
    if place == 1:
        _voice(FANFARE,-11.0,1.0)
    elif place >= 2 and place <= 3:
        _voice(FANFARE,-16.0,0.96)
    elif place > 3:
        _voice(TONES["finish"],-16.0,1.0)
    else:
        _voice(TONES["finish"],-23.0,0.82)

func race_moment(kind: String) -> void:
    # Reserved, quiet licensed cues. The existing boost and finishing
    # fanfare remain authoritative over these optional race-direction pings.
    if not enabled:
        return
    match kind:
        "overtake":
            if hazard_cooldown <= 0.0 and collision_duck < 1.9:
                pass_mix_seconds = PASS_MIX_SECONDS
                _voice(UI_SELECT,-22.0,1.30)
        "duel":
            # One short, quiet crowd-race ping per truly sustained side duel.
            # Existing licensed UI sample, no new persistent mixer channel.
            _voice(UI_SELECT,-25.0,1.06)
        "final_stretch":
            _voice(TONES["checkpoint"],-23.0,0.86)
        "photo_finish":
            _voice(TONES["finish"],-19.0,1.28)
        "slipstream":
            # Subtle engagement cue; reuse the original licensed race sound
            # rather than streaming or adding a loud continuous effect.
            _voice(TONES["boost"],-24.0,0.84)

func warn_timed_gate(index: int, blocking: bool) -> void:
    if blocking:
        _warn_hazard(warned_timed_gates,index,track_theme)

func warn_vent(index: int) -> void:
    if track_theme == 2:
        _warn_hazard(warned_vents,index,3)

func _warn_hazard(played: Dictionary, index: int, cue: int) -> void:
    if not enabled or not race_active or index < 0 or played.has(index) or hazard_cooldown > 0.0:
        return
    # Even silent cues keep the real encounter de-duplication and
    # spacing. Turning effects back on must not replay a missed warning.
    played[index] = true
    var previous_hazard_duck := hazard_duck if _warning_mix_audible else 0.0
    hazard_cooldown = 0.36
    hazard_duck = 5.5
    _warning_mix_audible = effects_percent > 0
    if not _warning_mix_audible:
        return
    if hazard_cues.is_empty():
        hazard_cues = HazardAudio.build()
    # The warning can start before the next game frame. Prime part of
    # the existing duck now so its first syllable is not under full music.
    # Respect attenuation already underway and retain crossfade balance.
    var score_headroom := maxf(0.0,WARNING_ONSET_SCORE_DB-maxf(_music_collision_duck,previous_hazard_duck))
    var wind_headroom := maxf(0.0,WARNING_ONSET_WIND_DB-maxf(collision_duck*2.2,previous_hazard_duck*1.8))
    for layer: AudioStreamPlayer in [music,music_previous,percussion]:
        _prime_warning_layer(layer,score_headroom)
    _prime_warning_layer(air,wind_headroom)
    for voice in channels:
        if voice.playing and _ducks_for_hazard(voice.stream):
            voice.volume_db = minf(voice.volume_db,WARNED_BOOST_DB)
    _voice(hazard_cues[cue],-14.0,1.0,true)

func _prime_warning_layer(layer: AudioStreamPlayer, headroom: float) -> void:
    if is_instance_valid(layer) and layer.playing and is_finite(layer.volume_db) and layer.volume_db > -60.0:
        layer.volume_db = maxf(-60.0,layer.volume_db-headroom)

func course_event(kind: String) -> void:
    match kind:
        "speed":
            _voice(TONES["boost"],-14.0,0.91)
        "vent":
            _voice(METAL_HITS[1],-10.0,0.77)
        "shortcut":
            _voice(TONES["boost"],-10.0,1.35)
            _voice(TONES["checkpoint"],-15.0,1.02)
        "jump":
            _voice(JUMP,-16.5)
        "apex":
            # Two already-bundled cues, no extra player or streaming asset.
            _voice(TONES["checkpoint"],-17.0,1.52)
            _voice(TONES["boost"],-21.0,1.25)
        "bridge_gate_1":
            _voice(TONES["checkpoint"],-19.0,1.05)
        "bridge_gate_2":
            _voice(TONES["checkpoint"],-18.0,1.24)
        "bridge_perfect":
            _voice(TONES["checkpoint"],-15.0,1.48)
            _voice(TONES["boost"],-18.0,1.34)
        "near_miss":
            _voice(TONES["checkpoint"],-17.0,1.33)
            _voice(TONES["boost"],-20.0,1.09)
        "near_miss_precision":
            _voice(TONES["checkpoint"],-17.0,1.46)
            _voice(TONES["boost"],-22.0,1.20)
        "near_miss_chain":
            _voice(TONES["checkpoint"],-16.0,1.60)
            _voice(TONES["boost"],-19.0,1.30)

func _ducks_for_hazard(stream: AudioStream) -> bool:
    return stream == TONES["boost"] or stream == JUMP or stream == LANDING_BIG_AIR or (
        stream == LANDING_PERFECT or pickup_cues.find_key(stream) != null)

func item_pickup(kind: String) -> void:
    var cue: AudioStreamWAV = pickup_cues.get(kind)
    if cue != null:
        _voice(cue,-12.0)
        _haptic_pulse(18 if kind == "aegis_break" else 10,0.36)

func boost() -> void:
    if enabled and race_active and boost_delay <= 0.0 and hazard_cooldown <= 0.0:
        tone("boost")
        _haptic_pulse(8,0.32)
        boost_delay = 1.5

func _on_marble_collision(other: Node) -> void:
    if not enabled or not race_active or not is_instance_valid(target_marble):
        return
    var intensity: float = RaceFeedback.impact_intensity(
        target_marble.linear_velocity,other)
    if intensity < 0.14:
        return
    if collision_delay > 0.0 and intensity < last_impact_intensity+0.27:
        return
    last_impact_intensity = intensity
    var contact: String = RaceFeedback.collision_kind(other)
    collision_delay = RaceFeedback.feedback_interval(intensity)
    var samples: Array
    match contact:
        "mechanism":
            samples = METAL_HITS
        "bumper":
            samples = BUMPER_HITS
        "glass":
            samples = GLASS_HITS
        _:
            samples = WOOD_HITS
    _collision_haptics(intensity)
    var idx: int = rng.randi_range(0,samples.size()-1)
    if contact == "bumper" and other.name.begins_with("PinballKicker_"):
        # The existing soft/hard CC0 samples now distinguish a true
        # spring-post tap from a strong rebound. Keep the same voice pool.
        idx = 1 if intensity >= 0.55 else 0
    var loudness := lerpf(-24.0,-8.0,intensity)
    if contact == "glass":
        # Frequent light contacts in a pack should sound like glass
        # chatter and leave room for real impacts and track warnings.
        loudness -= lerpf(1.5,5.0,pack_pressure)*(1.0-smoothstep(0.24,0.70,intensity))
    _offer_collision_duck(3.5*smoothstep(0.18,1.0,intensity))
    var theme_pitch: float = [1.0,1.07,0.91][track_theme] if contact != "glass" else 1.0
    _spatial_voice(samples[idx],target_marble.global_position,
        loudness,rng.randf_range(0.94,1.08)*theme_pitch*
        lerpf(1.08,0.90,intensity))

func _offer_collision_duck(amount: float) -> void:
    # Preserve the physical hit's original feedback state and haptics.
    # Only a hit heard with effects on earns space in the audible score.
    collision_duck = maxf(collision_duck,amount)
    if effects_percent > 0:
        _music_collision_duck = maxf(_music_collision_duck,amount)

static func impact_pulse_ms(intensity: float) -> int:
    if not is_finite(intensity) or intensity <= 0.40:
        return 0
    return roundi(lerpf(10.0,28.0,smoothstep(0.40,1.0,intensity)))

func _haptic_pulse(duration_ms: int, cooldown: float) -> bool:
    # One shared, bounded event budget. Silent mode remains silent; the
    # separate haptic setting additionally disables vibration on demand.
    if not enabled or not haptics_enabled or not race_active or (
            haptic_cooldown > 0.0 or duration_ms <= 0):
        return false
    haptic_cooldown = clampf(cooldown,0.30,0.60)
    haptic_events += 1
    if OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
        Input.vibrate_handheld(clampi(duration_ms,1,28))
    return true

func _collision_haptics(intensity: float) -> void:
    _haptic_pulse(impact_pulse_ms(intensity),0.48)

func toggle_haptics() -> bool:
    haptics_enabled = not haptics_enabled
    var cfg := ConfigFile.new()
    cfg.load("user://marble_settings.cfg")
    cfg.set_value("audio","haptics",haptics_enabled)
    cfg.save("user://marble_settings.cfg")
    return haptics_enabled

func toggle_sound(persist_changes := true) -> bool:
    enabled = not enabled
    _apply_audio_buses()
    if persist_changes:
        save_audio_levels()
    music_target_db = -80.0 if not enabled else (
        [-20.0,-22.5,-18.5][track_theme] if race_active else -23.0)
    music.volume_db = music_target_db
    if is_instance_valid(music_previous):
        music_previous.volume_db = -80.0 if not enabled else (
            music_previous.volume_db)
    percussion.volume_db = -80.0 if not enabled else -45.0
    air.volume_db = -80.0 if not enabled else -50.0
    rolling.volume_db = -80 if not enabled else -36
    _reset_mechanism_sound()
    if not enabled:
        result_focus = 0.0
        _reset_priority_mix()
        _clear_bridge_roll()
        for speaker in channels:
            speaker.stop()
        for speaker in spatial_channels:
            speaker.stop()
    return enabled

static func _read_percent(value: Variant) -> int:
    if value is int:
        return clampi(value,0,100)
    if value is float and is_finite(value):
        return roundi(clampf(value,0.0,100.0))
    return 100

func set_audio_levels(next_music: int, next_effects: int) -> void:
    music_percent = clampi(next_music,0,100)
    var effects_were_on := effects_percent > 0
    effects_percent = clampi(next_effects,0,100)
    if effects_were_on and effects_percent == 0:
        _warning_mix_audible = false
        _music_collision_duck = 0.0
        result_focus = 0.0
        # Do not let an old one-shot jump back into the mix on unmute.
        # The continuous race beds keep their phase on the muted bus.
        for voice in channels:
            voice.stop()
        for voice in spatial_channels:
            voice.stop()
        hazard_voice = null
    _apply_audio_buses()

func settings_alert_sample() -> AudioStream:
    # Same biome voice as the live warning, without modifying its
    # de-duplication, cooldown, haptics, or music attenuation.
    if hazard_cues.is_empty():
        hazard_cues = HazardAudio.build()
    return hazard_cues[track_theme]

func save_audio_levels() -> Error:
    const path := "user://marble_settings.cfg"
    const staged := path+".audio-new"
    var cfg := ConfigFile.new()
    var error := cfg.load(path)
    if error != OK and error != ERR_FILE_NOT_FOUND:
        return error
    cfg.set_value("audio","enabled",enabled)
    cfg.set_value("audio","music_percent",music_percent)
    cfg.set_value("audio","effects_percent",effects_percent)
    error = cfg.save(staged)
    if error != OK:
        return error
    error = DirAccess.rename_absolute(ProjectSettings.globalize_path(staged),ProjectSettings.globalize_path(path))
    if error != OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(staged))
    return error

func _apply_audio_buses() -> void:
    _apply_audio_bus(MUSIC_BUS,music_percent)
    _apply_audio_bus(EFFECTS_BUS,effects_percent)

func _apply_audio_bus(bus_name: StringName, percent: int) -> void:
    var index := AudioServer.get_bus_index(bus_name)
    if index < 0:
        return
    AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.001,float(percent)/100.0)))
    AudioServer.set_bus_mute(index,not enabled or percent == 0)
