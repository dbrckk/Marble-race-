extends Node3D
## Race against a previous personal finish, with no physics, networking, or accounts.
## Sampling 10 Hz caps storage and rendering work on Android.
const LEGACY_SAVE_PATH := "user://marble_ghosts.cfg"
const SAVE_PATH := "user://marble_ghosts_versioned.cfg"
const RULES = preload("res://scripts/course_rules.gd")
const PHYSICS_REVISION := RULES.PHYSICS_REVISION
const MAX_TIME := 500.0
const SAMPLE_SECONDS := 0.10
const MAX_SAMPLES := 1800
const MAX_WORLD := 10000.0
const CHECKPOINT_COUNT := 3

var replay_samples := PackedVector3Array()
var recording := PackedVector3Array()
var best_time := 0.0
var historical_best_time := 0.0
var replay_checkpoints := PackedFloat64Array()
var save_path := SAVE_PATH
var legacy_save_path := LEGACY_SAVE_PATH
var replay_available := false
var race_enabled := false
var recording_enabled := false
var recording_elapsed := 0.0
var replay_elapsed := NAN
var key := ""
var sphere: MeshInstance3D

func _ready() -> void:
    sphere = MeshInstance3D.new()
    sphere.name = "PersonalBestGhost"
    var mesh := SphereMesh.new()
    mesh.radius = 0.36
    mesh.height = 0.72
    mesh.radial_segments = 16
    mesh.rings = 8
    sphere.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(0.38,0.94,1.0,0.31)
    material.emission_enabled = true
    material.emission = Color(0.1,0.45,0.6)
    material.emission_energy_multiplier = 0.55
    material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    sphere.material_override = material
    add_child(sphere)
    visible = false

func _scope_key(track: int, variation: int, perk: String) -> String:
    return "track_%d_variation_%d_perk_%s" % [
        clampi(track,0,2),clampi(variation,0,2),perk.sha256_text().substr(0,10)]

func legacy_storage_key(track: int, variation: int, perk: String) -> String:
    var scope := _scope_key(track,variation,perk)
    # This is the exact key the unversioned app used before the hub fixes.
    if track == 0 and variation == 2:
        return scope+"_late_sector_v3"
    return scope+"_late_sector_v2" if variation in [1,2] and not (
        track == 2 and variation == 1) else scope

func storage_key(track: int, variation: int, perk: String) -> String:
    return _scope_key(track,variation,perk)+"_physics_"+PHYSICS_REVISION

func _stored_time(cfg: ConfigFile, section: String) -> float:
    var value: Variant = cfg.get_value(section,"best_time",0.0)
    if not (value is float or value is int):
        return 0.0
    var time := float(value)
    return time if is_finite(time) and time >= 0.1 and time <= MAX_TIME else 0.0

func _valid_samples(samples: Variant) -> bool:
    if not (samples is PackedVector3Array) or samples.size() < 3 or samples.size() > MAX_SAMPLES:
        return false
    for position in samples:
        if not position.is_finite() or position.length() > MAX_WORLD:
            return false
    return true

func _include_historical(cfg: ConfigFile, section: String) -> void:
    var stored_time := _stored_time(cfg,section)
    if stored_time > 0.0 and (historical_best_time <= 0.0 or stored_time < historical_best_time):
        if _valid_samples(cfg.get_value(section,"points",PackedVector3Array())):
            historical_best_time = stored_time

func begin(track: int, variation: int, perk: String, enabled: bool, allow_recording := true) -> void:
    recording.clear()
    replay_samples.clear()
    replay_checkpoints.clear()
    best_time = 0.0
    historical_best_time = 0.0
    replay_available = false
    recording_elapsed = 0.0
    replay_elapsed = NAN
    race_enabled = enabled
    recording_enabled = enabled and allow_recording
    visible = false
    key = storage_key(track,variation,perk)
    if not enabled:
        return
    var scope := _scope_key(track,variation,perk)
    var legacy := ConfigFile.new()
    if legacy.load(legacy_save_path) == OK:
        for section in [scope,scope+"_late_sector_v2",scope+"_late_sector_v3"]:
            _include_historical(legacy,section)
    var cfg := ConfigFile.new()
    if cfg.load(save_path) != OK:
        return
    for section in cfg.get_sections():
        if section != key and section.begins_with(scope+"_physics_"):
            _include_historical(cfg,section)
    var stored_time := _stored_time(cfg,key)
    var samples: Variant = cfg.get_value(key,"points",PackedVector3Array())
    var checkpoints: Variant = cfg.get_value(key,"checkpoints",PackedFloat64Array())
    if stored_time <= 0.0 or not _valid_samples(samples) or not (
            checkpoints is PackedFloat64Array and _valid_checkpoints(checkpoints,stored_time)):
        return
    replay_samples = samples
    best_time = stored_time
    replay_available = true
    replay_checkpoints = checkpoints

