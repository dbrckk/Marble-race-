extends RefCounted
## Local racecraft for the solo remix's physical obstacle gardens and motors.
## The index is built once from physical shapes, not render geometry.
## Planning evaluates reachable lateral paths and simultaneous traffic
## at a throttled cadence. No raycasts or per-frame allocation.

const Remix = preload("res://scripts/course_remix.gd")
const Dynamics = preload("res://scripts/course_mechanics.gd")
const Strategy = preload("res://scripts/ai_race_strategy.gd")
const MOTION_STEPS := 8

const SCAN_PERIOD := 0.30
const HORIZON := 0.80
const MARGIN := 0.49
const LANES := [-2.85,-1.90,-0.95,0.0,0.95,1.90,2.85]
const FORCE_LIMIT := 7.0

static func index_section(section: Node3D, center_z: float) -> Dictionary:
    var footprints: Array[Rect2] = []
    var motors: Array[Dictionary] = []
    for body in section.get_children():
        if body is AnimatableBody3D:
            _index_motor(body,motors)
            continue
        if not body is StaticBody3D:
            continue
        var label: String = body.name
        if not (label.begins_with("ToyPeg") or label.begins_with("RemixPrism_") or
                label.begins_with("SlalomBlock_") or label.begins_with("AntiEdgeBaffle_") or
                label.begins_with("Chicane_") or label.begins_with("GatePost_")):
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
    return {"center_x":section.global_position.x,"center_z":center_z,
        "footprints":footprints,"motors":motors}

# Collect real shape vertices in motor-local coordinates once. The spinner's
# two arms remain independent, avoiding a fictitious solid square.
static func _index_motor(body: AnimatableBody3D, motors: Array[Dictionary]) -> void:
    var kind: String = body.get_meta("motion_kind","")
    if kind not in ["remix_gate","spinner","hammer"]:
        return
    var rate: float = body.get_meta("spin_speed",0.0) if kind == "spinner" else body.get_meta("speed",0.0)
    var amplitude: float = body.get_meta("yaw_amplitude",0.0) if kind == "remix_gate" else 0.65
    var angular_speed := absf(rate)*(1.0 if kind == "spinner" else amplitude)
    for child in body.get_children():
        if not child is CollisionShape3D or child.disabled:
            continue
        var local := PackedVector3Array()
        if child.shape is BoxShape3D:
            var half: Vector3 = child.shape.size*0.5
            for x in [-1.0,1.0]:
                for y in [-1.0,1.0]:
                    for z in [-1.0,1.0]:
                        local.append(Vector3(x,y,z)*half)
        elif child.shape is ConvexPolygonShape3D:
            local = child.shape.points
        else:
            continue
        var points := PackedVector3Array()
        var reach := 0.0
        for vertex in local:
            var point: Vector3 = child.transform*vertex
            points.append(point)
            reach = maxf(reach,point.length())
        if points.size()<3:
            continue
        motors.append({"kind":kind,"origin":body.global_position,"points":points,
            "rate":rate,"phase":float(body.get_meta("phase",0.0)),
            "amplitude":amplitude,"pitch":float(body.get_meta("base_pitch",0.0)),
            "reach":reach,"tip_speed":reach*angular_speed})

static func motor_basis(motor: Dictionary, clock: float) -> Basis:
    var rate: float = motor["rate"]
    var amplitude: float = motor["amplitude"]
    var phase: float = motor["phase"]
    match motor["kind"]:
        "remix_gate":
            return Remix.gate_basis(motor["pitch"],amplitude,rate,phase,clock)
        "spinner":
            return Basis(Vector3.UP,fposmod(clock*rate,TAU))
        _:
            return Basis(Vector3.BACK,sin(clock*rate+phase)*amplitude)

# Forecast each moving collider once per tactical scan, not per candidate.
# The midpoint polygon is widened by the maximum angular travel until
# either interval edge (plus one physics tick of synchronization tolerance).
static func _motion_forecast(origin: Vector3, velocity: Vector3,
        motors: Array[Dictionary], clock: float, course: Node3D) -> Array[Dictionary]:
    var forecast: Array[Dictionary] = []
    var step := HORIZON/float(MOTION_STEPS)
    for motor in motors:
        var pivot: Vector3 = motor["origin"]
        var reach: float = motor["reach"]+MARGIN
        if pivot.z-reach>origin.z or pivot.z+reach<origin.z+velocity.z*HORIZON:
            continue
        var margin: float = MARGIN+motor["tip_speed"]*(step*0.5+1.0/60.0)+0.02
        var frames: Array[Dictionary] = []
        for i in range(MOTION_STEPS):
            var t := (float(i)+0.5)*step
            var basis := motor_basis(motor,clock+t)
            var plane := PackedVector2Array()
            var bounds := Rect2()
            var low_y := INF
            var high_y := -INF
            for vertex in motor["points"]:
                var world: Vector3 = pivot+basis*vertex
                var at := Vector2(world.x,world.z)
                bounds = Rect2(at,Vector2.ZERO) if plane.is_empty() else bounds.expand(at)
                plane.append(at)
                low_y = minf(low_y,world.y)
                high_y = maxf(high_y,world.y)
            var z := origin.z+velocity.z*t
            if z<bounds.position.y-margin-absf(velocity.z)*step*0.5 or (
                    z>bounds.end.y+margin+absf(velocity.z)*step*0.5):
                continue
            # A descending ground-level racer sees the actual projected
            # hull, while an elevated hammer cannot create an invisible wall.
            var predicted_y: float = course.height_at(z)+clampf(
                origin.y-course.height_at(origin.z),0.10,1.30)
            if predicted_y<low_y-margin-0.35 or predicted_y>high_y+margin+0.35:
                continue
            var hull := Geometry2D.convex_hull(plane)
            if hull.size()>3:
                frames.append({"t":t,"hull":hull,"bounds":bounds.grow(margin+0.35),"margin":margin})
        if not frames.is_empty():
            forecast.append({"frames":frames})
    return forecast

