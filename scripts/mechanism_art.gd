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

# A two-tone segmented warning aligned to the actual local deck, with
# open ends so it reads as a lateral hazard rather than a solid barrier.
static func hammer_floor_guide(game: Node3D, hub: Vector3,
        floor_z: float) -> MeshInstance3D:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(7):
        var x := hub.x-1.275+float(i)*0.37
        _hammer_mark(surface,game,floor_z,x,x+0.315,0.16,0.064,Color("#242936"))
        _hammer_mark(surface,game,floor_z,x+0.035,x+0.28,0.09,0.077,Color("#f5b74d"))
    var guide := MeshInstance3D.new()
    guide.name = "HammerSweepWarning"
    guide.mesh = surface.commit()
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    guide.material_override = paint
    guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return guide

static func _hammer_mark(surface: SurfaceTool, game: Node3D, floor_z: float,
        left: float, right: float, depth: float, lift: float, color: Color) -> void:
    var corners := [
        Vector2(left,floor_z-depth),Vector2(right,floor_z-depth),
        Vector2(right,floor_z+depth),Vector2(left,floor_z+depth)]
    for index in [0,1,2,0,2,3]:
        var point: Vector2 = corners[index]
        var plane_y: float = game.height_at(floor_z)+(point.y-floor_z)*game.track_grade_at(floor_z)
        surface.set_color(color)
        surface.set_normal(Vector3.UP)
        surface.add_vertex(Vector3(point.x,maxf(plane_y,game.height_at(point.y))+lift,point.y))

# Bake the moving metalwork once per mechanism and material. Local
# transforms stay attached to the original authoritative moving body.
static var _clockwork_meshes: Dictionary = {}

static func _metal_cylinder(surface: SurfaceTool, radius: float, tall: float,
        at: Vector3, basis := Basis.IDENTITY, sides := 24) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = tall
    mesh.radial_segments = sides
    surface.append_from(mesh,0,Transform3D(basis,at))

static func _metal_box(surface: SurfaceTool, size: Vector3, at: Vector3) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    surface.append_from(mesh,0,Transform3D(Basis.IDENTITY,at))

static func clockwork_mesh(kind: String, golden: bool) -> ArrayMesh:
    var key := "%s_%s" % [kind,str(golden)]
    if _clockwork_meshes.has(key):
        return _clockwork_meshes[key]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sideways := Basis(Vector3.RIGHT,PI*0.5)
    if kind == "spinner":
        if golden:
            _metal_cylinder(surface,0.49,0.18,Vector3(0,-0.47,0))
            _metal_cylinder(surface,0.50,0.17,Vector3(0,0.39,0))
            for side in [-1.0,1.0]:
                _metal_cylinder(surface,0.18,0.39,Vector3(side*3.46,0,0),sideways)
            # Six tiny machined fastener heads remain inside the cap radius.
            for bolt in range(6):
                var angle := TAU*float(bolt)/6.0
                _metal_cylinder(surface,0.043,0.027,
                    Vector3(cos(angle)*0.37,0.488,sin(angle)*0.37),Basis.IDENTITY,6)
        else:
            _metal_cylinder(surface,0.17,1.45,Vector3(0,0.02,0))
            _metal_cylinder(surface,0.26,0.035,Vector3(0,0.49,0))
            _metal_cylinder(surface,0.22,0.055,Vector3(0,-0.35,0))
    elif golden:
        _metal_cylinder(surface,0.15,0.98,Vector3(0,-0.20,0))
        _metal_cylinder(surface,0.27,0.20,Vector3(0,0,0.48),sideways)
        for bolt in range(6):
            var angle := TAU*float(bolt)/6.0
            _metal_cylinder(surface,0.035,0.024,
                Vector3(cos(angle)*0.20,sin(angle)*0.20,0.59),sideways,6)
    else:
        _metal_cylinder(surface,0.37,0.17,Vector3(0,0,0.36),sideways)
        for side in [-1.0,1.0]:
            _metal_box(surface,Vector3(0.24,0.62,0.75),Vector3(side*1.05,-0.45,0))
    var result := surface.commit()
    _clockwork_meshes[key] = result
    return result

static func _attach_clockwork(body: Node3D, kind: String, brass: Material,
        graphite: Material) -> void:
    for golden in [true,false]:
        var art := MeshInstance3D.new()
        art.name = "ClockworkBrassBatch" if golden else "ClockworkGraphiteBatch"
        art.mesh = clockwork_mesh(kind,golden)
        art.material_override = brass if golden else graphite
        art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        body.add_child(art)

static func decorate_spinner(pivot: Node3D, track: Node3D, brass: Material, graphite: Material) -> void:
    var base := _cylinder(0.59,0.22,graphite,"MotorMount")
    base.position = pivot.position+Vector3(0,-0.60,0)
    track.add_child(base)
    _attach_clockwork(pivot,"spinner",brass,graphite)

static func decorate_hammer(hinge: Node3D, track: Node3D, brass: Material, graphite: Material) -> void:
    var mount := _cylinder(0.47,0.33,graphite,"PendulumFloorBearing")
    mount.position = hinge.position+Vector3(0,-0.81,0)
    track.add_child(mount)
    _attach_clockwork(hinge,"hammer",brass,graphite)
