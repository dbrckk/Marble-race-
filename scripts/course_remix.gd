extends RefCounted
## Compact, original mid-course obstacles. The convex collision and the
## visible prism are built from the same footprint; no scripted launch.
## The surrounding floor marks are render-only and stay on every tier.

const SECTIONS := [6,8]
const ACCENTS := [Color("#e9b86a"),Color("#a5e5ee"),Color("#f4a16f")]
const SIDES := [3,6,4]
# Different motor cadences for the three original environments.
const GATE_RATES := [1.32,0.98,1.65]

static func animate_gate(body: Node3D, clock: float) -> void:
    if not is_instance_valid(body) or not is_finite(clock):
        return
    var pitch := float(body.get_meta("base_pitch",0.0))
    var amplitude := float(body.get_meta("yaw_amplitude",0.0))
    var rate := float(body.get_meta("speed",1.0))
    var phase := float(body.get_meta("phase",0.0))
    body.basis = gate_basis(pitch,amplitude,rate,phase,clock)

static func gate_basis(pitch: float, amplitude: float, rate: float, phase: float, clock: float) -> Basis:
    var yaw := amplitude*sin(clock*rate+phase)
    # Rotate inside the original tilted gate's local box, not around
    # world Y. The maximum sweep preserves its original collision limits.
    return Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,yaw)

static func build(game: Node3D, parent: Node3D, center: Vector3,
        half_size: Vector2, height: float, color: Color, track: int,
        layout: int, section: int, gate: bool) -> StaticBody3D:
    var accent: Color = ACCENTS[track]
    var count: int = 4 if gate else SIDES[track]
    # The ellipse is contained within the old gate rectangle (or the old
    # peg circle). A rotated polygon never enlarges that contact envelope.
    var phase := PI*0.5 if layout == 1 else PI*0.25
    var footprint := PackedVector2Array()
    for i in range(count):
        var angle := phase+TAU*float(i)/float(count)
        footprint.append(Vector2(sin(angle)*half_size.x,cos(angle)*half_size.y))

    var body: StaticBody3D
    if gate:
        var motor := AnimatableBody3D.new()
        motor.sync_to_physics = true
        body = motor
        body.set_meta("motion_kind","remix_gate")
        body.set_meta("base_pitch",-atan(game.track_grade_at(center.z)))
        # Axis-aligned diamonds can swing farther than the 45-degree
        # variants without protruding beyond the former 0.91 x 1.25m post.
        body.set_meta("yaw_amplitude",0.52 if layout == 1 else 0.27)
        body.set_meta("speed",GATE_RATES[track])
        body.set_meta("phase",float(section)*0.41+float(layout)*0.75)
    else:
        body = StaticBody3D.new()
    body.name = "RemixGate_%02d" % section if gate else "RemixPrism_%02d" % section
    body.position = center
    if gate:
        # Seed the tilted local pose before entering the physics tree.
        # An AnimatableBody added with an identity basis otherwise exposes
        # that pose until its first deferred synchronization.
        animate_gate(body,0.0)
    parent.add_child(body)

    var hull := PackedVector3Array()
    for y in [-height*0.5,height*0.5]:
        for point in footprint:
            hull.append(Vector3(point.x,y,point.y))
    var shape := ConvexPolygonShape3D.new()
    shape.points = hull
    var hit := CollisionShape3D.new()
    hit.shape = shape
    body.add_child(hit)
    var physics := PhysicsMaterial.new()
    physics.friction = 0.22
    physics.bounce = 0.28
    body.physics_material_override = physics

    var art := MeshInstance3D.new()
    art.name = "FacetedShell"
    art.mesh = _shell(hull,count)
    art.material_override = game._lacquer(color.lerp(accent,0.42))
    body.add_child(art)

    var cap := MeshInstance3D.new()
    cap.name = "MachinedCrown"
    cap.mesh = _crown(footprint,height)
    cap.material_override = game._mat(accent.lightened(0.13),0.26,0.44)
    cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    body.add_child(cap)

    # A contrasting machined crown shows the direction of gate rotation.
    # It moves with the collider, never independently of it.
    if gate:
        var direction := PackedVector2Array([
            footprint[0]*0.55,footprint[1]*0.16,
            footprint[2]*0.55,footprint[3]*0.16])
        var inlay := MeshInstance3D.new()
        inlay.name = "MotorDirectionInlay"
        inlay.mesh = _crown(direction,height+0.026)
        inlay.material_override = game._mat(Color("#343c44"),0.36,0.46)
        inlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        body.add_child(inlay)
    # A conservative fixed perimeter around the moving gate marks its
    # entire original contact enclosure; static pegs keep their own outline.
    var guide := footprint
    if gate:
        guide = PackedVector2Array([
            Vector2(-half_size.x,-half_size.y),Vector2(half_size.x,-half_size.y),
            Vector2(half_size.x,half_size.y),Vector2(-half_size.x,half_size.y)])
    var marks := _floor_marks(game,center,guide,section,accent,gate)
    parent.add_child(marks)
    return body

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    var normal := -(b-a).cross(c-a).normalized()
    for vertex in [a,b,c]:
        surface.set_normal(normal)
        surface.add_vertex(vertex)

static func _shell(points: PackedVector3Array, count: int) -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(1,count-1):
        _face(surface,points[0],points[i],points[i+1])
        _face(surface,points[count],points[count+i+1],points[count+i])
    for i in range(count):
        var j := (i+1)%count
        _face(surface,points[i],points[i+count],points[j+count])
        _face(surface,points[i],points[j+count],points[j])
    return surface.commit()

static func _crown(footprint: PackedVector2Array, height: float) -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var inset := PackedVector3Array()
    for point in footprint:
        inset.append(Vector3(point.x*0.76,height*0.5+0.009,point.y*0.76))
    for i in range(1,inset.size()-1):
        _face(surface,inset[0],inset[i+1],inset[i])
    return surface.commit()

static func _floor_marks(game: Node3D, center: Vector3, footprint: PackedVector2Array,
        section: int, accent: Color, gate: bool) -> MeshInstance3D:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var section_z: float = 8.0-float(section)*game.SEGMENT_LENGTH
    # Like the existing hammer guides, lift above both the continuous
    # terrain curve and the local tilted plank to avoid z-fighting.
    for i in range(footprint.size()):
        var a := footprint[i]
        var b := footprint[(i+1)%footprint.size()]
        _mark_quad(surface,game,center,section_z,a.lerp(b,0.08),a.lerp(b,0.92),
            1.12 if gate else 1.26,1.48 if gate else 1.77,0.065,Color("#26313c"))
        _mark_quad(surface,game,center,section_z,a.lerp(b,0.18),a.lerp(b,0.82),
            1.22 if gate else 1.42,1.39 if gate else 1.64,0.077,accent)
    var art := MeshInstance3D.new()
    art.name = "RemixContactOutline_%02d" % section
    art.mesh = surface.commit()
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    art.material_override = paint
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return art

static func _mark_quad(surface: SurfaceTool, game: Node3D, center: Vector3,
        section_z: float, a: Vector2, b: Vector2, inner: float, outer: float,
        lift: float, color: Color) -> void:
    var corners := [a*inner,b*inner,b*outer,a*outer]
    for index in [0,1,2,0,2,3]:
        var point: Vector2 = corners[index]
        var z := center.z+point.y
        var plane_y: float = game.height_at(section_z)+(z-section_z)*game.track_grade_at(section_z)
        surface.set_color(color)
        surface.set_normal(Vector3.UP)
        surface.add_vertex(Vector3(center.x+point.x,maxf(plane_y,game.height_at(z))+lift,z))
