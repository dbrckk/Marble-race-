extends RefCounted
## Opt-in, allocation-bounded Android diagnostics. Nothing is uploaded.
## Displayed only when the user enables the existing FPS overlay.
const HISTORY_FRAMES := 120
const REPORT_PERIOD := 1.0
const MAX_VALID_FRAME_SECONDS := 0.25
const PHASE_NAMES := ["START","MID-RACE","FINAL SECTOR"]
const FRAME_BUCKET_LIMIT_MS := 250
const FRAME_BUDGET_30_MS := 1000.0/30.0
const STALL_MS := 50.0
const MIN_COMPARABLE_FRAMES := 20
const REVISION_PATH := "res://config/diagnostic-revision.txt"
const CAMERA_NAMES := ["CHASE", "DISTANT", "OVERHEAD"]
const PROFILE_LABELS := ["ECONOMY","BALANCED","ULTRA","UNKNOWN"]
const UNKNOWN_PROFILE := 3
const LAUNCH_SECONDS := 5.0
const GRID_SECONDS := 1.15
const FIRST_OBSTACLE_HALF_LENGTH := 4.0
const BRIDGE_RETURN_HALF_LENGTH := 8.0
const FOCUS_NAMES := ["FIRST 5s","BRIDGE RETURN ±8 m","GRID LAST 1.15s","FIRST OBSTACLE ±4 m",
    "GAUNTLET BRIDGE JUMP"]
# Absolute limits are supplied by ShortcutRoute, the owner of the actual deck.
# Observe the last two meters before merge; a ray after the merge no longer
# proves how the player arrived. Wait for a downstream main-road contact.
const FINAL_UPPER_METERS := 2.0
const POST_MERGE_METERS := 0.6
enum Focus { LAUNCH, BRIDGE_RETURN, GRID, FIRST_OBSTACLE, FORGE_BRIDGE_JUMP, NONE }

class PhaseSamples:
    var durations := PackedInt32Array()
    var rendered_profiles := 0
    var frames := 0
    var slow_frames := 0
    var stall_frames := 0
    var peak_ms := 0.0
    var monitor_samples := 0
    var physics_sum := 0.0
    var draw_sum := 0

    func _init() -> void:
        durations.resize(FRAME_BUCKET_LIMIT_MS+1)

    func add_frame(delta: float, quality: int) -> void:
        # Keep one integer mask per row; do not allocate profile data on a frame.
        var profile := quality if quality >= 0 and quality < UNKNOWN_PROFILE else UNKNOWN_PROFILE
        rendered_profiles |= 1 << profile
        var milliseconds := delta*1000.0
        durations[ceili(minf(milliseconds,FRAME_BUCKET_LIMIT_MS))] += 1
        frames += 1
        slow_frames += int(milliseconds > FRAME_BUDGET_30_MS)
        stall_frames += int(milliseconds > STALL_MS)
        peak_ms = maxf(peak_ms,milliseconds)

    func add_monitors(physics_ms: float, draw_calls: int) -> void:
        monitor_samples += 1
        physics_sum += physics_ms
        draw_sum += draw_calls

    func _profile_label() -> String:
        var names := PackedStringArray()
        for profile in PROFILE_LABELS.size():
            if (rendered_profiles & (1 << profile)) != 0:
                names.append(PROFILE_LABELS[profile])
        if names.is_empty():
            return "UNKNOWN"
        return "MIXED (%s)" % " / ".join(names) if names.size() > 1 else names[0]

    func summary() -> String:
        if frames == 0:
            return "NO SAMPLES"
        var target := ceili(frames*0.95)
        var seen := 0
        var p95 := FRAME_BUCKET_LIMIT_MS
        for bucket in range(1,durations.size()):
            seen += durations[bucket]
            if seen >= target:
                p95 = bucket
                break
        return "%d frames | P95 %d%s ms | >33.3 ms %.1f%% | >50 ms %d/%d (%.1f%%) | MAX %.1f ms | PHYS %s | DRAW %s%s | PROFILE %s" % [
            frames,p95,"+" if p95 == FRAME_BUCKET_LIMIT_MS else "",
            100.0*slow_frames/frames,stall_frames,frames,100.0*stall_frames/frames,peak_ms,
            "%.1f ms" % (physics_sum/monitor_samples) if monitor_samples > 0 else "—",
            "%.0f" % (float(draw_sum)/monitor_samples) if monitor_samples > 0 else "—",
            " | BRIEF WINDOW" if frames < MIN_COMPARABLE_FRAMES else "",
            _profile_label()]

