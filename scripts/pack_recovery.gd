extends RefCounted
## Rare, physical local clearance checks for stalled racers on solo remixes.
## The existing rolling body and recovery impulse remain authoritative.
const PROBE_RADIUS := 0.46
const PROBE_STEPS := [0.48,0.96,1.44]
const PROBE_LANES := [
    Vector2(-0.80,-0.60),Vector2(0.80,-0.60),
    Vector2(-1.0,0.0),Vector2(1.0,0.0),
    Vector2(-0.80,0.60),Vector2(0.80,0.60),
    Vector2(0.0,1.0),Vector2(0.0,-1.0)]
const ROAD_FLOOR := &"race_road_floor"
static var _probe: SphereShape3D

# A stalled racer is the only caller. Sample an actual sphere at conservative
# ground-relative positions, not render meshes or an imagined free lane.
# A moving rival or rotating obstacle remains authoritative; this snapshot
# is a local release direction, never a promise of collision-free travel.
static func escape_direction(own: RigidBody3D, course: Node3D,
        preferred_side: float, steering_only := false) -> Vector2:
    var origin := own.position
    if not origin.is_finite() or not own.linear_velocity.is_finite():
        return Vector2.ZERO
    var clearance: float = origin.y-course.height_at(origin.z)
    if clearance<0.10 or clearance>1.0 or absf(own.linear_velocity.y)>2.0:
        return Vector2.ZERO
    if _probe==null:
        _probe=SphereShape3D.new()
        _probe.radius=PROBE_RADIUS
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = _probe
    query.collision_mask = own.collision_mask
    query.exclude = [own.get_rid()]
    query.collide_with_areas = false
    var space := own.get_world_3d().direct_space_state
    var best := Vector2.ZERO
    var best_score := -INF
    var current_side: float = absf(origin.x-course.track_center_at(origin.z))
    if steering_only:
        # A player cue is only useful where forward motion is genuinely
        # obstructed. Never announce an unneeded turn on a clear incline.
        var forward := origin+Vector3(0,0,-0.75)
        forward.y = course.height_at(forward.z)+clampf(clearance,0.52,0.74)
        query.transform = Transform3D(Basis.IDENTITY,forward)
        if not _blocked(space,query):
            return Vector2.ZERO
    for direction in PROBE_LANES:
        if steering_only and (direction.y>0.0 or absf(direction.x)<0.5):
            continue
        var free := 0
        var valid := true
        for distance in PROBE_STEPS:
            var at := origin+Vector3(direction.x,0.0,direction.y)*float(distance)
            var relative: float = absf(at.x-course.track_center_at(at.z))
            if relative>5.45 and relative>=current_side-0.03:
                valid=false
                break
            # Query at the rolling height, slightly above board seams.
            # Ignore only the explicitly tagged walkable plank surfaces;
            # other real colliders, including slopes and marbles, count.
            at.y = course.height_at(at.z)+clampf(clearance,0.52,0.74)
            query.transform = Transform3D(Basis.IDENTITY,at)
            if _blocked(space,query):
                break
            free+=1
        if not valid or free<2:
            continue
        # Prefer progress, then room for the original recovery direction.
        # Avoid kicking sideways into the outside railing.
        var end_z: float = origin.z+direction.y*float(PROBE_STEPS[1])
        var end_x: float = origin.x+direction.x*float(PROBE_STEPS[1])
        var shoulder: float = absf(end_x-course.track_center_at(end_z))
        var score: float = float(free)*2.0-direction.y*0.95+direction.x*preferred_side*0.12-shoulder*0.08
        if score>best_score:
            best_score=score
            best=direction
    return best

static func _blocked(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D) -> bool:
    for hit in space.intersect_shape(query,12):
        var collider: Object = hit.get("collider")
        if not is_instance_valid(collider) or not collider.has_meta(ROAD_FLOOR):
            return true
    return false
