extends RefCounted
## Collectible meshes and matching screen glyphs, cached by power identity.
const OPTICS = preload("res://shaders/pickup_optics.gdshader")
const PICKUP_SHELLS := [
    "res://assets/models/pickup_turbo.glb",
    "res://assets/models/pickup_spring.glb",
    "res://assets/models/pickup_pulse.glb",
    "res://assets/models/pickup_stabilizer.glb",
    "res://assets/models/pickup_slingshot.glb",
    "res://assets/models/pickup_aegis.glb"
]
static var _crafted: Dictionary = {}
static var _optics_materials: Dictionary = {}
const DARK := Color("#101927")
const CASE := Color("#283750")
const PROFILES := [
    [Vector2(0,-0.73),Vector2(0.59,-0.10),Vector2(0.59,0.11),Vector2(0,0.73),Vector2(-0.59,0.11),Vector2(-0.59,-0.10)],
    [Vector2(0,-0.86),Vector2(0.46,-0.19),Vector2(0.46,0.37),Vector2(0.25,0.60),Vector2(-0.25,0.60),Vector2(-0.46,0.37),Vector2(-0.46,-0.19)],
    [Vector2(-0.46,-0.50),Vector2(0.46,-0.50),Vector2(0.74,-0.25),Vector2(0.74,0.25),Vector2(0.46,0.50),Vector2(-0.46,0.50),Vector2(-0.74,0.25),Vector2(-0.74,-0.25)],
    [Vector2(-0.55,-0.57),Vector2(0.55,-0.57),Vector2(0.70,-0.22),Vector2(0.57,0.27),Vector2(0,0.65),Vector2(-0.57,0.27),Vector2(-0.70,-0.22)],
    [Vector2(0,-0.80),Vector2(0.65,-0.38),Vector2(0.48,0.50),Vector2(0,0.73),Vector2(-0.48,0.50),Vector2(-0.65,-0.38)],
    [Vector2(-0.66,-0.50),Vector2(0,-0.76),Vector2(0.66,-0.50),Vector2(0.55,0.27),Vector2(0,0.78),Vector2(-0.55,0.27)]
]
const SYMBOLS := [
    [Vector2(0.14,-0.92),Vector2(-0.63,0.14),Vector2(-0.12,0.14),Vector2(-0.26,0.93),Vector2(0.64,-0.22),Vector2(0.12,-0.22)],
    [Vector2(0,-0.87),Vector2(0.79,-0.04),Vector2(0.30,-0.04),Vector2(0.30,0.73),Vector2(-0.30,0.73),Vector2(-0.30,-0.04),Vector2(-0.79,-0.04)],
    [Vector2(-1,0.05),Vector2(-0.53,0.05),Vector2(-0.24,-0.67),Vector2(0.23,0.27),Vector2(0.45,-0.12),Vector2(1,-0.12),Vector2(1,0.15),Vector2(0.64,0.15),Vector2(0.19,0.79),Vector2(-0.23,-0.05),Vector2(-0.37,0.31),Vector2(-1,0.31)],
    [Vector2(-0.85,-0.63),Vector2(-0.59,-0.83),Vector2(0,-0.13),Vector2(0.59,-0.83),Vector2(0.85,-0.63),Vector2(0,0.51)],
    [Vector2(-0.85,0.73),Vector2(-0.85,0.27),Vector2(-0.27,-0.20),Vector2(-0.27,-0.78),Vector2(0.74,0.0),Vector2(-0.27,0.78),Vector2(-0.27,0.20)],
    [Vector2(-0.77,-0.52),Vector2(0,-0.83),Vector2(0.77,-0.52),Vector2(0.59,0.24),Vector2(0,0.76),Vector2(-0.59,0.24)]
]
static var cached_meshes: Dictionary = {}
static var activation_meshes: Dictionary = {}

static func glyph(effect: int) -> PackedVector2Array:
    return PackedVector2Array(SYMBOLS[effect])