static func _segment_hull_gap(a: Vector2, b: Vector2, hull: PackedVector2Array) -> float:
    if Geometry2D.is_point_in_polygon(a,hull) or Geometry2D.is_point_in_polygon(b,hull):
        return 0.0
    var gap_sq := INF
    for i in range(hull.size()-1):
        var closest := Geometry2D.get_closest_points_between_segments(a,b,hull[i],hull[i+1])
        gap_sq = minf(gap_sq,closest[0].distance_squared_to(closest[1]))
        if gap_sq<0.000001:
            return 0.0
    return sqrt(gap_sq)

static func _motion_risk(origin: Vector3, velocity: Vector3, force: float,
        forecast: Array[Dictionary]) -> float:
    var risk := 0.0
    var half_step := HORIZON/float(MOTION_STEPS)*0.5
    for motor in forecast:
        var peak := 0.0
        for frame in motor["frames"]:
            var t: float = frame["t"]
            var lo := t-half_step
            var hi := t+half_step
            var a := Vector2(_project_x(origin,velocity,force,lo),origin.z+velocity.z*lo)
            var b := Vector2(_project_x(origin,velocity,force,hi),origin.z+velocity.z*hi)
            var bounds: Rect2 = frame["bounds"]
            if not Rect2(a,Vector2.ZERO).expand(b).grow(0.001).intersects(bounds):
                continue
            var gap := _segment_hull_gap(a,b,frame["hull"])
            var margin: float = frame["margin"]
            peak = maxf(peak,maxf(0.0,margin+0.28-gap)*3.2*(1.25-0.50*t/HORIZON))
        risk += peak
    return risk

# A skill line is only an opportunity, never a reason to exchange safe
# physical progress for a dangerous lane. No reward is minted by planning.
static func _technical_candidate(own: RigidBody3D, mechanics: Node3D, center: float) -> Dictionary:
    if not is_instance_valid(mechanics) or not mechanics.technical_enabled or (
            Strategy.temperament(own.racer_id,mechanics.track_id,mechanics.variation)!=2 or mechanics.technical_awarded.has(own.racer_id)):
        return {}
    var zone: Vector3 = mechanics.zones[Dynamics.TECHNICAL_STATION].global_position
    var speed := -own.linear_velocity.z
    if speed<Dynamics.TECHNICAL_SPEED or absf(own.position.x-zone.x)>1.35:
        return {}
    var depth: float = mechanics.technical_depth()
    var enter := (own.position.z-zone.z-depth)/speed
    var leave := (own.position.z-zone.z+depth)/speed
    if enter<0.0 or leave>HORIZON:
        return {}
    if mechanics.track_id==2:
        for factor in [0.85,1.0,1.15]:
            if is_finite(mechanics.vent_contact_eta(Dynamics.TECHNICAL_STATION,
                    mechanics.race_clock,speed*factor,own.position.z-zone.z,depth)):
                return {}
    return {"target":clampf(zone.x,center-2.85,center+2.85),
        "x":zone.x,"enter":enter,"leave":leave}

static func _technical_fits(origin: Vector3, velocity: Vector3, force: float, skill: Dictionary) -> bool:
    if skill.is_empty():
        return false
    var enter: float = skill["enter"]
    var leave: float = skill["leave"]
    var zone_x: float = skill["x"]
    # Include the parabola's possible turning point, not just entry/exit.
    for i in range(5):
        if absf(_project_x(origin,velocity,force,lerpf(enter,leave,float(i)*0.25))-zone_x)>Dynamics.TECHNICAL_WIDTH-0.12:
            return false
    var acceleration := force-velocity.x*0.20
    if absf(acceleration)>0.001:
        var turn := -velocity.x/acceleration
        if turn>enter and turn<leave and absf(_project_x(origin,velocity,force,turn)-zone_x)>Dynamics.TECHNICAL_WIDTH-0.12:
            return false
    return true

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
        data: Dictionary, preferred: float, base_force: float, previous: float,
        clock := 0.0, mechanics: Node3D = null) -> float:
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
    var forecast := _motion_forecast(origin,velocity,data["motors"],clock,own.course_owner)
    var baseline_static := _static_risk(origin,velocity,base_force,footprints)+(
        _motion_risk(origin,velocity,base_force,forecast))
    var skill := _technical_candidate(own,mechanics,center)
    var baseline_traffic := _traffic_risk(origin,velocity,base_force,neighbors)
    var baseline := baseline_static+baseline_traffic
    # Do not introduce a second general overtaking controller. It only
    # intervenes when a concrete physical obstacle threatens the line;
    # nearby rivals constrain that avoidance rather than triggering it.
    if baseline_static < 0.80:
        if skill.is_empty() or _technical_fits(origin,velocity,base_force,skill):
            return INF
        var target: float = skill["target"]
        var force := steering(target,origin.x,velocity.x)
        # Absolute safety limits as well as comparison to the current line.
        var obstacle := _static_risk(origin,velocity,force,footprints)+_motion_risk(origin,velocity,force,forecast)
        var traffic := _traffic_risk(origin,velocity,force,neighbors)
        if obstacle<=minf(0.25,baseline_static+0.03) and traffic<=minf(0.25,baseline_traffic+0.03) and (
                _technical_fits(origin,velocity,force,skill)):
            return target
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
        var obstacle_risk := _static_risk(origin,velocity,force,footprints)+_motion_risk(origin,velocity,force,forecast)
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
