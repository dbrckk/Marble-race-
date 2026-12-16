extends RefCounted
## Standard road fixtures use a single cached, closed, opaque mesh. Their
## local unit box is scaled to the original BoxShape3D, never the reverse.
enum Profile { FENDER, GATE, CREST }
const DARK := [Color("#422e28"),Color("#243746"),Color("#2b2731")]
const CASINGS := [Color("#866b4d"),Color("#5c8091"),Color("#6e5153")]
const HARDWARE := [Color("#cb9c66"),Color("#aec8ce"),Color("#bd7650")]
const INK := [Color("#f4bc6d"),Color("#e4c283"),Color("#ffac72")]
static var _assets: Dictionary = {}
static var _paint: Array[StandardMaterial3D] = []

static func apply(body: Node3D, tint: Color, biome: int, kind: Profile) -> void:
    var collision := body.get_child(0) as CollisionShape3D
    var bounds := collision.shape as BoxShape3D
    # Draw exactly where the original art was; never create another mesh node.
    var art := body.get_child(1) as MeshInstance3D
    art.mesh = asset(biome,kind,tint)
    art.scale = bounds.size
    art.material_override = _material(biome,kind)
    art.name = "PurposeBuiltObstacle"

static func _material(biome: int, kind: Profile) -> StandardMaterial3D:
    if _paint.is_empty():
        for world in range(3):
            for form in range(3):
                var surface := StandardMaterial3D.new()
                surface.vertex_color_use_as_albedo = true
                surface.vertex_color_is_srgb = true
                surface.roughness = 0.58 if form == Profile.CREST else [0.45,0.40,0.50][world]
                surface.metallic = 0.13 if form == Profile.CREST else [0.14,0.30,0.39][world]
                _paint.append(surface)
    return _paint[biome*3+kind]

static func asset(biome: int, kind: Profile, tint: Color) -> ArrayMesh:
    # Size is a transform, not part of the asset key, so all variants and
    # rematches reuse the same casting even when a baffle is shortened.
    var key := "%d:%d:%s" % [biome,kind,tint.to_html()]
    if _assets.has(key):
        return _assets[key]
    var dark: Color = DARK[biome]
    var metal: Color = HARDWARE[biome]
    var body := tint.lerp(CASINGS[biome],0.27)
    var s := SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    if kind == Profile.CREST:
        # A low rideable pad: pure solid non-warning colors, parallel
        # grip flutes and a raised bright metal lip, inside the old box.
        _casting(s,[Vector3(0.5,0.47,-0.5),Vector3(0.5,0.5,-0.29),
            Vector3(0.5,0.5,0.24),Vector3(0.46,0.45,0.50),
            Vector3(0.35,0.34,0.465)],
            [dark,body.darkened(0.24),metal,metal.darkened(0.15)],body.darkened(0.16))
        for stripe in range(3):
            var x := float(stripe-1)*0.215
            _top_quad(s,Vector2(x-0.037,-0.285),Vector2(x+0.037,-0.285),
                Vector2(x+0.046,0.277),Vector2(x-0.046,0.277),
                metal.lightened(0.11) if stripe == 1 else tint.lightened(0.19),0.472)
        for rim in [-1.0,1.0]:
            _top_quad(s,Vector2(-0.25,rim*0.245),Vector2(0.25,rim*0.245),
                Vector2(0.25,rim*0.290),Vector2(-0.25,rim*0.290),dark,0.476)
    else:
        var upper := 0.455 if kind == Profile.FENDER else 0.43
        _casting(s,[Vector3(0.44,0.43,-0.5),Vector3(0.5,0.5,-0.34),
            Vector3(0.483,0.479,-0.25),Vector3(0.483,0.479,0.27),
            Vector3(upper,0.442,0.43),Vector3(0.37,0.36,0.50)],
            [dark,metal.darkened(0.26),body.darkened(0.29),body,metal.lerp(body,0.46)],body.lightened(0.08))
        for face in [-1.0,1.0]:
            if kind == Profile.FENDER:
                _fender_face(s,face,dark,metal,INK[biome])
            else:
                _gate_face(s,face,dark,metal,INK[biome],body)
    s.index()
    var mesh := s.commit()
    _assets[key] = mesh
    return mesh

