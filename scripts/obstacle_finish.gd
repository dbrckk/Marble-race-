extends Node3D
## Instanced toy obstacle detail for 100+ bumpers. All artwork is collision-free.
## Four batches rather than hundreds of extra MeshInstance3D draw calls.
# Per-world tooling and paint: turned timber, machined ice and cast iron.
const PegArt = preload("res://scripts/peg_art.gd")
const POST_SIDES := [10,8,9]
const POST_PHASE := [0.0,PI/8.0,PI/10.0]
const POST_PAINT := [
    [Color("#3d342d"),Color("#796044"),Color("#9a7957"),Color("#ffc96d"),Color("#382a22"),Color("#ffe6a3")],
    [Color("#243443"),Color("#436981"),Color("#6495a9"),Color("#e0c075"),Color("#244552"),Color("#e3ffff")],
    [Color("#292730"),Color("#51434d"),Color("#7e5d58"),Color("#ffb566"),Color("#422931"),Color("#ffcf83")]
]
static var _post_assets: Dictionary = {}
var biome := 0
var posts: Array[Dictionary] = []
var blocks: Array[Dictionary] = []
var post_count := 0
var block_count := 0
var _post_bodies: MultiMesh
var _post_caps: MultiMesh

func register_post(location: Vector3, radius: float, height: float, pigment: Color) -> void:
    posts.append({"pos":location, "radius":radius, "height":height, "color":pigment})

func register_block(local_transform: Transform3D, size: Vector3, pigment: Color) -> void:
    blocks.append({"transform":local_transform, "size":size, "color":pigment})

func _make_batch(name_text: String, geometry: Mesh, count: int, metallic: float, roughness: float) -> MultiMesh:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color.WHITE
    mat.vertex_color_use_as_albedo = true
    mat.metallic = metallic
    mat.roughness = roughness
    mat.vertex_color_is_srgb = true
    if geometry is ArrayMesh:
        (geometry as ArrayMesh).surface_set_material(0,mat)
    elif geometry is PrimitiveMesh:
        (geometry as PrimitiveMesh).material = mat
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = geometry
    batch.instance_count = count
    var art := MultiMeshInstance3D.new()
    art.name = name_text
    art.multimesh = batch
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(art)
    return batch

func rebuild() -> void:
    _post_bodies = null
    _post_caps = null
    for child in get_children():
        child.queue_free()
    post_count = posts.size()
    block_count = blocks.size()
    if post_count > 0:
        _build_post_details()
    if block_count > 0:
        _build_block_details()

func _build_post_details() -> void:
    var bodies := _make_batch("PostTooling",post_asset(biome,0),post_count,0.12,0.56)
    var caps := _make_batch("PostCrownInlays",post_asset(biome,1),post_count,0.34,0.32)
    _post_bodies = bodies
    _post_caps = caps
    for i in range(post_count):
        var item: Dictionary = posts[i]
        var pos: Vector3 = item["pos"]
        var radius: float = item["radius"]
        var height: float = item["height"]
        var tint: Color = item["color"]
        var pose := Transform3D(Basis().scaled(Vector3(radius,height,radius)),pos)
        bodies.set_instance_transform(i,pose)
        bodies.set_instance_color(i,Color.WHITE.lerp(tint,0.08))
        caps.set_instance_transform(i,pose)
        caps.set_instance_color(i,Color.WHITE.lerp(tint,0.20))

func set_post_quality(quality: int) -> void:
    if _post_bodies == null or _post_caps == null:
        return
    var shell := post_asset(biome,0)
    var crown := post_asset(biome,1)
    if quality > 0:
        var detailed_shell := PegArt.piece(biome,0)
        var detailed_crown := PegArt.piece(biome,1)
        if detailed_shell != null and detailed_crown != null:
            if _post_bodies.mesh != detailed_shell:
                detailed_shell.surface_set_material(0,shell.surface_get_material(0))
                detailed_crown.surface_set_material(0,crown.surface_get_material(0))
                _post_bodies.mesh = detailed_shell
                _post_caps.mesh = detailed_crown
            return
    if _post_bodies.mesh != shell:
        _post_bodies.mesh = shell
        _post_caps.mesh = crown

