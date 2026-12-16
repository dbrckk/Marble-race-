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
    # Each marker has a chamfered charcoal frame and a yellow/silver-enamel
    # stripe. Six markers still share the same single draw on each spoke.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = _paddle_inlay()
    batch.instance_count = 6
    var index := 0
    for side in [-1.0,1.0]:
        var rotation := Basis(Vector3.UP,side*0.36)
        for j in range(3):
            var origin := Vector3(side*(size.x*0.5-0.44-j*0.29),
                size.y*0.5+0.006,0.0)
            var scale: float = [1.0,0.86,0.73][j]
            batch.set_instance_transform(index,Transform3D(
                rotation.scaled_local(Vector3(scale,1.0,size.z)),origin))
            index += 1
    var marks := MultiMeshInstance3D.new()
    marks.name = "InlaidHazardStripeBatch"
    marks.multimesh = batch
    marks.material_override = _paddle_ink(ink)
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    spoke.add_child(marks)

static func _paddle_ink(source: Material) -> StandardMaterial3D:
    if is_instance_valid(_inlay_ink):
        return _inlay_ink
    _inlay_ink = (source as StandardMaterial3D).duplicate() if (
        source is StandardMaterial3D) else StandardMaterial3D.new()
    _inlay_ink.albedo_color = Color.WHITE
    _inlay_ink.vertex_color_use_as_albedo = true
    _inlay_ink.vertex_color_is_srgb = true
    _inlay_ink.roughness = 0.53
    _inlay_ink.metallic = 0.07
    return _inlay_ink

static func _paddle_inlay() -> ArrayMesh:
    if is_instance_valid(_inlay_mesh):
        return _inlay_mesh
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var frame := PackedVector2Array([
        Vector2(-0.080,-0.47),Vector2(-0.125,-0.28),Vector2(-0.125,0.27),
        Vector2(-0.080,0.47),Vector2(0.080,0.47),Vector2(0.125,0.27),
        Vector2(0.125,-0.28),Vector2(0.080,-0.47)])
    for i in range(1,frame.size()-1):
        for point in [frame[0],frame[i+1],frame[i]]:
            surface.set_color(Color("#20242c"))
            surface.set_normal(Vector3.UP)
            surface.add_vertex(Vector3(point.x,0,point.y))
    for j in range(2):
        var from: float = [-0.38,0.26][j]
        var to: float = [0.26,0.38][j]
        var ink: Color = [Color("#f5bd61"),Color("#ffe6a5")][j]
        for point in [Vector2(-0.045,from),Vector2(0.052,to),
                Vector2(-0.045,to),Vector2(-0.045,from),
                Vector2(0.052,from),Vector2(0.052,to)]:
            surface.set_color(ink)
            surface.set_normal(Vector3.UP)
            surface.add_vertex(Vector3(point.x,0.002,point.y))
    _inlay_mesh = surface.commit()
    return _inlay_mesh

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
const MACHINE_ALLOYS := [
    [Color("#745043"),Color("#c48f58"),Color("#f0d093"),Color("#372a28")],
    [Color("#3c6476"),Color("#689aae"),Color("#a8e8ec"),Color("#2a455c")],
    [Color("#665157"),Color("#956a60"),Color("#eeae74"),Color("#382d38")]
]
static var _shells: Dictionary = {}
static var _case_finishes: Dictionary = {}

static func _machine_theme(section: Node3D) -> int:
    var board := section.get_parent()
    var stage := board.get_parent() if is_instance_valid(board) else null
    if not is_instance_valid(stage):
        return 0
    var selected: Variant = stage.get("selected_track")
    return clampi(int(selected),0,2) if selected is int else 0

static func _case_finish(biome: int) -> StandardMaterial3D:
    if not _case_finishes.has(biome):
        var m := StandardMaterial3D.new()
        m.vertex_color_use_as_albedo = true
        m.vertex_color_is_srgb = true
        m.roughness = [0.46,0.42,0.49][biome]
        m.metallic = [0.24,0.29,0.39][biome]
        _case_finishes[biome] = m
    return _case_finishes[biome]

