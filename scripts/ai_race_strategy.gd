extends RefCounted
## Lightweight deterministic line planning; never writes transforms.
## Used only for server/offline AI, never on human-controlled marbles.
const LOOKAHEAD_METERS := 22.0
const BYPASS_LOOKAHEAD := 5.8
const EARLY_LANE_OFFSET := 5.15
const BYPASS_LATERAL_FORCE := 18.0
const TRAFFIC_SCAN_PERIOD := 0.34
const TRAFFIC_AHEAD := 8.0
const TRAFFIC_WIDTH := 1.25
const TRAFFIC_HEIGHT := 1.45
const TRAFFIC_SAFE_LANE := 3.15
const GLACIER_PASS_OFFSET := 1.75
const TRAFFIC_SWITCH_MARGIN := 0.55
const PASS_REAR_REACH := 9.0
const PASS_PREDICTION := 0.42
const PASS_MIN_LEADER_GAP := 1.25
const PASS_BLOCKED_COST := 1.65

const ZONE_MECHANICS = preload("res://scripts/course_mechanics.gd")

static func temperament(racer_id: int, track: int, variation: int) -> int:
    # Three predictable driving attitudes, redistributed per track/rematch:
    # 0 defensive, 1 balanced, 2 opportunistic. No random client input.
    return posmod(racer_id*7 + track*5 + variation*4,3)

# Distinct driving responses within the already safe passing window.
# Defensive bots commit gradually; opportunists respond a little sooner.
# The same racer changes attitude with the actual biome and rematch.
static func traffic_response(racer_id: int, temperament_id: int) -> Vector2:
    var attitude := clampi(temperament_id,0,2)
    var interval := TRAFFIC_SCAN_PERIOD+float(posmod(racer_id,4))*0.05
    interval += [0.04,0.0,-0.025][attitude]
    return Vector2(clampf(interval,0.31,0.55),[3.9,4.5,5.0][attitude])

# Distance to the entire lateral sweep, not merely its two endpoints.
# A rival can cross a lane completely between the existing 0.42s samples.
static func swept_lane_gap(target_x: float, start_x: float, end_x: float) -> float:
    return absf(target_x-clampf(target_x,minf(start_x,end_x),maxf(start_x,end_x)))

static func _lane_occupancy(target_x: float, own: RigidBody3D,
    rivals: Array[RigidBody3D], sweep_crossings := false) -> float:
    if not is_instance_valid(own) or not is_finite(target_x) or (
            not own.position.is_finite() or not own.linear_velocity.is_finite()):
        return INF
    var penalty := 0.0
    var origin := own.position
    var own_speed_z := own.linear_velocity.z
    for other in rivals:
        if other == own or not is_instance_valid(other) or (
            other.finished or other.eliminated):
            continue
        var other_at := other.position
        var other_speed := other.linear_velocity
        if not other_at.is_finite() or not other_speed.is_finite() or (
                absf(other_at.y-origin.y) > TRAFFIC_HEIGHT):
            continue
        var behind := other_at.z-origin.z
        var dz := absf(behind)
        var closing_speed := own_speed_z-other_speed.z
        if dz > 5.5 and (not sweep_crossings or behind <= 0.0 or (
                behind > PASS_REAR_REACH or closing_speed <= 2.0)):
            continue
        # Keep the established Glacier entry threshold. Committed passes
        # and side-duel escapes use the same predicted longitudinal gap
        # as normal overtakes, so a fast rear rival cannot be ignored.
        if sweep_crossings:
            dz = swept_lane_gap(0.0,behind,
                behind-clampf(closing_speed,-20.0,20.0)*PASS_PREDICTION)
        var current_dx: float = absf(other_at.x-target_x)
        var predicted_x: float = other_at.x+clampf(
            other_speed.x,-5.0,5.0)*PASS_PREDICTION
        var future_dx: float = absf(predicted_x-target_x)
        var dx: float = minf(current_dx,future_dx)
        if sweep_crossings:
            # A sideways rival can cross the line between both samples.
            dx = swept_lane_gap(target_x,other_at.x,predicted_x)
        if dx < 1.10:
            penalty += (1.10-dx)*2.4*(
                1.0-clampf(dz/5.5,0.0,1.0))
            # A faster racer approaching from behind has right of way.
            # Avoid cutting across their lane even if they are still
            # several metres back. Uses only existing velocity snapshots.
            if behind > 0.0 and closing_speed > 2.0:
                var time_to_contact: float = behind/closing_speed
                penalty += (1.10-dx)*clampf(
                    (1.5-time_to_contact)/1.5,0.0,1.0)*4.5
    return penalty


