extends RefCounted
## Decorative clockwork meshes that follow the actual AnimatableBody3D colliders.
## The meshes have no physics shapes: no additional contacts or mobile GPU shadow maps.

static func _cylinder(radius: float, height: float, material: Material, name_text: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = name_text
    var shape := CylinderMesh.new()
    shape.top_radius = radius
    shape.bottom_radius = radius
    shape.height = height
    shape.radial_segments = 24
    mi.mesh = shape
    mi.material_override = material
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi

static func _box(size: Vector3, material: Material, name_text: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = name_text
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.material_override = material
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi

static func stripe_arm(spoke: Node3D, size: Vector3, ink: Material) -> void:
    # Six inlays share one draw per moving spoke. Keep their exact
    # local transforms so paint still follows the physical arm.
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.16,0.014,size.z*0.84)
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = mesh
    batch.instance_count = 6
    var index := 0
    var rotation := Basis(Vector3.UP,0.36)
    for side in [-1.0,1.0]:
        for j in range(3):
            var origin := Vector3(side*(size.x*0.5-0.55-j*0.28),
                size.y*0.5+0.007,0.0)
            batch.set_instance_transform(index,Transform3D(rotation,origin))
            index += 1
    var marks := MultiMeshInstance3D.new()
    marks.name = "InlaidHazardStripeBatch"
    marks.multimesh = batch
    marks.material_override = ink
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    spoke.add_child(marks)

static func spinner_floor_guide(game: Node3D, hub: Vector3,
        floor_z: float, radius: float) -> MeshInstance3D:
    # One single-surface, two-tone warning ring outside the real sweep.
    # Its inner edge marks the collision reach; it is not a collider.
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in range(16):
        var start := TAU*float(index)/16.0
        var end := start+TAU*0.70/16.0
        _floor_arc(surface,game,hub,floor_z,radius-0.04,radius+0.26,
            start,end,Color("#242936"),0.064)
        _floor_arc(surface,game,hub,floor_z,radius+0.02,radius+0.16,
            start+0.02,end-0.02,Color("#f5b74d"),0.077)
    var guide := MeshInstance3D.new()
    guide.name = "SpinnerSweepGuide_Batch"
    guide.mesh = surface.commit()
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    guide.material_override = paint
    guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return guide

static func _floor_arc(surface: SurfaceTool, game: Node3D, hub: Vector3,
        floor_z: float, inner: float, outer: float, start: float,
        end: float, color: Color, lift: float) -> void:
    for part in range(2):
        var a := lerpf(start,end,float(part)*0.5)
        var b := lerpf(start,end,float(part+1)*0.5)
        var points := [
            Vector2.from_angle(a)*inner,Vector2.from_angle(a)*outer,
            Vector2.from_angle(b)*outer,Vector2.from_angle(b)*inner]
        for corner in [0,1,2,0,2,3]:
            var point: Vector2 = points[corner]
            var z := hub.z+point.y
            var plane_y: float = game.height_at(floor_z)+(z-floor_z)*game.track_grade_at(floor_z)
            surface.set_color(color)
            surface.set_normal(Vector3.UP)
            surface.add_vertex(Vector3(hub.x+point.x,maxf(plane_y,game.height_at(z))+lift,z))

static func decorate_spinner(pivot: Node3D, track: Node3D, brass: Material, graphite: Material) -> void:
    # Static bearing at floor level, under a moving brass spindle.
    var base := _cylinder(0.59,0.22,graphite,"MotorMount")
    base.position = pivot.position + Vector3(0,-0.60,0)
    track.add_child(base)
    var plinth := _cylinder(0.49,0.18,brass,"BearingBezel")
    plinth.position.y = -0.47
    pivot.add_child(plinth)
    var spindle := _cylinder(0.17,1.45,graphite,"SteelDriveShaft")
    spindle.position.y = 0.02
    pivot.add_child(spindle)
    var boss := _cylinder(0.50,0.17,brass,"PolishedCenterCap")
    boss.position.y = 0.39
    pivot.add_child(boss)
    var pin := _cylinder(0.26,0.035,graphite,"CenterBadge")
    pin.position.y = 0.49
    pivot.add_child(pin)
    for side in [-1.0,1.0]:
        var end := _cylinder(0.18,0.39,brass,"RoundedPaddleEnd")
        end.rotation.x = PI * 0.5
        end.position = Vector3(side*3.46,0,0)
        pivot.add_child(end)

static func decorate_hammer(hinge: Node3D, track: Node3D, brass: Material, graphite: Material) -> void:
    # Visible wall-mounted oscillating joint, arm and screws.
    var mount := _cylinder(0.47,0.33,graphite,"PendulumFloorBearing")
    mount.position = hinge.position + Vector3(0,-0.81,0)
    track.add_child(mount)
    var shaft := _cylinder(0.15,0.98,brass,"PendulumConnectingRod")
    shaft.position.y = -0.20
    hinge.add_child(shaft)
    var ring := _cylinder(0.37,0.17,graphite,"OscillatorAxis")
    ring.rotation.x = PI*0.5
    ring.position = Vector3(0,0,0.36)
    hinge.add_child(ring)
    var brass_cap := _cylinder(0.27,0.20,brass,"OscillatorCenterCap")
    brass_cap.rotation.x = PI*0.5
    brass_cap.position = Vector3(0,0,0.48)
    hinge.add_child(brass_cap)
    for side in [-1.0,1.0]:
        var bumper := _box(Vector3(0.24,0.62,0.75),graphite,"SoftHammerTip")
        bumper.position = Vector3(side*1.05,-0.45,0)
        hinge.add_child(bumper)
