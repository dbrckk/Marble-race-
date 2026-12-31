extends RefCounted
## Local racecraft for the solo remix's static obstacle gardens.
## The index is built once from physical shapes, not render geometry.
## Planning evaluates reachable lateral paths and simultaneous traffic
## at a throttled cadence. No raycasts or per-frame allocation.

const SCAN_PERIOD := 0.30
const HORIZON := 0.80
const MARGIN := 0.49
const LANES := [-2.85,-1.90,-0.95,0.0,0.95,1.90,2.85]
const FORCE_LIMIT := 7.0

static func index_section(section: Node3D, center_z: float) -> Dictionary:
    var footprints: Array[Rect2] = []
    for body in section.get_children():
        if not body is StaticBody3D:
            continue
        var label: String = body.name
        if not (label.begins_with("ToyPeg") or label.begins_with("RemixPrism_") or
                label.begins_with("SlalomBlock_") or label.begins_with("AntiEdgeBaffle_") or
                label.begins_with("Chicane_")):
            continue
        for child in body.get_children():
            if not child is CollisionShape3D or child.disabled:
                continue
            var shape: Shape3D = child.shape
            var bounds := AABB()
            if shape is BoxShape3D:
                bounds = AABB(-shape.size*0.5,shape.size)
            elif shape is CylinderShape3D:
                var size := Vector3(shape.radius*2.0,shape.height,shape.radius*2.0)
                bounds = AABB(-size*0.5,size)
            elif shape is ConvexPolygonShape3D and not shape.points.is_empty():
                bounds = AABB(shape.points[0],Vector3.ZERO)
                for point in shape.points:
                    bounds = bounds.expand(point)
            else:
                continue
            var world: AABB = child.global_transform*bounds
            footprints.append(Rect2(Vector2(world.position.x,world.position.z),
                Vector2(world.size.x,world.size.z)).grow(MARGIN))
    return {"center_x":section.global_position.x,"center_z":center_z,"footprints":footprints}

static func steering(target_x: float, x: float, vx: float) -> float:
    return clampf((target_x-x)*2.8-vx*0.85,-FORCE_LIMIT,FORCE_LIMIT)

static func _project_x(origin: Vector3, velocity: Vector3, force: float, t: float) -> float:
    # Constant acceleration approximation over a short tactical window;
    # modest damping mirrors the rigid body's actual linear damping.
    return origin.x+velocity.x*t+0.5*(force-velocity.x*0.20)*t*t

static func _gap(lo: float, hi: float, other_lo: float, other_hi: float) -> float:
    return maxf(maxf(other_lo-hi,lo-other_hi),0.0)

static func _static_risk(origin: Vector3, velocity: Vector3, force: float,
        footprints: Array[Rect2]) -> float:
    var speed := maxf(-velocity.z,2.0)
    var risk := 0.0
    for rect in footprints:
        var enter := (origin.z-rect.end.y)/speed
        var leave := (origin.z-rect.position.y)/speed
        if leave < 0.0 or enter > HORIZON:
            continue
        var t0 := clampf(enter,0.0,HORIZON)
        var t1 := clampf(leave,0.0,HORIZON)
        var x0 := _project_x(origin,velocity,force,t0)
        var x1 := _project_x(origin,velocity,force,t1)
        var lo := minf(x0,x1)
        var hi := maxf(x0,x1)
        # A velocity reversal can cross an obstacle between both endpoint
        # samples. Include the exact turning point of the short forecast.
        var acceleration := force-velocity.x*0.20
        if absf(acceleration)>0.001:
            var turn_time := -velocity.x/acceleration
            if turn_time>t0 and turn_time<t1:
                var turn_x := _project_x(origin,velocity,force,turn_time)
                lo = minf(lo,turn_x)
                hi = maxf(hi,turn_x)
        var gap := _gap(lo,hi,rect.position.x,rect.end.x)
        # Within the expanded collision envelope, distinguish a grazing
        # edge from driving directly into the middle of a bumper.
        var closest := clampf(rect.get_center().x,lo,hi)
        var penetration := maxf(0.0,1.0-absf(closest-rect.get_center().x)/maxf(0.1,rect.size.x*0.5))
        risk += (maxf(0.0,0.28-gap)*2.4+penetration*2.0)*(
            1.25-0.65*t0/HORIZON)
    return risk

