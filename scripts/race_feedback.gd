extends RefCounted
## Deterministic arcade camera and collision-feedback math.
## Lightweight, allocation-free calculations in gameplay: no raycasts,
## post-processing or extra physics, suitable for 30 marbles on Android.
const FOLLOW_MIN := 3.4
const FOLLOW_MAX := 8.0
const FOV_MIN := 63.0
const FOV_MAX := 78.0
# Camera sightline must remain above actual physical crests, even on the
# higher-relief Glacier and Forge circuits. Never move a marble or collider.
const TERRAIN_LOOK_CLEARANCE := 0.95
const CAMERA_GROUND_CLEARANCE := 3.8

static func terrain_safe_focus(focus: Vector3, floor_height: float) -> Vector3:
    if not focus.is_finite() or not is_finite(floor_height):
        return focus
    return Vector3(focus.x,maxf(focus.y,
        floor_height+TERRAIN_LOOK_CLEARANCE),focus.z)

static func terrain_safe_camera(position: Vector3, floor_height: float) -> Vector3:
    if not position.is_finite() or not is_finite(floor_height):
        return position
    return Vector3(position.x,maxf(position.y,
        floor_height+CAMERA_GROUND_CLEARANCE),position.z)

static func smooth_factor(delta: float, rate: float) -> float:
    # Frame-rate-independent, avoiding abrupt jumps when Android goes
    # from 60 fps to 30 fps in a crowded hazard section.
    if not is_finite(delta) or not is_finite(rate) or delta <= 0.0 or rate <= 0.0:
        return 0.0
    return 1.0-exp(-minf(delta,0.12)*rate)

static func chase_forward_step(traveled: float, delta: float) -> float:
    # Carry continuous forward motion into the damped camera frame. Large
    # position corrections still go through the original smoothing.
    var limit := 1.5+30.0*clampf(delta,0.0,0.12)
    return traveled*0.87 if is_finite(traveled) and absf(traveled) <= limit else 0.0

const HAZARD_PREVIEW_SECONDS := 1.55
const HAZARD_MIN_PREVIEW := 9.0
const HAZARD_MAX_PREVIEW := 37.0

static func projected_lane_x(current_x: float, lateral_speed: float, eta: float) -> float:
    # Predict short-term drift while leaving room for the player's next input.
    if not is_finite(current_x) or not is_finite(lateral_speed) or not is_finite(eta):
        return current_x
    return current_x+clampf(lateral_speed,-5.0,5.0)*clampf(eta,0.0,0.40)

static func traffic_span_clear(from: Vector2, to: Vector2, first: float, last: float,
        origins: PackedVector2Array, velocities: PackedVector2Array, clearance: float) -> bool:
    # Network snapshots can arrive with different array lengths. Never read
    # past the velocity buffer or feed invalid vectors into geometry math.
    if not is_finite(first) or not is_finite(last) or not is_finite(clearance) or clearance < 0.0 or not from.is_finite() or not to.is_finite():
        return false
    if origins.size() != velocities.size():
        return false
    for i in range(origins.size()):
        var origin := origins[i]
        var speed := velocities[i]
        if not origin.is_finite() or not speed.is_finite():
            return false
        var before := from-Vector2(projected_lane_x(origin.x,speed.x,first),origin.y+speed.y*first)
        var after := to-Vector2(projected_lane_x(origin.x,speed.x,last),origin.y+speed.y*last)
        var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,before,after)
        if nearest.length_squared() < clearance*clearance:
            return false
    return true

static func hazard_preview_weight(distance: float, forward_speed: float) -> float:
    if not is_finite(distance) or not is_finite(forward_speed) or (
            distance < 0.0 or forward_speed <= 0.0):
        return 0.0
    var reach: float = clampf(
        forward_speed*HAZARD_PREVIEW_SECONDS,
        HAZARD_MIN_PREVIEW,HAZARD_MAX_PREVIEW)
    # A 3m near-field buffer prevents abrupt framing on a passed gate.
    return clampf((reach-distance)/maxf(4.0,reach*0.78),0.0,1.0)