static func _shell_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
        outward: Vector3, paint: Color) -> void:
    # Front faces are clockwise (Godot); keep the normals consistent
    # when mirroring the left and right shell caps.
    if (c-a).cross(b-a).dot(outward) < 0.0:
        var swap := b
        b = c
        c = swap
    var normal := (c-a).cross(b-a).normalized()
    for point in [a,b,c]:
        surface.set_color(paint)
        surface.set_normal(normal)
        surface.add_vertex(point)

static func _shell_section(x: float, y_radius: float, z_radius: float) -> PackedVector3Array:
    var bevel_y := y_radius*0.22
    var bevel_z := z_radius*0.25
    return PackedVector3Array([
        Vector3(x,y_radius,-z_radius+bevel_z),Vector3(x,y_radius,z_radius-bevel_z),
        Vector3(x,y_radius-bevel_y,z_radius),Vector3(x,-y_radius+bevel_y,z_radius),
        Vector3(x,-y_radius,z_radius-bevel_z),Vector3(x,-y_radius,-z_radius+bevel_z),
        Vector3(x,-y_radius+bevel_y,-z_radius),Vector3(x,y_radius-bevel_y,-z_radius)
    ])

static func machine_shell(size: Vector3, biome: int, hammer: bool) -> ArrayMesh:
    var key := "%s %d %s" % [str(size),biome,str(hammer)]
    if _shells.has(key):
        return _shells[key]
    var palette: Array = MACHINE_ALLOYS[biome]
    var s := SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := size*0.5
    # One opaque surface. A chamfered metal casing has six cross-sections
    # with a machined lip at each end. The longest dimension, collision
    # shoulders and top stay aligned to the actual BoxShape.
    var stations := [-1.0,-0.90,-0.78,0.78,0.90,1.0] if not hammer else (
        [-1.0,-0.88,-0.66,0.66,0.88,1.0])
    var ends := [0.91,1.0,0.98,0.98,1.0,0.91]
    var sides := [0.88,1.0,0.98,0.98,1.0,0.88]
    var sections: Array[PackedVector3Array] = []
    for i in stations.size():
        sections.append(_shell_section(float(stations[i])*half.x,
            half.y*float(ends[i]),half.z*float(sides[i])))
    var inks := [2,1,0,3,3,3,0,1]
    var normals := [Vector3.UP,Vector3(0,1,1),Vector3.BACK,Vector3(0,-1,1),
        Vector3.DOWN,Vector3(0,-1,-1),Vector3.FORWARD,Vector3(0,1,-1)]
    for slice in range(sections.size()-1):
        for face in range(8):
            var next := (face+1)%8
            var a: Vector3 = sections[slice][face]
            var b: Vector3 = sections[slice][next]
            var c: Vector3 = sections[slice+1][next]
            var d: Vector3 = sections[slice+1][face]
            var color: Color = palette[inks[face]]
            if slice == 0 or slice == 4:
                color = palette[1 if face%2 == 0 else 2]
            elif slice == 1 or slice == 3:
                color = palette[3 if face == 2 or face == 6 else 1]
            _shell_face(s,a,b,c,normals[face],color)
            _shell_face(s,a,c,d,normals[face],color)
    # Baked inset channels here are plain casing details, not timing
    # or hazard cues. They sit above the flat face but within its bevel.
    for side in [-1.0,1.0]:
        var z: float = side*(half.z*0.98+0.001)
        var face_out := Vector3(0,0,side)
        for wing in [-1.0,1.0]:
            var begin: float = wing*half.x*(0.14 if hammer else 0.16)
            var stop: float = wing*half.x*(0.58 if hammer else 0.68)
            var top := half.y*0.42
            var low := half.y*0.08
            var ink: Color = (palette[1] as Color).darkened(0.35)
            var a := Vector3(begin,low,z)
            var b := Vector3(stop,low,z)
            var c := Vector3(stop-wing*half.x*0.075,top,z)
            var d := Vector3(begin+wing*half.x*0.045,top,z)
            _shell_face(s,a,b,c,face_out,ink)
            _shell_face(s,a,c,d,face_out,ink)
        var x: float = side*half.x*(0.43 if hammer else 0.50)
        var y := half.y*0.98+0.001
        var span := half.x*0.028
        var inset := half.z*0.51
        _shell_face(s,Vector3(x-span,y,-inset),Vector3(x+span,y,-inset),
            Vector3(x+span,y,inset),Vector3.UP,palette[1])
        _shell_face(s,Vector3(x-span,y,-inset),Vector3(x+span,y,inset),
            Vector3(x-span,y,inset),Vector3.UP,palette[1])
    for end in [0,5]:
        var ring := sections[end]
        var direction := Vector3.LEFT if end == 0 else Vector3.RIGHT
        for i in range(1,ring.size()-1):
            _shell_face(s,ring[0],ring[i],ring[i+1],direction,palette[3])
    s.index()
    var result := s.commit()
    _shells[key] = result
    return result

