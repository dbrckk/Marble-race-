extends RefCounted
## Solo racecraft: one throttled field scan, one cached physical leader.
## No extra bodies, network authority, teleport or artificial speed scaling.
const SAMPLE_PERIOD := 0.14
const MIN_FORWARD_SPEED := 6.0
const LEADER_FORWARD_SPEED := 6.0
const MIN_GAP := 2.2
const MAX_GAP := 10.0
const MAX_LATERAL := 1.65
const MAX_VERTICAL := 1.30
const LOCK_SECONDS := 0.42
const RECOVERY_PER_SECOND := 0.095
const FORWARD_FORCE := 1.85
const PREDICTION := 0.24
const LEADER_SWITCH_MARGIN := 0.12
const LOCK_THRESHOLD := 0.35

var sample_remaining := 0.0
var contact_seconds := 0.0
var strength := 0.0
var scanned_last := 0
var leader: RigidBody3D

func reset_round() -> void:
    sample_remaining = 0.0
    contact_seconds = 0.0
    strength = 0.0
    scanned_last = 0
    leader = null

static func _eligible(racer: RigidBody3D, min_speed: float) -> bool:
    return is_instance_valid(racer) and not racer.finished and not racer.eliminated and (
        not racer.freeze and racer.global_position.is_finite() and
        racer.linear_velocity.is_finite() and racer.linear_velocity.z < -min_speed)

static func _pair_score(racer: RigidBody3D, rival: RigidBody3D) -> float:
    if rival == racer or not _eligible(rival,LEADER_FORWARD_SPEED):
        return 0.0
    var separation := racer.global_position-rival.global_position
    var gap := separation.z
    var lateral := absf(separation.x)
    var vertical := absf(separation.y)
    if gap <= MIN_GAP or gap >= MAX_GAP or lateral >= MAX_LATERAL or vertical >= MAX_VERTICAL:
        return 0.0
    var relative := racer.linear_velocity-rival.linear_velocity
    # A wake disappears when trajectories split or a contact is imminent.
    # Only penalize divergence; future alignment cannot create a draft
    # before the real marbles actually occupy the same racing corridor.
    var predicted_gap := gap+clampf(relative.z,-20.0,20.0)*PREDICTION
    var predicted_lateral := absf(separation.x+clampf(relative.x,-8.0,8.0)*PREDICTION)
    var predicted_vertical := absf(separation.y+clampf(relative.y,-6.0,6.0)*PREDICTION)
    var nose := smoothstep(MIN_GAP,4.0,minf(gap,predicted_gap))
    var tail := 1.0-smoothstep(7.2,MAX_GAP,maxf(gap,predicted_gap))
    var lane := 1.0-smoothstep(0.3,MAX_LATERAL,maxf(lateral,predicted_lateral))
    var height := 1.0-smoothstep(0.65,MAX_VERTICAL,maxf(vertical,predicted_vertical))
    var speed_factor := clampf((-racer.linear_velocity.z-MIN_FORWARD_SPEED)/7.0,0.0,1.0)
    return nose*tail*lane*height*speed_factor

static func draft_score(racer: RigidBody3D, rivals: Array[RigidBody3D]) -> float:
    if not _eligible(racer,MIN_FORWARD_SPEED):
        return 0.0
    var best := 0.0
    for rival in rivals:
        best = maxf(best,_pair_score(racer,rival))
    return best

func tick(delta: float, racer: RigidBody3D,
        rivals: Array[RigidBody3D]) -> float:
    if not is_finite(delta) or delta <= 0.0:
        return strength
    if not _eligible(racer,MIN_FORWARD_SPEED):
        leader = null
        contact_seconds = 0.0
        strength = 0.0
        sample_remaining = 0.0
        return 0.0
    var seconds := minf(delta,0.20)
    sample_remaining -= seconds
    # One cached pair is cheap enough to validate every physics step.
    # Never award stale force or recharge for a departed/stopped leader.
    var candidate := _pair_score(racer,leader)
    if sample_remaining <= 0.0:
        sample_remaining = SAMPLE_PERIOD
        scanned_last += 1
        var best := 0.0
        var best_rival: RigidBody3D
        for rival in rivals:
            var score := _pair_score(racer,rival)
            if score <= 0.0:
                continue
            if score > best+0.0001 or (absf(score-best) <= 0.0001 and (
                    not is_instance_valid(best_rival) or rival.racer_id < best_rival.racer_id)):
                best = score
                best_rival = rival
        # Avoid oscillating between almost identical leaders in a pack.
        if candidate < LOCK_THRESHOLD or best > candidate+LEADER_SWITCH_MARGIN:
            if best_rival != leader:
                contact_seconds = 0.0
            leader = best_rival
            candidate = best
    if candidate > LOCK_THRESHOLD:
        contact_seconds = minf(1.25,contact_seconds+seconds)
    else:
        contact_seconds = 0.0
    var lock := clampf((contact_seconds-LOCK_SECONDS)/0.36,0.0,1.0)
    strength = candidate*lock
    return strength