static func finish_focus_weight(racer_z: float, clear_z: float, finish_z: float, speed: float) -> float:
    if not is_finite(racer_z) or not is_finite(clear_z) or not is_finite(finish_z) or not is_finite(speed) or racer_z <= finish_z:
        return 0.0
    return smoothstep(0.0,4.5,clear_z-racer_z)*smoothstep(4.0,16.0,speed)

static func finish_view_weight(racer_z: float, bank_exit_z: float, finish_z: float, speed: float) -> float:
    if not is_finite(racer_z) or not is_finite(bank_exit_z) or not is_finite(finish_z) or not is_finite(speed) or racer_z <= finish_z:
        return 0.0
    return (1.0-smoothstep(3.0,12.0,racer_z-bank_exit_z))*smoothstep(8.0,21.0,speed)

static func camera_pose(position: Vector3, velocity: Vector3,
    center_ahead_x: float, camera_mode: int, boosting: bool,
    hazard_distance: float, close_duel: bool = false,
    airborne_weight: float = 0.0, duel_side: float = 0.0,
    pack_pressure: float = 0.0, jump_preview: Dictionary = {},
    evasion_target := Vector3.INF) -> Dictionary:
    # Invalid physics samples must not propagate NaNs into camera transforms.
    # This is presentation-only and leaves actual marble physics untouched.
    if not position.is_finite():
        return {"position":Vector3(0.0,8.0,12.0),
            "focus":Vector3.ZERO,"fov":64.0,"pace":0.0,"risk":0.0}
    if not velocity.is_finite() or not is_finite(center_ahead_x) or (
            not is_finite(hazard_distance)):
        # Preserve the actual player location when a single sensor sample
        # fails; jumping the camera to world origin hides the race entirely.
        return {"position":position+Vector3(0.0,7.0,12.0),
            "focus":position+Vector3(0.0,0.25,-5.0),
            "fov":64.0,"pace":0.0,"risk":0.0}

    # Only genuine forward travel widens the chase framing. Sideways
    # collisions and backward rebounds must not look like acceleration.
    var forward_speed := maxf(0.0,-velocity.z)
    var pace: float = clampf((forward_speed-3.0)/19.0,0.0,1.0)
    # Chase view reacts to the actual velocity, not merely the boost button.
    # A modest high-speed pullback makes overtakes and near misses readable
    # without introducing particles, physics queries or draw calls.
    var speed_pullback: float = clampf((forward_speed-13.0)/11.0,0.0,1.0)
    # A compact preview pulls the camera up and back before a near-side
    # obstacle, without hiding the marble or exaggerating the speed.
    # Anticipation follows actual time-to-impact, not an arbitrary fixed
    # 18m bubble. At 24m/s a gate 24m away is already one second ahead;
    # at walking pace the same gate must not zoom out prematurely.
    # Pure presentation math, zero additional physics or network queries.
    var risk: float = hazard_preview_weight(hazard_distance,forward_speed)
    var bend: float = clampf(center_ahead_x-position.x,-2.4,2.4)
    var lead: float = clampf(forward_speed*0.23,0.0,4.2)
    var focus: Vector3
    var desired: Vector3
    match camera_mode:
        1:
            desired = position+Vector3(bend*0.16,12.5+pace*1.5,18.0+pace*1.8)
            focus = position+Vector3(bend*0.46,0.0,-8.0-lead*0.48)
        2:
            desired = position+Vector3(bend*0.20,19.0+pace*1.0,2.5)
            focus = position+Vector3(bend*0.38,0.0,-3.5-lead*0.36)
        _:
            var early_view := risk*smoothstep(13.0,24.0,forward_speed)
            desired = position+Vector3(
                bend*0.30,
                6.6+pace*0.75+risk+early_view*0.40+speed_pullback*0.30,
                11.6+pace*1.6+risk+speed_pullback*1.25)
            focus = position+Vector3(
                bend*0.72+clampf(velocity.x*0.10,-0.7,0.7),
                0.25,-5.6-lead*0.70-early_view*1.15)
    # Reveal more of the actual track before a high-speed hazard. This is
    # a camera-only focus adjustment: no new raycasts or physics impulses.
    # The additional lookahead is deliberately capped to keep the player
    # marble visible on small landscape Android screens.
    if camera_mode == 0 and risk > 0.0:
        var anticipation: float = risk*clampf((forward_speed-7.0)/17.0,0.0,1.0)
        focus += Vector3(bend*0.12*anticipation,0.18*anticipation,
            -2.0*anticipation)

    # Lift the chase framing gently while the REAL marble is airborne.
    # Overhead/user alternate cameras are immutable; no camera physics.
    var air: float = clampf(airborne_weight,0.0,1.0) if (
        is_finite(airborne_weight)) else 0.0
    if camera_mode == 0 and air > 0.0:
        desired += Vector3(0.0,1.15*air,0.65*air)
        # Keep the landing line in view as the marble rises.
        focus += Vector3(0.0,-0.55*air,-0.35*air)
    # A verified sustained duel gets slightly more framing room to see
    # the competing sphere. Only camera mode 0 changes; overhead/manual
    # modes retain their exact original framing and human control.
    var duel_lift: float = 0.0
    if close_duel and camera_mode == 0:
        var intensity: float = clampf((forward_speed-7.0)/13.0,0.0,1.0)
        duel_lift = 0.9*intensity
        desired += Vector3(0.0,duel_lift,1.3*intensity)
        var framing_side := clampf(duel_side,-1.0,1.0) if is_finite(duel_side) else 0.0
        focus += Vector3(0.72*framing_side*intensity,0.0,0.65*intensity)
    if camera_mode == 0 and is_finite(pack_pressure):
        # Use the existing same-deck sample to reveal the road paint.
        # Share the height allowance with the duel and fade it during jumps.
        var crowd := clampf((pack_pressure-0.25)/0.75,0.0,1.0)
        var crowd_lift := 2.20*crowd*pace*risk
        desired.y += maxf(0.0,crowd_lift-duel_lift)*(1.0-air)
    if camera_mode == 0 and jump_preview.has("weight") and jump_preview.has("landing") and (jump_preview["weight"] is float or jump_preview["weight"] is int) and jump_preview["landing"] is Vector3:
        var weight: float = jump_preview["weight"]
        var landing: Vector3 = jump_preview["landing"]
        if not is_finite(weight) or not landing.is_finite():
            weight = 0.0
        weight = clampf(weight,0.0,1.0)*(1.0-0.45*risk)
        # Reveal the landing line with a small lift and a bounded look ahead.
        # Obstacle anticipation and the player's overhead views still win.
        desired.y += 0.64*weight*(1.0-0.50*air)
        focus.x += clampf(landing.x-focus.x,-2.2,2.2)*0.30*weight
        focus.z -= clampf(focus.z-landing.z,0.0,3.0)*0.44*weight
    if camera_mode == 0 and evasion_target.is_finite():
        var approach := hazard_preview_weight(position.z-evasion_target.z,forward_speed)*(1.0-air)
        focus.x += clampf(evasion_target.x-focus.x,-2.4,2.4)*0.35*approach
        focus.z -= clampf(focus.z-evasion_target.z,0.0,4.0)*0.44*approach
        desired.y += 0.55*approach
    var fov: float = clampf(
        64.0+pace*9.0+(3.1 if boosting and forward_speed > 3.0 else 0.0)+risk*1.4+
        duel_lift*2.1+(1.5*air if camera_mode == 0 else 0.0),
        FOV_MIN,FOV_MAX)
    return {"position":desired,"focus":focus,"fov":fov,"pace":pace,"risk":risk}