func _valid_checkpoints(checkpoints: PackedFloat64Array, finish_time: float) -> bool:
    if checkpoints.size() != CHECKPOINT_COUNT:
        return false
    var previous := 0.0
    for crossing in checkpoints:
        if not is_finite(crossing) or crossing <= previous or crossing >= finish_time:
            return false
        previous = crossing
    return true

func crossing_delta(index: int, elapsed: float) -> float:
    if not race_enabled or not replay_available or not is_finite(elapsed) or elapsed <= 0.0:
        return NAN
    if index == CHECKPOINT_COUNT:
        return elapsed-best_time
    if index >= 0 and index < replay_checkpoints.size():
        return elapsed-replay_checkpoints[index]
    return NAN

func tick(elapsed: float, current_pos: Vector3, quality: int) -> void:
    if not race_enabled:
        visible = false
        return
    if recording_enabled and is_finite(elapsed) and elapsed >= 0.0 and elapsed <= 180.0 and (
        current_pos.is_finite() and current_pos.length() <= MAX_WORLD
    ):
        if recording.is_empty():
            recording.append(current_pos)
        while recording_elapsed + SAMPLE_SECONDS <= elapsed and recording.size() < MAX_SAMPLES:
            recording_elapsed += SAMPLE_SECONDS
            recording.append(current_pos)
    replay_elapsed = elapsed
    visible = quality > 0 and _has_live_reference()
    if visible:
        var frame := _replay_frame()
        var index := mini(floori(frame),replay_samples.size()-2)
        sphere.global_position = replay_samples[index].lerp(
            replay_samples[index+1],frame-float(index))

func _has_live_reference() -> bool:
    return race_enabled and replay_available and is_finite(replay_elapsed) and (
        replay_elapsed >= 0.0 and replay_elapsed < best_time and replay_samples.size() >= 3)

func _replay_frame() -> float:
    return clampf(replay_elapsed/SAMPLE_SECONDS,0.0,float(replay_samples.size()-1))

func reference_z() -> float:
    # Sample the same recording as the 3D ghost, even when Économie does
    # not submit the translucent sphere. No extra physics or scene object.
    if not _has_live_reference():
        return NAN
    var frame := _replay_frame()
    var index := mini(floori(frame),replay_samples.size()-2)
    return lerpf(replay_samples[index].z,replay_samples[index+1].z,frame-float(index))

func gap_text(player_pos: Vector3, french := false) -> String:
    if not race_enabled or not replay_available:
        return ""
    var suffix := ("  ·  %.1f s" if french else "  |  BEST %.1fs") % best_time
    var ghost_z := reference_z()
    if not is_finite(ghost_z) or not player_pos.is_finite():
        if is_finite(replay_elapsed) and replay_elapsed >= best_time:
            return ("FANTÔME ARRIVÉ" if french else "GHOST FINISHED")+suffix
        return ("TON RECORD %.1f s" if french else "YOUR BEST %.1fs") % best_time
    var metres := mini(999,roundi(absf(player_pos.z-ghost_z)))
    if metres == 0:
        return ("AU COUDE-À-COUDE" if french else "LEVEL WITH GHOST")+suffix
    var unit := "%d m" if french else "%dm"
    var heading := ("EN AVANCE " if french else "YOU AHEAD ") if (
        player_pos.z < ghost_z) else ("EN RETARD " if french else "GHOST AHEAD ")
    return heading+(unit % metres)+suffix

func finish(elapsed: float, completed: bool, checkpoints := PackedFloat64Array()) -> bool:
    visible = false
    if not recording_enabled or not completed or not is_finite(elapsed) or elapsed < 0.1 or elapsed > MAX_TIME:
        return false
    if recording.size() < 3 or recording.size() >= MAX_SAMPLES or not _valid_checkpoints(checkpoints,elapsed):
        return false
    if best_time > 0.0 and elapsed >= best_time:
        return false
    # The unversioned file is read-only. Save to a staging file so a
    # failed write cannot truncate another layout/revision's ghost.
    var cfg := ConfigFile.new()
    if FileAccess.file_exists(save_path) and (cfg.load(save_path) != OK or cfg.get_sections().is_empty()):
        return false
    cfg.set_value(key,"best_time",elapsed)
    cfg.set_value(key,"points",recording)
    cfg.set_value(key,"checkpoints",checkpoints)
    var staged := ProjectSettings.globalize_path(save_path+".tmp")
    if cfg.save(staged) != OK:
        return false
    if DirAccess.rename_absolute(staged,ProjectSettings.globalize_path(save_path)) != OK:
        DirAccess.remove_absolute(staged)
        return false
    best_time = elapsed
    return true

func stop() -> void:
    race_enabled = false
    recording_enabled = false
    visible = false
    recording.clear()