# A rival cutting laterally into the same narrow racing corridor deserves
# a measured evasive line. Read existing velocity snapshots only during the
# already throttled AI traffic scan; never change a player's input, velocity,
# body position, or checkpoint/finish state.
const DUEL_Z_WINDOW := 2.4
const DUEL_Y_WINDOW := 1.25
const DUEL_FUTURE_SECONDS := 0.38
const DUEL_SEPARATION := 1.02
const DUEL_YIELD := 1.35

static func side_duel_safe_lane(own: RigidBody3D,
    rivals: Array[RigidBody3D], preferred_offset: float,
    center_x: float) -> float:
    var preferred: float = clampf(preferred_offset,
        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE) if is_finite(preferred_offset) else 0.0
    if not is_instance_valid(own) or not is_finite(center_x):
        return preferred
    var origin := own.position
    var own_speed_x := own.linear_velocity.x
    if not origin.is_finite() or not own.linear_velocity.is_finite():
        return preferred
    var best_lane := preferred
    var best_urgency := INF
    var best_id := 2147483647
    for other in rivals:
        if not is_instance_valid(other) or other == own or (
            other.finished or other.eliminated or other.freeze):
            continue
        var other_at := other.position
        if not other_at.is_finite() or not other.linear_velocity.is_finite():
            continue
        var relative_z := other_at.z-origin.z
        var dz := absf(relative_z)
        if dz > DUEL_Z_WINDOW or absf(other_at.y-origin.y) > DUEL_Y_WINDOW:
            continue
        var dx: float = other_at.x-origin.x
        if absf(dx) < 0.72 or absf(dx) > 2.75:
            continue
        var relative_x_speed: float = other.linear_velocity.x-own_speed_x
        # If lateral separation will not close, a harmless parallel duel
        # cannot make the bot suddenly weave or obstruct the human.
        if relative_x_speed*signf(dx) > -0.45:
            continue
        var projected_dx: float = dx+clampf(relative_x_speed,-6.0,6.0)*(
            DUEL_FUTURE_SECONDS)
        if swept_lane_gap(0.0,dx,projected_dx) >= DUEL_SEPARATION:
            continue
        var alternative: float = clampf(preferred-signf(dx)*DUEL_YIELD,
            -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
        # Yield only if the proposed lane opens useful physical space
        # relative to the rival, within the existing rail margins.
        var current_gap: float = absf(other_at.x-(center_x+preferred))
        var improved_gap: float = absf(other_at.x-(center_x+alternative))
        if improved_gap >= current_gap+0.45 and (
            absf(alternative-preferred) >= 0.55):
            # Choose the most imminent same-deck threat, not whichever
            # rival happens to occupy the first slot in the roster.
            var time_to_touch := maxf(0.0,absf(dx)-DUEL_SEPARATION)/maxf(0.45,
                -relative_x_speed*signf(dx))
            # Ignore a lateral crossing if longitudinal separation will
            # already be sufficient at the actual predicted touch time.
            var contact_z := relative_z+clampf(
                other.linear_velocity.z-own.linear_velocity.z,-24.0,24.0)*time_to_touch
            if absf(contact_z) > DUEL_Z_WINDOW:
                continue
            var urgency := time_to_touch+absf(contact_z)*0.055
            if urgency < best_urgency-0.0001 or (
                    absf(urgency-best_urgency) <= 0.0001 and other.racer_id < best_id):
                best_urgency = urgency
                best_id = other.racer_id
                best_lane = alternative
    if best_id == 2147483647:
        return preferred
    # Do not evade one rival by driving directly into another occupied
    # corridor. This scan happens only for an already detected threat.
    var escape_risk := _lane_occupancy(center_x+best_lane,own,rivals,true)
    var current_risk := _lane_occupancy(center_x+preferred,own,rivals,true)
    return best_lane if escape_risk <= current_risk+0.35 else preferred

# Peak of two simultaneous triangular proximity weights. Clip to the
# interval where both are positive, then split at their zero crossings.
# Each piece is quadratic: the peak is an endpoint or its exact vertex.
static func _sweep_interval(start: float, change: float, width: float,
        interval: Vector2) -> Vector2:
    if absf(change)<0.00001:
        return interval if absf(start)<width else Vector2(1.0,0.0)
    var a := (-width-start)/change
    var b := (width-start)/change
    return Vector2(maxf(interval.x,minf(a,b)),minf(interval.y,maxf(a,b)))

static func _joint_proximity_value(dx: float, dz: float) -> float:
    return maxf(0.0,1.10-absf(dx))*maxf(0.0,1.0-absf(dz)/5.5)

static func _joint_piece(dx: float, vx: float, dz: float, vz: float,
        first: float, last: float) -> float:
    var peak := maxf(_joint_proximity_value(dx+vx*first,dz+vz*first),
        _joint_proximity_value(dx+vx*last,dz+vz*last))
    var middle := (first+last)*0.5
    var x_sign := 1.0 if dx+vx*middle>=0.0 else -1.0
    var z_sign := 1.0 if dz+vz*middle>=0.0 else -1.0
    var a := -x_sign*vx
    var b := -z_sign*vz/5.5
    if a*b < -0.000001:
        var vertex := -(a*(1.0-z_sign*dz/5.5)+b*(1.10-x_sign*dx))/(2.0*a*b)
        if vertex>first and vertex<last:
            peak = maxf(peak,_joint_proximity_value(dx+vx*vertex,dz+vz*vertex))
    return peak

static func synchronized_lane_risk(target_x: float, start_x: float, end_x: float,
        start_z: float, end_z: float) -> float:
    var dx := start_x-target_x
    var vx := end_x-start_x
    var vz := end_z-start_z
    var interval := _sweep_interval(dx,vx,1.10,Vector2(0.0,1.0))
    interval = _sweep_interval(start_z,vz,5.5,interval)
    if interval.x>interval.y:
        return 0.0
    var split_x := clampf(-dx/vx,interval.x,interval.y) if absf(vx)>0.00001 else interval.y
    var split_z := clampf(-start_z/vz,interval.x,interval.y) if absf(vz)>0.00001 else interval.y
    var low := minf(split_x,split_z)
    var high := maxf(split_x,split_z)
    return 2.4*maxf(_joint_piece(dx,vx,start_z,vz,interval.x,low),
        maxf(_joint_piece(dx,vx,start_z,vz,low,high),
            _joint_piece(dx,vx,start_z,vz,high,interval.y)))

static func traffic_lane(own: RigidBody3D, rivals: Array[RigidBody3D],
    center_x: float, preferred_offset: float, temperament_id: int,
    previous_offset: float = 0.0, synchronized := false) -> float:
    # Called at most 3x/s per AI, *only* by the authoritative simulator.
    # Compare two physical side corridors before choosing an overtaking line.
    # Do not apply any impulses or manipulate positions/finishing times here.
    var preferred: float = clampf(preferred_offset,
        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE) if is_finite(preferred_offset) else 0.0
    if not is_instance_valid(own) or not is_finite(center_x) or (
            not own.position.is_finite() or not own.linear_velocity.is_finite()):
        return preferred
    var desired_x: float = center_x+preferred
    var leader: RigidBody3D = null
    var nearest_gap := INF
    var origin := own.position
    var own_speed_z := own.linear_velocity.z
    for other in rivals:
        if other == own or not is_instance_valid(other) or (
            other.finished or other.eliminated):
            continue
        var other_at := other.position
        if not other_at.is_finite() or not other.linear_velocity.is_finite():
            continue
        var ahead := origin.z-other_at.z
        if ahead < 0.65 or ahead > TRAFFIC_AHEAD:
            continue
        if absf(other.position.y-own.position.y) > TRAFFIC_HEIGHT:
            continue
        # Account for a leader already drifting across our intended line.
        # Predict a short lateral window from real rigid-body velocities;
        # a static snapshot alone misses many side-to-side collisions.
        var future_x: float = other.position.x+clampf(
            other.linear_velocity.x,-5.0,5.0)*0.42
        if swept_lane_gap(desired_x,other.position.x,future_x) > TRAFFIC_WIDTH:
            continue
        # A faster marble approaching from behind is not an obstruction.
        var speed_gain: float = other.linear_velocity.z-own_speed_z
        if speed_gain < 0.4 and ahead > 2.5:
            continue
        if ahead < nearest_gap-0.001 or (
                absf(ahead-nearest_gap) <= 0.001 and is_instance_valid(leader) and other.racer_id < leader.racer_id):
            leader = other
            nearest_gap = ahead
    if leader == null:
        return side_duel_safe_lane(own,rivals,preferred,center_x)
    # Keep both choices inside the physical rail margins: close-to-wall
    # candidates are penalized even if their projected path looks empty.
    var lead_offset: float = leader.position.x-center_x
    # Leave room for the leader's entire near-term lateral sweep, not
    # just its current position. Never aim into a drifting leader.
    var projected_offset: float = lead_offset+clampf(leader.linear_velocity.x,-5.0,5.0)*PASS_PREDICTION
    var left: float = clampf(minf(lead_offset,projected_offset)-1.55,-TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    var right: float = clampf(maxf(lead_offset,projected_offset)+1.55,-TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    var cautious: float = [1.0,0.65,0.38][clampi(temperament_id,0,2)]
    # Evaluate both corridors in a single pass over the 30-racer field.
    # Reuse the same predicted rival position and relative speed instead
    # of scanning all bodies twice per traffic decision.
    var lane_penalties := Vector2.ZERO
    var left_x: float = center_x+left
    var right_x: float = center_x+right
    # Clamping a candidate at the outside rail may leave it alongside
    # the leader rather than beyond the leader's physical width.
    var left_fits := minf(lead_offset,projected_offset)-left >= PASS_MIN_LEADER_GAP
    var right_fits := right-maxf(lead_offset,projected_offset) >= PASS_MIN_LEADER_GAP
    for other in rivals:
        if other == own or not is_instance_valid(other) or (
            other.finished or other.eliminated):
            continue
        var other_at := other.position
        var other_velocity := other.linear_velocity
        if not other_at.is_finite() or not other_velocity.is_finite() or (
                absf(other_at.y-origin.y) > TRAFFIC_HEIGHT):
            continue
        var behind: float = other_at.z-origin.z
        var dz := absf(behind)
        var closing_speed := own_speed_z-other_velocity.z
        # A fast rear rival outside the old 5.5m scan can still reach
        # the passing line before its next cached steering decision.
        if dz > 5.5 and (behind <= 0.0 or behind > PASS_REAR_REACH or closing_speed <= 2.0):
            continue
        var future_x: float = other_at.x+clampf(other_velocity.x,-5.0,5.0)*PASS_PREDICTION
        var future_z := behind-clampf(closing_speed,-20.0,20.0)*PASS_PREDICTION
        var gap := swept_lane_gap(0.0,behind,future_z)
        var proximity: float = 1.0-clampf(gap/5.5,0.0,1.0)
        var rear_risk: float = 0.0
        if behind > 0.0 and closing_speed > 2.0:
            rear_risk = clampf((1.5-behind/closing_speed)/1.5,
                0.0,1.0)*4.5
        if synchronized:
            # Ordinary occupancy must be simultaneous. Do not combine a
            # lateral near miss now with a longitudinal approach later.
            # The fast-rear right of way stays deliberately conservative.
            lane_penalties.x += synchronized_lane_risk(left_x,other_at.x,future_x,behind,future_z)
            lane_penalties.y += synchronized_lane_risk(right_x,other_at.x,future_x,behind,future_z)
            if rear_risk>0.0:
                lane_penalties.x += maxf(0.0,1.10-swept_lane_gap(left_x,other_at.x,future_x))*rear_risk
                lane_penalties.y += maxf(0.0,1.10-swept_lane_gap(right_x,other_at.x,future_x))*rear_risk
            continue
        # Evaluate lateral occupancy only during the longitudinal proximity
        # window. Keep the full sweep for fast rear traffic as a conservative
        # right-of-way guard beyond the short prediction horizon.
        var sweep_start := other_at.x
        var sweep_end := future_x
        if rear_risk <= 0.0:
            var longitudinal_delta := future_z-behind
            if absf(longitudinal_delta)>0.001:
                var t0 := (-5.5-behind)/longitudinal_delta
                var t1 := (5.5-behind)/longitudinal_delta
                var enter := maxf(0.0,minf(t0,t1))
                var leave := minf(1.0,maxf(t0,t1))
                if enter>leave:
                    continue
                sweep_start = lerpf(other_at.x,future_x,enter)
                sweep_end = lerpf(other_at.x,future_x,leave)
        var dx_left: float = swept_lane_gap(left_x,sweep_start,sweep_end)
        var dx_right: float = swept_lane_gap(right_x,sweep_start,sweep_end)
        if dx_left < 1.10:
            lane_penalties.x += (1.10-dx_left)*(
                2.4*proximity+rear_risk)
        if dx_right < 1.10:
            lane_penalties.y += (1.10-dx_right)*(
                2.4*proximity+rear_risk)
    # A packed field is not an invitation to force a pass. Hold the
    # actual current corridor until the next already scheduled scan.
    # This avoids entering another marble's line, without changing speed
    # limits or overriding existing obstacle/shortcut steering.
    var left_blocked := not left_fits or lane_penalties.x >= PASS_BLOCKED_COST
    var right_blocked := not right_fits or lane_penalties.y >= PASS_BLOCKED_COST
    if left_blocked and right_blocked:
        return clampf(origin.x-center_x,-TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    if left_blocked:
        return right
    if right_blocked:
        return left
    var left_cost: float = absf(left-preferred)*cautious+(
        absf(left)/TRAFFIC_SAFE_LANE)*0.45+lane_penalties.x
    var right_cost: float = absf(right-preferred)*cautious+(
        absf(right)/TRAFFIC_SAFE_LANE)*0.45+lane_penalties.y
    # Keep the previous overtaking side unless the opposite corridor is
    # meaningfully safer. This hysteresis avoids oscillating left/right on
    # successive traffic scans while the same leader remains ahead.
    var previous: float = clampf(previous_offset,
        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE) if is_finite(previous_offset) else preferred
    # Do not let passing hysteresis retain a corridor with a clearly
    # imminent occupant when the opposite lane is genuinely safer.
    if absf(previous-left) < 0.95 and (
        left_cost <= right_cost+TRAFFIC_SWITCH_MARGIN):
        return left
    if absf(previous-right) < 0.95 and (
        right_cost <= left_cost+TRAFFIC_SWITCH_MARGIN):
        return right
    # Stable tie-break preserves different AI personalities without RNG.
    var choose_left: bool = left_cost < right_cost if (
        absf(left_cost-right_cost) > 0.01) else own.racer_id%2 == 0
    return left if choose_left else right



# All three biomes have meaningful racing-line zones: earn genuine speed on
# Woodland, preserve grip on Glacier and avoid a Forge eruption at ARRIVAL.
# Five static stations are read from the actual built layout, not an invented
# map or an extra per-racer physics query. Only authoritative AI uses this.
const ZONE_LOOKAHEAD := 14.0
const ZONE_MIN_DISTANCE := -0.8
const ZONE_AVOID_MARGIN := 0.58

static func biome_zone_safe_lane(mechanics: Node3D, own_z: float,
    speed_z: float, preferred_offset: float, temperament_id: int) -> float:
    var preferred: float = clampf(preferred_offset,
        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    if not is_instance_valid(mechanics) or not is_instance_valid(mechanics.game):
        return preferred
    var course: int = mechanics.track_id
    if (course == 0 and temperament_id != 2) or (course == 1 and temperament_id != 0):
        return preferred

    var zones: Array[Node3D] = mechanics.zones
    for index in range(zones.size()):
        # The physical zones are built at these fixed Z positions in this order.
        var dz: float = own_z-ZONE_MECHANICS.ZONE_Z[index]
        if dz > ZONE_LOOKAHEAD:
            break
        if dz < ZONE_MIN_DISTANCE or not is_instance_valid(zones[index]):
            continue

        var offset: float = ZONE_MECHANICS.lane_offset(index,course,mechanics.variation)
        var clearance: float = absf(preferred-offset)
        match course:
            0:
                # Opportunists must still touch the strip to earn its impulse.
                if dz >= 2.0 and clearance < 2.8:
                    return clampf(offset-signf(offset)*0.63,
                        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
            1:
                var margin := ZONE_MECHANICS.ZONE_WIDTH*0.5+ZONE_AVOID_MARGIN
                if clearance < margin:
                    return clampf(offset-signf(offset)*margin,
                        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
            2:
                if clearance < 1.95:
                    # Consider the complete crossing interval rather than
                    # only its center. A vent can ignite while the bot is
                    # already over it, or still be hot on its leading edge.
                    var speed := clampf(-speed_z,6.0,24.0)
                    var depth: float = sqrt(ZONE_MECHANICS.VENT_RADIUS_SQUARED)
                    var contact: float = mechanics.vent_contact_eta(
                        index,mechanics.race_clock,speed,dz,depth)
                    if is_finite(contact):
                        return clampf(offset-signf(offset)*2.55,
                            -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    return preferred


# The returning deck is already close to track height before the rider is
# in the bot's lane. Forecast when those paths first come within one lane.
static func glacier_merge_drive(own: RigidBody3D, rivals: Array[RigidBody3D],
        route: Node3D, drive_force: float) -> float:
    var entries: Dictionary = route.entered
    var bridge_side: float = route.side
    var exit_z: float = route.EXIT_Z
    var origin := own.position
    var velocity := own.linear_velocity
    var speed := -velocity.z
    # Racers are indexed by slot in the authoritative race roster.
    for slot: int in entries:
        if slot < 0 or slot >= rivals.size():
            continue
        var other := rivals[slot]
        if not is_instance_valid(other) or other.freeze or other.finished or other.eliminated or (
                not other.is_player and not other.network_controlled):
            continue
        var other_at := other.position
        if other_at.z > exit_z+2.0 or absf(other_at.y-origin.y) > TRAFFIC_HEIGHT:
            continue
        var lateral_gap := (other_at.x-origin.x)*bridge_side
        var other_velocity := other.linear_velocity
        var inward_speed := (velocity.x-other_velocity.x)*bridge_side
        if lateral_gap <= 0.0 or inward_speed < 1.6:
            continue
        var time_to_merge := maxf(0.0,(lateral_gap-1.0)/inward_speed)
        if time_to_merge > 0.48:
            continue
        var gap := origin.z-other_at.z
        var other_speed := -other_velocity.z
        var closing := speed-other_speed
        var merge_gap := gap-closing*time_to_merge
        # Do not brake a bot that will already be through the crossing.
        if gap <= 0.65 or closing <= 0.75 or merge_gap < -0.70 or merge_gap > 2.4:
            continue
        # Leave room as the second line converges, with a bounded force.
        var safe_speed := maxf(1.0,other_speed+(gap-2.0)/maxf(0.24,time_to_merge))
        drive_force = minf(drive_force,maxf(-22.0,(safe_speed-speed)*10.0))
    return drive_force

# A late cut-in can leave a passing bot alongside the bridge rider.
# Detect closing paths before the ordinary lane occupancy scan runs again.
static func glacier_pass_cut_in(own: RigidBody3D, rivals: Array[RigidBody3D],
        entries: Dictionary, target_x: float) -> RigidBody3D:
    var origin := own.position
    for slot: int in entries:
        if slot < 0 or slot >= rivals.size():
            continue
        var rider := rivals[slot]
        if not is_instance_valid(rider) or rider == own or rider.freeze or rider.finished or (
                rider.eliminated or (not rider.is_player and not rider.network_controlled)):
            continue
        var rider_at := rider.position
        var lateral := rider_at.x-target_x
        var inward_speed := -signf(lateral)*rider.linear_velocity.x
        var gap: float = origin.z-rider_at.z
        if gap < -0.9 or gap > 5.0 or absf(rider_at.y-origin.y) > TRAFFIC_HEIGHT:
            continue
        if absf(lateral) > 0.7 and inward_speed >= 1.0 and absf(lateral)-inward_speed*0.42 < 0.85:
            return rider
    return null


# Track the nearest same-level rival in the bot's current line. The
# caller scans at the ordinary traffic cadence and keeps the body reference
# so closing distance and relative speed can be checked every physics tick.
static func glacier_return_leader(own: RigidBody3D, rivals: Array[RigidBody3D],
        return_x := INF) -> RigidBody3D:
    var nearest: RigidBody3D
    var nearest_gap := 10.0
    var origin := own.position
    for other in rivals:
        if other == own or not is_instance_valid(other) or (
            other.finished or other.eliminated or other.freeze):
            continue
        var other_at := other.position
        var ahead := origin.z-other_at.z
        if ahead > 0.0 and ahead < nearest_gap and _glacier_lane_contains(origin,other_at,return_x):
            nearest_gap = ahead
            nearest = other
    return nearest

static func glacier_leader_in_line(own: RigidBody3D, other: RigidBody3D,
        return_x := INF) -> bool:
    if other == own or other.finished or other.eliminated or other.freeze:
        return false
    var origin := own.position
    var other_at := other.position
    return origin.z-other_at.z > 0.0 and _glacier_lane_contains(origin,other_at,return_x)

static func _glacier_lane_contains(origin: Vector3, other_at: Vector3, return_x: float) -> bool:
    var line_x := origin.x
    if is_finite(return_x):
        line_x = clampf(other_at.x,minf(line_x,return_x),maxf(line_x,return_x))
    return absf(other_at.y-origin.y) <= TRAFFIC_HEIGHT and absf(other_at.x-line_x) < 1.15

static func glacier_return_pass_is_clear(own: RigidBody3D, rivals: Array[RigidBody3D],
        leader: RigidBody3D, center_x: float, shutter_side: float,
        passing: bool, resuming: bool) -> bool:
    var target_x := center_x-shutter_side*GLACIER_PASS_OFFSET
    if not passing and (not is_instance_valid(leader) or
            absf(leader.position.x-target_x) < 1.30):
        return false
    if not passing:
        var closing_speed: float = leader.linear_velocity.z-own.linear_velocity.z
        if resuming:
            # A trailing bot stays in line while the bot it is following
            # moves out. The committed bot can finish its lane change.
            if leader.glacier_pass_remaining > 0.0:
                return false
            # A bot matching its leader's speed has already slowed down.
            # A short gap still makes a pass worthwhile once the line opens.
            if own.position.z-leader.position.z > 2.8 or closing_speed < -1.0:
                return false
        elif closing_speed < 5.0:
            return false
    return _lane_occupancy(target_x,own,rivals,passing) < 0.72

# The timed gate moves during a marble's approach. Evaluate where the *real
# collidable body* will be at arrival, rather than dodging its current mesh.
# Return the preferred offset unchanged when the line remains safe. This is
# used only by server/offline AI after the shortcut merges; players always
# keep full manual steering authority.
const GATE_LOOKAHEAD := 20.0
# Maintain the avoidance line through the collider's full longitudinal
# footprint. Otherwise a bot snaps back to its original lane at 1m and
# clips the moving gate precisely as its marble reaches the obstacle.
const GATE_MIN_DISTANCE := -1.25
const GATE_CLEARANCE := 1.80
const GATE_ESCAPE_CLEARANCE := 2.35

static func timed_gate_safe_lane(director: Node3D, own_z: float,
    own_speed_z: float, elapsed: float, preferred_offset: float) -> float:
    var preferred: float = clampf(preferred_offset,
        -TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    if not is_instance_valid(director) or not is_instance_valid(director.game):
        return preferred
    var speed: float = clampf(-own_speed_z,6.0,24.0)
    for index in range(director.obstacles.size()):
        var gate_z: float = director.event_z(index)
        var distance: float = own_z-gate_z
        if distance < GATE_MIN_DISTANCE or distance > GATE_LOOKAHEAD:
            continue
        var arrive_at: float = elapsed+distance/speed
        var obstacle_offset: float = director.blocking_lane_offset_at(index,arrive_at,gate_z)
        if obstacle_offset == INF or absf(preferred-obstacle_offset) >= GATE_CLEARANCE:
            # This timed collider will not intersect the chosen line.
            # Other upcoming colliders may still need avoidance.
            continue
        # Passing on the interior side of a timed gate leaves the outer
        # shoulder free, avoids the physical edge shutters and respects rails.
        var safe_offset: float = obstacle_offset-signf(obstacle_offset)*(
            GATE_ESCAPE_CLEARANCE)
        return clampf(safe_offset,-TRAFFIC_SAFE_LANE,TRAFFIC_SAFE_LANE)
    return preferred


static func pursue_bypass(z: float, entered: bool, entry_z: float,
    exit_z: float, entry_window: float) -> bool:
    if z >= entry_z+LOOKAHEAD_METERS or z <= exit_z-4.0:
        return false
    # Once the entry portal is behind a bot that did not make the fork,
    # abandon the impossible road instead of hitting the outer railing.
    return entered or z >= entry_z-entry_window+1.0

static func bypass_target_x(road: Node3D, z: float) -> float:
    var aim_z: float = maxf(road.EXIT_Z,z-BYPASS_LOOKAHEAD)
    if z > road.ENTRY_Z+4.0:
        # Get into position inside the rails, rather than aiming through a
        # closed barrier before the opening appears.
        # On Glacier's low-grip approach, build lane commitment earlier,
        # but stay under the actual 6.16 m interior rail clearance.
        var approach_offset: float = EARLY_LANE_OFFSET+(
            0.60 if road.course_id == 1 else 0.0)
        return road.stage.track_center_at(aim_z)+float(road.side)*approach_offset
    return road.point_at(aim_z).x

static func inside_shortcut_gate(road: Node3D, position: Vector3) -> bool:
    # The center rail has a genuine opening in section 5, and this is
    # the only place a shortcut bot may temporarily pass the usual 4.7m
    # inward-recovery threshold. The solid world still decides movement.
    if position.z > road.ENTRY_Z+5.0 or position.z < road.ENTRY_Z-road.ENTRY_WINDOW:
        return false
    var relative: float = float(road.side)*(
        position.x-road.stage.track_center_at(position.z))
    return relative > 3.20 and relative < 9.20

static func bypass_steering(target_x: float, current_x: float,
    side_velocity: float, on_ice: bool = false) -> float:
    # A deterministic racing-line skill, never position manipulation.
    # Glacier specialists need human-like steering strength to counter
    # reduced grip and make the very short *real* opening in time.
    var displacement: float = target_x-current_x
    var gain: float = 5.0 if on_ice else 3.25
    var damping: float = 0.85 if on_ice else 1.05
    var force_limit: float = 27.0 if on_ice else BYPASS_LATERAL_FORCE
    return clampf(displacement*gain-side_velocity*damping,
        -force_limit,force_limit)

static func baffle_dodge(position: Vector3, center_x: float) -> float:
    # Physical outer shutters begin around relative |x|=3.8. A modest
    # inward force when approaching one prevents repeated rail pinning.
    # O(1) by exploiting the repeatable 12m module grid.
    var relative_x: float = position.x-center_x
    if absf(relative_x) < 3.1:
        return 0.0
    var nearest_section: int = clampi(
        int(round((8.0-position.z)/12.0)),1,14)
    var strongest := 0.0
    for section in range(maxi(1,nearest_section-1),mini(15,nearest_section+2)):
        var section_z: float = 8.0-float(section)*12.0
        var shutter_z: float = section_z + (3.75 if relative_x < 0.0 else -3.75)
        var distance: float = position.z-shutter_z
        if distance >= 0.0 and distance <= 9.0:
            strongest = maxf(strongest,1.0-distance/9.0)
    return -signf(relative_x)*7.5*strongest