# Camera-only lean reveals genuine fast lateral corrections and the
# shape of the real winding ground. Never changes collision, input, velocity
# or the two alternative user-selected camera angles. <2.6 degrees on Android.
const CAMERA_ROLL_LIMIT := 0.045

static func camera_roll(lateral_speed: float, forward_speed: float,
        bend_delta: float, camera_mode: int) -> float:
    if camera_mode != 0 or not is_finite(lateral_speed) or (
        not is_finite(forward_speed) or not is_finite(bend_delta)):
        return 0.0
    var pace: float = clampf((forward_speed-3.0)/14.0,0.0,1.0)
    var lean: float = lateral_speed*0.0025 + bend_delta*0.0050
    return -clampf(lean*pace,-CAMERA_ROLL_LIMIT,CAMERA_ROLL_LIMIT)

static func collision_kind(other: Node) -> String:
    if other is RigidBody3D:
        return "glass"
    if other is AnimatableBody3D:
        return "mechanism"
    var label: String = other.name if is_instance_valid(other) else ""
    if label.begins_with("ToyPeg") or label.begins_with("AntiEdgeBaffle") or (
        label.begins_with("Chicane_") or label.begins_with("SlalomBlock_") or
        label.begins_with("GatePost_") or label.begins_with("GlacierShoulderBlock_") or
        label.begins_with("BypassGuard_") or
        label.begins_with("PinballKicker_") or
        label.begins_with("BypassPrecisionPost_") or
        label.begins_with("AngledReboundVane_") or
        label.begins_with("RemixPrism_") or label.begins_with("RemixGate_")):
        return "bumper"
    # Track planks, jump ramps, bridges and seam floors are rolling
    # surfaces; contact against them is not automatically a heavy hit.
    return "surface"