static func _traffic_risk(origin: Vector3, velocity: Vector3, force: float,
        neighbors: Array[Vector4]) -> float:
    var risk := 0.0
    for rival in neighbors:
        # Vector4: actual X/Z, measured X/Z velocity. Evaluate separation
        # at the same time along Z, rather than independently sweeping X.
        var dz := rival.y-origin.z
        var relative_speed := rival.w-velocity.z
        var enter := 0.0
        var leave := HORIZON
        if absf(relative_speed)>0.1:
            var start := (-2.0-dz)/relative_speed
            var end := (2.0-dz)/relative_speed
            enter = maxf(0.0,minf(start,end))
            leave = minf(HORIZON,maxf(start,end))
        elif absf(dz)>2.0:
            continue
        if enter>leave:
            continue
        # Sample the full close-approach interval. A parallel opponent
        # with equal longitudinal speed can still cut across our line.
        var peak := 0.0
        for i in range(5):
            var t := lerpf(enter,leave,float(i)*0.25)
            var longitudinal := absf(dz+relative_speed*t)
            var dx := absf(_project_x(origin,velocity,force,t)-(rival.x+rival.z*t))
            peak = maxf(peak,maxf(0.0,1.25-dx)*maxf(0.0,1.0-longitudinal/2.0)*1.8)
        risk += peak
    return risk

static func choose(own: RigidBody3D, racers: Array[RigidBody3D],
        data: Dictionary, preferred: float, base_force: float, previous: float) -> float:
    var origin := own.position
    var velocity := own.linear_velocity
    var center: float = data["center_x"]
    var footprints: Array[Rect2] = data["footprints"]
    # Gather only same-level nearby marbles once per scan, then evaluate
    # every candidate using the same snapshot. No hidden speed advantage.
    var neighbors: Array[Vector4] = []
    for rival in racers:
        if rival == own or not is_instance_valid(rival) or rival.finished or rival.eliminated or rival.freeze:
            continue
        var at := rival.position
        var speed := rival.linear_velocity
        if not at.is_finite() or not speed.is_finite() or absf(at.y-origin.y)>1.30 or (
                absf(at.z-origin.z)>10.0 or absf(at.x-origin.x)>6.0):
            continue
        neighbors.append(Vector4(at.x,at.z,clampf(speed.x,-6.0,6.0),speed.z))
    var baseline_static := _static_risk(origin,velocity,base_force,footprints)
    var baseline_traffic := _traffic_risk(origin,velocity,base_force,neighbors)
    var baseline := baseline_static+baseline_traffic
    # Do not introduce a second general overtaking controller. It only
    # intervenes when a concrete physical obstacle threatens the line;
    # nearby rivals constrain that avoidance rather than triggering it.
    if baseline_static < 0.80:
        return INF
    var best_target := INF
    var best_score := baseline-0.28
    var candidates: Array[float] = [clampf(preferred-center,-2.85,2.85),
        clampf(origin.x-center,-2.85,2.85)]
    for lane in LANES:
        candidates.append(lane)
    if is_finite(previous):
        candidates.append(clampf(previous-center,-2.85,2.85))
    for offset in candidates:
        var target := center+offset
        var force := steering(target,origin.x,velocity.x)
        var obstacle_risk := _static_risk(origin,velocity,force,footprints)
        var traffic_risk := _traffic_risk(origin,velocity,force,neighbors)
        # Never exchange an obstacle avoidance move for a worse collision
        # with another marble (including a faster rival from behind).
        if obstacle_risk > baseline_static-0.25 or traffic_risk > baseline_traffic+0.12:
            continue
        var score := obstacle_risk+traffic_risk+absf(target-origin.x)*0.075+absf(target-preferred)*0.045
        if is_finite(previous):
            score += minf(absf(target-previous),2.0)*0.045
        if score < best_score:
            best_score = score
            best_target = target
    return best_target