static func build(effect: int, tint: Color) -> ArrayMesh:
    var key := Vector2i(effect,tint.to_rgba32())
    if cached_meshes.has(key):
        return cached_meshes[key]
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    var profile := PackedVector2Array(PROFILES[effect])
    var lens := _scaled(profile,0.70)
    var rim := _scaled(profile,0.85)
    var shell := _scaled(profile,0.98)
    var casing := CASE.lerp(tint.darkened(0.65),0.38)
    _band(mesh,shell,-0.165,shell,0.165,casing,DARK)
    for side in [-1.0,1.0]:
        # A deep inset frame brightens the outside silhouette without
        # washing color into the dark, easy-to-read power medallion.
        _band(mesh,shell,side*0.165,rim,side*0.295,tint.darkened(0.29),casing)
        _band(mesh,rim,side*0.295,lens,side*0.335,
            tint.lightened(0.70),tint.darkened(0.23))
        _lens(mesh,lens,side,tint)
        var mark := glyph(effect)
        var width: float = [0.24,0.27,0.38,0.33,0.35,0.36][effect]
        for i in mark.size():
            mark[i] *= Vector2(width,0.32)
            if side < 0.0:
                mark[i].x = -mark[i].x
        _panel(mesh,mark,side*0.394,tint.lerp(Color.WHITE,0.77))
    var result := mesh.commit()
    cached_meshes[key] = result
    return result

static func optics_material(effect: int, tint: Color) -> ShaderMaterial:
    var key := Vector2i(effect,tint.to_rgba32())
    if not _optics_materials.has(key):
        var paint := ShaderMaterial.new()
        paint.shader = OPTICS
        paint.set_shader_parameter("effect",effect)
        paint.set_shader_parameter("accent",tint)
        _optics_materials[key] = paint
    return _optics_materials[key]

static func crafted(effect: int, tint: Color) -> ArrayMesh:
    var key := Vector2i(effect,tint.to_rgba32())
    if _crafted.has(key):
        return _crafted[key]
    var scene := load(PICKUP_SHELLS[effect]) as PackedScene
    if scene == null:
        return null
    var shell := scene.instantiate()
    var model := shell as MeshInstance3D
    if model == null:
        var models := shell.find_children("*","MeshInstance3D",true,false)
        if models.size() == 1:
            model = models.front() as MeshInstance3D
    if model == null or model.mesh == null or model.mesh.get_surface_count() != 1:
        shell.free()
        return null
    var arrays: Array = model.mesh.surface_get_arrays(0)
    shell.free()
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    if normals.size() != vertices.size() or colors.size() != vertices.size() or indices.is_empty():
        return null
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in indices:
        surface.set_color(colors[index])
        surface.set_normal(normals[index])
        surface.add_vertex(vertices[index])
    # Preserve the original gameplay glyph geometry, size, colors and depth.
    # Ink remains unlit in both directions as the visual-only token bobs.
    for side in [-1.0,1.0]:
        var mark := glyph(effect)
        var width: float = [0.24,0.27,0.38,0.33,0.35,0.36][effect]
        for i in mark.size():
            mark[i] *= Vector2(width,0.32)
            if side < 0.0:
                mark[i].x = -mark[i].x
        var ink := tint.lerp(Color.WHITE,0.77).srgb_to_linear()
        ink.a = 0.0
        surface.set_normal(Vector3.BACK*side)
        _panel(surface,mark,side*0.394,ink)
    surface.index()
    var result := surface.commit()
    result.resource_name = "PickUp_Blender_%d" % effect
    _crafted[key] = result
    return result

static func _scaled(points: PackedVector2Array, scale: float) -> PackedVector2Array:
    var result := points.duplicate()
    for i in result.size():
        result[i] *= scale
    return result

static func _vertex(point: Vector2, depth: float) -> Vector3:
    return Vector3(point.x,-point.y,depth)

static func _band(mesh: SurfaceTool, from: PackedVector2Array, a: float,
        to: PackedVector2Array, b: float, light: Color, shade: Color) -> void:
    for i in from.size():
        var next := (i+1)%from.size()
        var front := _vertex(from[i],a)
        var edge := _vertex(from[next],a)
        var lip := _vertex(to[i],b)
        var corner := _vertex(to[next],b)
        var tint := light.lerp(shade,float(i%4)/3.0)
        _triangle(mesh,front,edge,lip,tint)
        _triangle(mesh,edge,corner,lip,tint.darkened(0.08))

static func _lens(mesh: SurfaceTool, points: PackedVector2Array,
        side: float, tint: Color) -> void:
    # One faceted fan, with the same triangle count as the old flat face.
    # Shared center gives a restrained gem-shaped optical lift as it spins.
    var apex := Vector3(0,0,side*0.388)
    var core := DARK.lerp(tint,0.27)
    for i in points.size():
        var next := (i+1)%points.size()
        var a := points[i]
        var b := points[next]
        mesh.set_color(core)
        mesh.add_vertex(apex)
        mesh.set_color(_lens_edge(a,tint))
        mesh.add_vertex(_vertex(a,side*0.335))
        mesh.set_color(_lens_edge(b,tint))
        mesh.add_vertex(_vertex(b,side*0.335))