static func _casting(s: SurfaceTool, rings: Array, colors: Array, surface_color: Color) -> void:
    for band in range(rings.size()-1):
        for edge in range(8):
            var next := (edge+1)%8
            var paint: Color = colors[band]
            if edge%2 == 0:
                paint = paint.darkened(0.12)
            _quad(s,_point(rings[band],edge),_point(rings[band],next),
                _point(rings[band+1],next),_point(rings[band+1],edge),paint)
    var top: Vector3 = rings.back()
    var bottom: Vector3 = rings.front()
    for edge in range(1,7):
        _tri(s,_point(top,0),_point(top,edge),_point(top,edge+1),surface_color)
        _tri(s,_point(bottom,0),_point(bottom,edge+1),_point(bottom,edge),surface_color.darkened(0.30))

static func _point(ring: Vector3, index: int) -> Vector3:
    var x: float = ring.x
    var z: float = ring.y
    var corner: float = minf(x,z)*0.22
    # Clockwise-facing top in Godot (the 2D x/z outline is positive).
    var outline := [
        Vector2(-x+corner,-z),Vector2(x-corner,-z),
        Vector2(x,-z+corner),Vector2(x,z-corner),
        Vector2(x-corner,z),Vector2(-x+corner,z),
        Vector2(-x,z-corner),Vector2(-x,-z+corner)]
    return Vector3(outline[index].x,ring.z,outline[index].y)

static func _fender_face(s: SurfaceTool, face: float, dark: Color,
        metal: Color, warning: Color) -> void:
    # Recessed belly and separate metal strike plates; the silhouettes
    # and paint have molded empty corners instead of a box-shaped decal.
    _front_quad(s,face,Vector2(-0.39,-0.18),Vector2(-0.30,0.22),
        Vector2(0.33,0.22),Vector2(0.40,-0.18),dark,0.485)
    for index in range(3):
        var x := float(index-1)*0.226
        _front_quad(s,face,Vector2(x-0.106,-0.123),Vector2(x-0.056,0.139),
            Vector2(x+0.102,0.139),Vector2(x+0.052,-0.123),
            warning if index == 1 else metal,0.490)
    _front_quad(s,face,Vector2(-0.40,0.213),Vector2(-0.35,0.264),
        Vector2(0.35,0.264),Vector2(0.40,0.213),metal,0.495)
    _front_quad(s,face,Vector2(-0.34,-0.202),Vector2(-0.38,-0.16),
        Vector2(0.38,-0.16),Vector2(0.34,-0.202),metal.darkened(0.32),0.494)

static func _gate_face(s: SurfaceTool, face: float, dark: Color,
        metal: Color, warning: Color, body: Color) -> void:
    # A banded pneumatic post, taller and more vertical than the fender.
    _front_quad(s,face,Vector2(-0.302,-0.195),Vector2(-0.23,0.246),
        Vector2(0.24,0.246),Vector2(0.302,-0.195),dark,0.484)
    _front_quad(s,face,Vector2(-0.141,-0.158),Vector2(-0.122,0.16),
        Vector2(0.12,0.16),Vector2(0.14,-0.158),metal,0.490)
    _front_quad(s,face,Vector2(-0.10,-0.112),Vector2(-0.087,0.121),
        Vector2(0.087,0.121),Vector2(0.10,-0.112),body,0.494)
    _front_quad(s,face,Vector2(-0.311,0.161),Vector2(-0.276,0.215),
        Vector2(0.276,0.215),Vector2(0.312,0.161),warning,0.496)
    for flank in [-1.0,1.0]:
        var x: float = flank*0.214
        _front_quad(s,face,Vector2(x-0.031,-0.15),Vector2(x-0.031,-0.105),
            Vector2(x+0.031,-0.105),Vector2(x+0.031,-0.15),metal,0.497)

static func _front_quad(s: SurfaceTool, face: float, a: Vector2, b: Vector2,
        c: Vector2, d: Vector2, color: Color, depth: float) -> void:
    _quad(s,Vector3(a.x*face,a.y,depth*face),Vector3(b.x*face,b.y,depth*face),
        Vector3(c.x*face,c.y,depth*face),Vector3(d.x*face,d.y,depth*face),color)

static func _top_quad(s: SurfaceTool, a: Vector2, b: Vector2,
        c: Vector2, d: Vector2, color: Color, height: float) -> void:
    var p := Vector3(a.x,height,a.y)
    var q := Vector3(b.x,height,b.y)
    var r := Vector3(c.x,height,c.y)
    var t := Vector3(d.x,height,d.y)
    if (b-a).cross(c-a) > 0.0:
        _quad(s,p,q,r,t,color)
    else:
        _quad(s,p,t,r,q,color)

static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
        d: Vector3, color: Color) -> void:
    _tri(s,a,b,c,color)
    _tri(s,a,c,d,color)

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
    var n := (c-a).cross(b-a).normalized()
    for point in [a,b,c]:
        s.set_color(color)
        s.set_normal(n)
        s.add_vertex(point)