static func post_asset(variant: int, piece: int) -> ArrayMesh:
    var key := variant*2+piece
    if _post_assets.has(key):
        return _post_assets[key]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    append_post(surface,Transform3D.IDENTITY,variant,piece)
    surface.index()
    var geometry := surface.commit()
    _post_assets[key] = geometry
    return geometry

# The same tooling is baked into the opening/final module's existing surface
# and instanced for general-course pegs. The xz radius is <= 1 throughout,
# and the full height is -0.5..0.5 before scaling to the physical cylinder.
static func append_post(surface: SurfaceTool, pose: Transform3D,
        variant: int, piece: int) -> void:
    var ink: Array = POST_PAINT[variant]
    var crown: float = [0.93,0.78,0.87][variant]
    var sides: int = POST_SIDES[variant]
    var phase: float = POST_PHASE[variant]
    var rings: PackedVector2Array
    var colors: PackedColorArray
    if piece == 0:
        rings = PackedVector2Array([
            Vector2(0,-0.5),Vector2(0.92,-0.5),Vector2(1,-0.40),
            Vector2(0.84,-0.30),Vector2(crown,0.29)])
        colors = PackedColorArray([ink[0],ink[0],ink[1],ink[2]])
    else:
        rings = PackedVector2Array([
            Vector2(crown,0.29),Vector2(1,0.34),Vector2(1,0.41),
            Vector2(0.64,0.50),Vector2(0.52,0.47),Vector2(0,0.47)])
        colors = PackedColorArray([ink[4],ink[3],ink[5],ink[4],ink[3]])
    var normal_transform := pose.basis.inverse().transposed()
    for band in range(rings.size()-1):
        for facet in range(sides):
            var angle := phase+TAU*float(facet)/float(sides)
            var next := phase+TAU*float(facet+1)/float(sides)
            var a := _profile_point(rings[band],angle)
            var b := _profile_point(rings[band],next)
            var c := _profile_point(rings[band+1],next)
            var d := _profile_point(rings[band+1],angle)
            var tint: Color = colors[band]
            if piece == 0 and band == 3:
                # The broad barrel retains engraved longitudinal visual grooves.
                tint = (ink[1] as Color) if facet % 4 == 0 else tint
            if piece == 1 and band == 1 and facet % 4 == 0:
                # Dark lug apertures segment the race-readable safety band.
                tint = tint.darkened(0.44)
            _post_triangle(surface,pose,normal_transform,a,b,c,tint)
            _post_triangle(surface,pose,normal_transform,a,c,d,tint)

static func _profile_point(profile: Vector2, angle: float) -> Vector3:
    return Vector3(cos(angle)*profile.x,profile.y,sin(angle)*profile.x)

static func _post_triangle(surface: SurfaceTool, pose: Transform3D,
        normal_transform: Basis, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
    var normal := (c-a).cross(b-a)
    if normal.length_squared() <= 0.00000001:
        return
    normal = (normal_transform*normal).normalized()
    for point in [a,b,c]:
        surface.set_color(tint)
        surface.set_normal(normal)
        surface.add_vertex(pose*point)

func _build_block_details() -> void:
    var plate_mesh := BoxMesh.new()
    plate_mesh.size = Vector3.ONE
    var dark_mesh := BoxMesh.new()
    dark_mesh.size = Vector3.ONE
    var top := _make_batch("ObstacleInsetPlates",plate_mesh,block_count,0.17,0.35)
    var foot := _make_batch("ObstacleRubberFootings",dark_mesh,block_count,0.01,0.77)
    for i in range(block_count):
        var item: Dictionary = blocks[i]
        var holder: Transform3D = item["transform"]
        var size: Vector3 = item["size"]
        var tint: Color = item["color"]
        var top_scale := Basis().scaled(Vector3(size.x*0.79,0.043,size.z*0.72))
        var foot_scale := Basis().scaled(Vector3(size.x*0.92,0.13,size.z*0.90))
        top.set_instance_transform(i,holder * Transform3D(top_scale,Vector3(0,size.y*0.5+0.024,0)))
        foot.set_instance_transform(i,holder * Transform3D(foot_scale,Vector3(0,-size.y*0.48,0)))
        top.set_instance_color(i,tint.lightened(0.17))
        foot.set_instance_color(i,Color("#384047"))