static func _replace_machine_shell(art: MeshInstance3D, biome: int, hammer: bool) -> void:
    if not is_instance_valid(art) or not is_instance_valid(art.mesh):
        return
    var actual := art.mesh.get_aabb().size
    if actual.x < 1.0 or actual.y < 0.2 or actual.z < 0.2:
        return
    art.mesh = machine_shell(actual,biome,hammer)
    art.material_override = _case_finish(biome)

static var _clockwork_meshes: Dictionary = {}
static var _inlay_mesh: ArrayMesh
static var _inlay_ink: StandardMaterial3D

static func _metal_cylinder(surface: SurfaceTool, radius: float, tall: float,
        at: Vector3, basis := Basis.IDENTITY, sides := 24) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = tall
    mesh.radial_segments = sides
    mesh.rings = 0
    _emit_primitive(surface,mesh,Transform3D(basis,at))

static func _metal_box(surface: SurfaceTool, size: Vector3, at: Vector3) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    _emit_primitive(surface,mesh,Transform3D(Basis.IDENTITY,at))

# Expand the source indices before combining with the custom profiles.
# Mixing SurfaceTool.append_from() with unindexed triangles otherwise
# retains the profile vertices but can leave them out of the index buffer.
static func _emit_primitive(surface: SurfaceTool, source: PrimitiveMesh,
        local: Transform3D) -> void:
    var geometry := source.surface_get_arrays(0)
    var points: PackedVector3Array = geometry[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = geometry[Mesh.ARRAY_NORMAL]
    var index: PackedInt32Array = geometry[Mesh.ARRAY_INDEX]
    for vertex in index:
        surface.set_normal(local.basis*normals[vertex])
        surface.add_vertex(local*points[vertex])

static func _lathe_point(ring: Vector2, angle: float) -> Vector3:
    return Vector3(cos(angle)*ring.x,ring.y,sin(angle)*ring.x)

static func _lathe_triangle(surface: SurfaceTool, local: Transform3D,
        a: Vector3, b: Vector3, c: Vector3) -> void:
    var direction := (c-a).cross(b-a)
    if direction.length_squared() < 0.00000001:
        return
    var normal := local.basis*direction.normalized()
    for point in [a,b,c]:
        surface.set_normal(normal)
        surface.add_vertex(local*point)

static func _lathe(surface: SurfaceTool, rings: PackedVector2Array, sides: int,
        local := Transform3D.IDENTITY) -> void:
    for band in range(rings.size()-1):
        for slot in range(sides):
            var a := TAU*float(slot)/float(sides)
            var b := TAU*float(slot+1)/float(sides)
            var p := _lathe_point(rings[band],a)
            var q := _lathe_point(rings[band],b)
            var r := _lathe_point(rings[band+1],b)
            var t := _lathe_point(rings[band+1],a)
            _lathe_triangle(surface,local,p,q,r)
            _lathe_triangle(surface,local,p,r,t)

static func clockwork_mesh(kind: String, golden: bool) -> ArrayMesh:
    var key := "%s_%s" % [kind,str(golden)]
    if _clockwork_meshes.has(key):
        return _clockwork_meshes[key]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sideways := Basis(Vector3.RIGHT,PI*0.5)
    if kind == "spinner":
        if golden:
            # Turned cap: bevel catches the key light, inner wall creates a
            # properly recessed dark face instead of a solid cylinder top.
            _lathe(surface,PackedVector2Array([
                Vector2(0.39,0.42),Vector2(0.47,0.42),Vector2(0.50,0.53),
                Vector2(0.46,0.66),Vector2(0.34,0.66),Vector2(0.32,0.57)]),16)
            _lathe(surface,PackedVector2Array([
                Vector2(0.39,-0.58),Vector2(0.49,-0.50),Vector2(0.46,-0.38),
                Vector2(0.38,-0.34)]),12)
            for bolt in range(6):
                var angle := TAU*float(bolt)/6.0
                _metal_cylinder(surface,0.040,0.037,
                    Vector3(cos(angle)*0.396,0.675,sin(angle)*0.396),
                    Basis(Vector3.UP,angle),5)
        else:
            _lathe(surface,PackedVector2Array([
                Vector2(0,-0.59),Vector2(0.40,-0.59),Vector2(0.43,-0.35),
                Vector2(0.425,0.29),Vector2(0.45,0.38),Vector2(0.43,0.56),
                Vector2(0.32,0.585),Vector2(0.17,0.585),Vector2(0.13,0.65),
                Vector2(0,0.65)]),12)
            # Flattened inset guards ride on both ends of both arms. Their
            # outside edge remains inside the existing rectangular sweep.
            for side in [-1.0,1.0]:
                _metal_box(surface,Vector3(0.18,0.21,0.31),Vector3(side*3.455,0,0))
                _metal_box(surface,Vector3(0.31,0.21,0.18),Vector3(0,0,side*2.305))
                _metal_box(surface,Vector3(0.24,0.10,0.35),Vector3(side*3.24,0,0))
                _metal_box(surface,Vector3(0.35,0.10,0.24),Vector3(0,0,side*2.09))
    elif golden:
        _metal_cylinder(surface,0.13,0.89,Vector3(0,-0.22,0),Basis.IDENTITY,12)
        _lathe(surface,PackedVector2Array([
            Vector2(0.25,-0.11),Vector2(0.30,-0.04),Vector2(0.275,0.084),
            Vector2(0.17,0.084),Vector2(0.15,0.047)]),12,
            Transform3D(sideways,Vector3(0,0,0.48)))
        for bolt in range(6):
            var angle := TAU*float(bolt)/6.0
            _metal_cylinder(surface,0.032,0.032,
                Vector3(cos(angle)*0.223,sin(angle)*0.223,0.579),sideways,5)
    else:
        _lathe(surface,PackedVector2Array([
            Vector2(0,-0.15),Vector2(0.34,-0.15),Vector2(0.38,-0.066),
            Vector2(0.34,0.055),Vector2(0.25,0.075),Vector2(0.14,0.13),
            Vector2(0,0.13)]),12,Transform3D(sideways,Vector3(0,0,0.397)))
        for side in [-1.0,1.0]:
            _metal_box(surface,Vector3(0.21,0.52,0.70),Vector3(side*1.013,-0.45,0))
            _metal_box(surface,Vector3(0.34,0.13,0.68),Vector3(side*0.935,-0.205,0))
    surface.index()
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
    var biome := _machine_theme(track)
    for child in pivot.get_children():
        # Two plain Node3D spokes, each with its existing casing and inlay.
        if child.get_class() == "Node3D" and child.get_child_count() > 0:
            _replace_machine_shell(child.get_child(0) as MeshInstance3D,biome,false)
    var base := _cylinder(0.59,0.22,graphite,"MotorMount")
    base.position = pivot.position+Vector3(0,-0.60,0)
    track.add_child(base)
    # The legacy flat cylinder would fill the new cap's recess. Keep the
    # original child (art only), but let the two existing finish batches
    # provide the full rotor silhouette without drawing it underneath.
    for child in pivot.get_children():
        if child is MeshInstance3D and child.mesh is CylinderMesh:
            child.hide()
            break
    _attach_clockwork(pivot,"spinner",brass,graphite)

static func decorate_hammer(hinge: Node3D, track: Node3D, brass: Material, graphite: Material) -> void:
    var biome := _machine_theme(track)
    for child in hinge.get_children():
        if child is MeshInstance3D:
            _replace_machine_shell(child,biome,true)
            break
    var mount := _cylinder(0.47,0.33,graphite,"PendulumFloorBearing")
    mount.position = hinge.position+Vector3(0,-0.81,0)
    track.add_child(mount)
    _attach_clockwork(hinge,"hammer",brass,graphite)