static func impact_intensity(velocity: Vector3, other: Node) -> float:
    # Invalid replicated velocities must never leak NaN into camera shake,
    # audio volume or cooldown calculations.

    if not velocity.is_finite() or not is_instance_valid(other):
        return 0.0
    var kind: String = collision_kind(other)
    if kind == "surface":
        # Play a landing thump only after actual downward velocity, never
        # on each ground contact while rolling at high horizontal speed.
        return clampf((-velocity.y-3.0)/10.0,0.0,1.0)
    var speed: float = velocity.length()
    if kind == "glass" and other is RigidBody3D:
        var rival_velocity: Vector3 = (other as RigidBody3D).linear_velocity
        if not rival_velocity.is_finite():
            return 0.0
        speed = (velocity-rival_velocity).length()

    elif kind == "mechanism":
        speed += 1.3
    return clampf((speed-2.7)/14.0,0.0,1.0)

static func impact_axis(offset: Vector3) -> Vector3:
    # Contact recoil is mostly sideways or vertical. The small depth
    # component conveys a head-on impact without hiding the next obstacle.
    if not offset.is_finite() or offset.length_squared() < 0.0001:
        return Vector3.ZERO
    return Vector3(offset.x,offset.y*0.55,offset.z*0.35).normalized()

static func pickup_lens_surge(effect: int, remaining: float, pace: float,
        risk: float, air: float) -> float:
    # Only actual short-lived forward impulses qualify. Aegis is a
    # defensive state; a jump already has its own landing framing.
    if effect not in [0,3,4] or not is_finite(remaining) or (
            not is_finite(pace) or not is_finite(risk) or not is_finite(air)):
        return 0.0
    return 1.65*smoothstep(0.0,0.28,remaining)*clampf(pace,0.0,1.0)*(
        1.0-0.8*clampf(risk,0.0,1.0))*(1.0-clampf(air,0.0,1.0))

# Small optical response to measured acceleration and a sustained wake.
# Keep the lens budget below two degrees, suppress it in risk zones and
# airborne shots, and never compound it into the physical acceleration.
static func speed_lens_target(forward: float, previous: float, delta: float,
        draft: float, pace: float, risk: float, air: float) -> float:
    if not is_finite(forward) or not is_finite(previous) or not is_finite(delta) or (
            not is_finite(draft) or not is_finite(pace) or not is_finite(risk) or
            not is_finite(air) or delta < 0.001 or delta > 0.12 or
            absf(forward-previous) > 8.0):
        return 0.0
    var acceleration := (forward-previous)/delta
    var push := smoothstep(2.0,18.0,acceleration)*1.25
    var wake := smoothstep(0.35,0.90,draft)*0.55
    return (push+wake)*clampf(pace,0.0,1.0)*(
        1.0-clampf(risk,0.0,1.0))*(1.0-clampf(air,0.0,1.0))

static func shake_strength(intensity: float) -> float:
    if not is_finite(intensity):
        return 0.0
    return clampf(intensity*0.105,0.0,0.105)

static func feedback_interval(intensity: float) -> float:
    if not is_finite(intensity):
        return 0.19
    return lerpf(0.19,0.09,clampf(intensity,0.0,1.0))