static func _lens_edge(point: Vector2, tint: Color) -> Color:
    var sheen := clampf(0.62+point.x*0.44-point.y*0.51,0.12,1.0)
    return DARK.lerp(tint,0.36+sheen*0.39)

static func _panel(mesh: SurfaceTool, points: PackedVector2Array, depth: float, tint: Color) -> void:
    var triangles := Geometry2D.triangulate_polygon(points)
    for i in range(0,triangles.size(),3):
        _triangle(mesh,_vertex(points[triangles[i]],depth),_vertex(points[triangles[i+1]],depth),
            _vertex(points[triangles[i+2]],depth),tint)

static func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
    for point: Vector3 in [a,b,c]:
        mesh.set_color(tint)
        mesh.add_vertex(point)

static func activation(effect: String) -> ArrayMesh:
    if activation_meshes.has(effect):
        return activation_meshes[effect]
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    match effect:
        "turbo":
            for side in [-1.0,1.0]:
                _activation_strip(mesh,Vector3(side*0.63,0.11,-0.38),Vector3(side*1.02,-0.10,2.02),0.36)
                _activation_strip(mesh,Vector3(side*0.49,0.07,0.05),Vector3(side*0.75,-0.12,1.48),0.17)
        "spring":
            for angle in [0.0,PI*0.5]:
                var basis := Basis(Vector3.UP,angle)
                var normal := basis*Vector3.FORWARD
                _activation_strip(mesh,basis*Vector3(-0.64,-0.08,0),Vector3(0,0.68,0),0.22,normal)
                _activation_strip(mesh,basis*Vector3(0.64,-0.08,0),Vector3(0,0.68,0),0.22,normal)
        "aegis":
            # A single surface of segmented protective arcs: no new
            # particle emitter, light, collider or transparent sphere.
            for plane in [0.0,PI*0.5]:
                var basis := Basis(Vector3.UP,plane)
                for sector in range(6):
                    for step in range(4):
                        var a := TAU*(float(sector)+float(step)*0.19)/6.0
                        var b := a+TAU*0.19/6.0
                        var inner_a := basis*Vector3(cos(a)*0.62,sin(a)*0.62,0.0)
                        var outer_a := basis*Vector3(cos(a)*0.79,sin(a)*0.79,0.0)
                        var inner_b := basis*Vector3(cos(b)*0.62,sin(b)*0.62,0.0)
                        var outer_b := basis*Vector3(cos(b)*0.79,sin(b)*0.79,0.0)
                        _triangle(mesh,inner_a,outer_a,outer_b,Color.WHITE)
                        _triangle(mesh,inner_a,outer_b,inner_b,Color.WHITE)
        "slingshot":
            for side in [-1.0,1.0]:
                var nose := Vector3(side*0.42,0.16,-0.75)
                var middle := Vector3(side*1.03,0.10,0.20)
                _activation_strip(mesh,nose,middle,0.24)
                _activation_strip(mesh,middle,Vector3(side*0.66,-0.06,2.1),0.32)
                _activation_strip(mesh,Vector3(side*0.36,0.03,0.26),
                    Vector3(side*0.49,-0.07,1.58),0.12)
        "stabilizer":
            for side in [-1.0,1.0]:
                var front := Vector3(side*0.45,0,-0.58)
                var elbow := Vector3(side*0.91,0,0.17)
                _activation_strip(mesh,front,elbow,0.27)
                _activation_strip(mesh,elbow,Vector3(side*0.69,0,0.85),0.27)
    var result := mesh.commit()
    activation_meshes[effect] = result
    return result

static func _activation_strip(mesh: SurfaceTool, from: Vector3, to: Vector3,
        width: float, normal := Vector3.UP) -> void:
    var across := (to-from).cross(normal).normalized()*width
    var shoulder := from.lerp(to,0.23)
    _triangle(mesh,from,shoulder+across,to+across*0.36,Color.WHITE)
    _triangle(mesh,from,to+across*0.36,to-across*0.36,Color.WHITE)
    _triangle(mesh,from,to-across*0.36,shoulder-across,Color.WHITE)