var frame_ms := PackedFloat32Array()
var cursor := 0
var elapsed := 0.0
var sample_count := 0
var report: Dictionary = {}
var phases: Array[PhaseSamples] = []
var focus_windows: Array[PhaseSamples] = []
var previous_frame_us := -1
var current_phase := 0
var current_focus := Focus.NONE
var current_course_focus := Focus.NONE
var quality_mask := 0
var current_quality := -1
var current_bridge_overlap := false
var camera_mask := 0
var sampling_gaps := 0
var upper_midspan := false
var upper_final_approach := false
var main_return := false
var left_upper_early := false
var upper_merged := false

func reset() -> void:
    frame_ms.clear()
    cursor = 0
    elapsed = 0.0
    sample_count = 0
    report.clear()
    phases.clear()
    focus_windows.clear()
    current_phase = 0
    current_focus = Focus.NONE
    current_course_focus = Focus.NONE
    quality_mask = 0
    current_quality = -1
    current_bridge_overlap = false
    camera_mask = 0
    sampling_gaps = 0
    upper_midspan = false
    upper_final_approach = false
    main_return = false
    left_upper_early = false
    upper_merged = false
    previous_frame_us = -1

func suspend() -> void:
    if previous_frame_us >= 0:
        sampling_gaps += 1
    previous_frame_us = -1

func observe_bridge_floor(z: float, exit_z: float, forward: bool, on_bridge: bool,
        on_separate_deck: bool, on_main_road: bool) -> void:
    if not forward or upper_merged:
        return
    if on_bridge:
        if on_separate_deck:
            upper_midspan = true
        if z <= exit_z+FINAL_UPPER_METERS and z >= exit_z and upper_midspan and not left_upper_early:
            upper_final_approach = true
    elif on_main_road and absf(z-exit_z) <= BRIDGE_RETURN_HALF_LENGTH:
        main_return = true
        if z > exit_z:
            # Main-road contact before the end of the upper deck cannot be
            # used as proof of a later upper merge, even after a rejoin.
            if upper_midspan and (not upper_final_approach or z > exit_z+1.0):
                left_upper_early = true
                upper_final_approach = false
        elif z <= exit_z-POST_MERGE_METERS and upper_final_approach and not left_upper_early:
            upper_merged = true

func bridge_route_summary(entry_observed: bool) -> String:
    var status := "UNKNOWN"
    if upper_merged:
        status = "VIA UPPER DECK VERIFIED"
    elif main_return and not upper_final_approach:
        status = "MAIN / DROPPED FROM UPPER" if entry_observed or upper_midspan else "VIA MAIN OBSERVED"
    return "ROUTE | FORK ENTRY %s | UPPER MIDSPAN %s | RETURN %s" % [
        "OBSERVED (ELIGIBILITY ONLY)" if entry_observed else "NOT RECORDED",
        "CONTACT VERIFIED" if upper_midspan else "NOT VERIFIED",status]

static func focus_at(race_time: float, z: float, bridge_exit_z: float) -> Focus:
    if race_time < LAUNCH_SECONDS:
        return Focus.LAUNCH
    if absf(z-bridge_exit_z) <= BRIDGE_RETURN_HALF_LENGTH:
        return Focus.BRIDGE_RETURN
    return Focus.NONE

static func near_first_obstacle(z: float, entry_z: float) -> bool:
    return absf(z-entry_z) <= FIRST_OBSTACLE_HALF_LENGTH

func record_frame(now_us: int, phase: int, focus: Focus = Focus.NONE,
        course_focus: Focus = Focus.NONE, quality := -1, bridge_overlap := false) -> void:
    if phases.is_empty():
        for i in PHASE_NAMES.size():
            phases.append(PhaseSamples.new())
        for i in FOCUS_NAMES.size():
            focus_windows.append(PhaseSamples.new())
    var before := previous_frame_us
    previous_frame_us = now_us
    if before >= 0 and now_us > before:
        if current_quality >= 0 and current_quality <= 2:
            quality_mask |= 1 << current_quality
        var seconds := float(now_us-before)/1000000.0
        var monitor_updated := tick(minf(seconds,MAX_VALID_FRAME_SECONDS))
        if current_phase >= 0:
            var samples := phases[current_phase]
            samples.add_frame(seconds,current_quality)
            if monitor_updated:
                samples.add_monitors(float(report["physics_ms"]),int(report["draw_calls"]))
        if current_focus != Focus.NONE:
            _record_window(current_focus,seconds,monitor_updated)
        if current_course_focus != Focus.NONE:
            _record_window(current_course_focus,seconds,monitor_updated)
        if current_bridge_overlap and current_focus != Focus.BRIDGE_RETURN and (
            current_course_focus != Focus.BRIDGE_RETURN):
            _record_window(Focus.BRIDGE_RETURN,seconds,monitor_updated)
    # Countdown adds to the grid observation, outside official race timing.
    current_phase = -1 if phase < 0 else maxi(current_phase,mini(phase,PHASE_NAMES.size()-1))
    current_focus = focus
    current_course_focus = course_focus
    current_quality = quality
    current_bridge_overlap = bridge_overlap

func _record_window(focus: Focus, seconds: float, monitor_updated: bool) -> void:
    var window := focus_windows[focus]
    window.add_frame(seconds,current_quality)
    if monitor_updated:
        window.add_monitors(float(report["physics_ms"]),int(report["draw_calls"]))
    elif window.monitor_samples == 0:
        # A fast crossing can be shorter than the one-second monitor interval.
        window.add_monitors(_physics_ms(),_draw_calls())

func note_render_camera(mode: int, reduced_motion: bool) -> void:
    if mode >= 0 and mode < CAMERA_NAMES.size():
        camera_mask |= 1 << (mode * 2 + int(reduced_motion))

func camera_context() -> String:
    if camera_mask == 0:
        return "UNKNOWN"
    for mode in CAMERA_NAMES.size():
        for motion in 2:
            if camera_mask == 1 << (mode * 2 + motion):
                return "%s | MOTION %s" % [CAMERA_NAMES[mode], "REDUCED" if motion else "STANDARD"]
    return "MIXED"

static func build_revision() -> String:
    if not FileAccess.file_exists(REVISION_PATH):
        return "UNSTAMPED"
    var revision := FileAccess.get_file_as_string(REVISION_PATH).strip_edges()
    if revision.length() != 40:
        return "UNSTAMPED"
    for index in revision.length():
        if not "0123456789abcdef".contains(revision.substr(index,1)):
            return "UNSTAMPED"
    return revision

func race_summary(include_forge_jump := false) -> String:
    var any_frames := false
    for samples in phases:
        if samples.frames > 0:
            any_frames = true
            break
    if not any_frames:
        return ""
    var lines := PackedStringArray()
    for i in PHASE_NAMES.size():
        lines.append("%s | %s" % [PHASE_NAMES[i],phases[i].summary()])
    for i in FOCUS_NAMES.size():
        if i == Focus.FORGE_BRIDGE_JUMP and not include_forge_jump:
            continue
        lines.append("%s | %s" % [FOCUS_NAMES[i],focus_windows[i].summary()])
    lines.append("SAMPLING GAPS %d | PAUSES ARE EXCLUDED" % sampling_gaps)
    return "\n".join(lines)

static func _physics_ms() -> float:
    return maxf(0.0,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)

static func _draw_calls() -> int:
    return maxi(0,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))

static func slow_frame_fraction(values: PackedFloat32Array,
    threshold_ms: float = FRAME_BUDGET_30_MS) -> float:
    if values.is_empty():
        return 0.0
    var slow := 0
    for frame in values:
        if frame > threshold_ms:
            slow += 1
    return float(slow)/float(values.size())

static func percentile_95(values: PackedFloat32Array) -> float:
    if values.is_empty():
        return 0.0
    var ordered := values.duplicate()
    ordered.sort()
    var index: int = clampi(ceili(float(ordered.size())*0.95)-1,0,ordered.size()-1)
    return ordered[index]

func tick(delta: float) -> bool:
    if not is_finite(delta) or delta <= 0.0 or delta > MAX_VALID_FRAME_SECONDS:
        # Ignore resume/background spikes; do not mislabel a paused device
        # as a slow simulation or poison the first second after unpausing.
        return false
    if frame_ms.size() < HISTORY_FRAMES:
        frame_ms.append(delta*1000.0)
    else:
        frame_ms[cursor] = delta*1000.0
    cursor = (cursor+1)%HISTORY_FRAMES
    sample_count += 1
    elapsed += delta
    if elapsed < REPORT_PERIOD:
        return false
    elapsed = fmod(elapsed,REPORT_PERIOD)
    # Godot returns TIME_* in seconds. This monitor sampling runs ~1 Hz.
    # Certain monitors are 0 or delayed in release/headless builds: this
    # is an on-device diagnostic, not a CI phone-performance claim.
    report = {
        "fps": Engine.get_frames_per_second(),
        "p95_ms": percentile_95(frame_ms),
        "slow_pct": slow_frame_fraction(frame_ms)*100.0,
        "stall_pct": slow_frame_fraction(frame_ms,STALL_MS)*100.0,
        "process_ms": maxf(0.0,Performance.get_monitor(Performance.TIME_PROCESS)*1000.0),
        "physics_ms": _physics_ms(),
        "draw_calls": _draw_calls(),
        "frames": frame_ms.size()
    }
    return true

func compact_text() -> String:
    if report.is_empty():
        return "SAMPLING FRAMES..."
    return "P95 %.1fms   SLOW >50 %.0f%%   PHYS %.1fms   DRAW %d" % [
        float(report["p95_ms"]),float(report["stall_pct"]),
        float(report["physics_ms"]),int(report["draw_calls"])]
