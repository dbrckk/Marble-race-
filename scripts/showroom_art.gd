extends RefCounted
## Reusable model kits. Every mesh has one opaque surface; fixtures replace
## the shelf/block pairs and globes rather than adding a second art layer.
const Parts = preload("res://scripts/biome_signature.gd")
const CASE := [Color("#42342b"), Color("#20364b"), Color("#302a31")]
const METAL := [Color("#bc824b"), Color("#638ca3"), Color("#99553c")]
const TRIM := [Color("#f5cb7e"), Color("#b7eef7"), Color("#ffb06a")]
static var cache := {}
static var _detailed_lamps: Dictionary = {}

static func detailed_lamp(theme: int) -> ArrayMesh:
    if _detailed_lamps.has(theme):
        return _detailed_lamps[theme]
    var path: String = [
        "res://assets/models/luminaire_woodworks.glb",
        "res://assets/models/luminaire_glacier.glb",
        "res://assets/models/luminaire_forge.glb"
    ][theme]
    var scene := load(path) as PackedScene
    if scene == null:
        return kit(theme)["lamp"]
    var asset := scene.instantiate()
    var model := asset as MeshInstance3D
    if model == null:
        var geometry_nodes := asset.find_children("*","MeshInstance3D",true,false)
        if geometry_nodes.size() == 1:
            model = geometry_nodes.front() as MeshInstance3D
    if model == null or model.mesh == null or model.mesh.get_surface_count() != 1:
        asset.free()
        return kit(theme)["lamp"]
    var geometry: Array = model.mesh.surface_get_arrays(0)
    asset.free()
    var paint: PackedColorArray = geometry[Mesh.ARRAY_COLOR]
    # Keep the existing sRGB fixture material. glTF vertex paint is linear.
    for i in paint.size():
        paint[i] = paint[i].linear_to_srgb()
    geometry[Mesh.ARRAY_COLOR] = paint
    var result := ArrayMesh.new()
    result.resource_name = "AuthoredSuspension_%d" % theme
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,geometry)
    _detailed_lamps[theme] = result
    return result


static func _start() -> SurfaceTool:
    var s := SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    return s

static func _block(s: SurfaceTool, at: Vector3, size: Vector3, color: Color, tilt := 0.0) -> void:
    Parts._append_box(s,size,Basis(Vector3.BACK,tilt),at,color)

static func _disc(s: SurfaceTool, at: Vector3, radius: float, depth: float, color: Color, sides := 12) -> void:
    Parts._append_taper(s,radius,radius,depth,0.0,sides,color,at,Basis(Vector3.RIGHT,PI*0.5))

# Tiered relief plate with genuinely cut corners and lit bevel normals.
# The same wall shell remains a single opaque surface on mobile.
static func _outline(size: Vector2, c: float) -> PackedVector2Array:
    var w := size.x*0.5
    var h := size.y*0.5
    return PackedVector2Array([
        Vector2(-w+c,-h),Vector2(-w,-h+c),Vector2(-w,h-c),Vector2(-w+c,h),
        Vector2(w-c,h),Vector2(w,h-c),Vector2(w,-h+c),Vector2(w-c,-h)])

static func _face(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ink: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for vertex in [a,b,c]:
        tool.set_color(ink)
        tool.set_normal(normal)
        tool.add_vertex(vertex)

static func _plate(tool: SurfaceTool, center: Vector3, size: Vector2,
        cut: float, depth: float, rim: Color, panel: Color) -> void:
    # Commit direct triangles locally before joining them to indexed
    # primitive meshes. Mixed index streams can otherwise omit faces.
    var plate := _start()
    var outer := _outline(size,cut)
    var inner := _outline(size-Vector2(0.21,0.18),cut*0.76)
    for i in outer.size():
        var j := (i+1)%outer.size()
        var a := center+Vector3(outer[i].x,outer[i].y,-depth)
        var b := center+Vector3(outer[j].x,outer[j].y,-depth)
        var c := center+Vector3(inner[j].x,inner[j].y,0)
        var d := center+Vector3(inner[i].x,inner[i].y,0)
        var bevel := rim.lightened(0.13) if i < 5 else rim.darkened(0.15)
        _face(plate,a,b,c,bevel)
        _face(plate,a,c,d,bevel)
        _face(plate,center,d,c,panel)
    plate.index()
    tool.append_from(plate.commit(),0,Transform3D.IDENTITY)

static func _theme_panel(tool: SurfaceTool, theme: int,
        dark: Color, metal: Color, trim: Color) -> void:
    var cut: float = [0.20,0.53,0.33][theme]
    # Closed chassis avoids visually floating hardware when viewed
    # edge-on from chase. The cut shell projects past it into the room.
    _block(tool,Vector3(0,0,0.015),Vector3(7.46,1.88,0.52),dark.darkened(0.10))
    _plate(tool,Vector3(0,0,0.32),Vector2(7.85,2.18),cut,0.58,metal,dark)
    for sign_value in [-1,1]:
        var side := float(sign_value)
        _plate(tool,Vector3(side*2.50,0,0.36),Vector2(2.34,1.42),
            cut*0.63,0.045,metal.darkened(0.1),dark.darkened(0.16))
        match theme:
            0:
                # Fine marquetry on each wing and engraved brass end cuffs.
                for bar in 3:
                    _block(tool,Vector3(side*2.50,float(bar-1)*0.27,0.38),
                        Vector3(1.40 if bar == 1 else 1.01,0.095,0.055),
                        trim if bar == 1 else metal.lightened(0.11))
                _block(tool,Vector3(side*3.48,0,0.38),Vector3(0.12,0.94,0.06),metal)
            1:
                # Twin inset facets read like frosted enamel instead of a
                # rectangular plank. Colored volumes are still opaque.
                for shard in 3:
                    _block(tool,Vector3(side*(2.08+float(shard)*0.43),0.015,0.40),
                        Vector3(0.15,0.70+float(shard%2)*0.17,0.064),
                        trim if shard == 1 else metal.lightened(0.25),side*0.51)
                _block(tool,Vector3(side*3.15,-0.43,0.383),Vector3(0.86,0.063,0.047),trim)
            _:
                # Cast cooling louvers and a thin safety-painted rim.
                for grille in 4:
                    _block(tool,Vector3(side*2.50,float(grille)*0.23-0.34,0.40),
                        Vector3(1.63,0.11,0.085),metal.lightened(0.18 if grille%2 == 0 else 0.02))
                _block(tool,Vector3(side*3.46,0,0.405),Vector3(0.105,0.93,0.06),trim)
        for corner in [-1,1]:
            _disc(tool,Vector3(side*3.51,float(corner)*0.71,0.31),
                0.055,0.035,trim,6)

static func _theme_lamp(tool: SurfaceTool, theme: int,
        dark: Color, metal: Color, trim: Color) -> void:
    # Preserve the suspension beam and the original lamp anchor used by
    # actual lighting and camera culling. Only the baked shade changes.
    _block(tool,Vector3(0,0.94,0),Vector3(33.0,0.18,0.21),dark)
    match theme:
        0:
            # Turned brass collar, spun enamel dome and inset ivory lens.
            Parts._append_taper(tool,0.25,0.37,0.27,0.71,8,dark)
            Parts._append_taper(tool,0.41,0.30,0.10,0.59,12,trim)
            Parts._append_taper(tool,0.36,0.77,0.30,0.41,12,metal)
            Parts._append_taper(tool,0.77,1.16,0.20,0.16,12,metal.darkened(0.18))
            Parts._append_taper(tool,1.16,1.19,0.10,0.015,12,trim)
            Parts._append_taper(tool,1.00,0.84,0.105,-0.074,12,Color("#ffe3a2"))
            Parts._append_taper(tool,0.38,0.32,0.060,-0.16,8,metal)
        1:
            # Ice lab: armored rectangular rails protect four inset
            # hexagonal ceramic cells. Their edges catch the blue fill.
            _block(tool,Vector3(0,0.59,0),Vector3(0.46,0.56,0.45),dark)
            _block(tool,Vector3(0,0.29,0),Vector3(2.38,0.27,1.29),metal)
            _block(tool,Vector3(0,0.135,0),Vector3(2.41,0.10,1.30),dark)
            for x in [-0.71,-0.24,0.24,0.71]:
                Parts._append_taper(tool,0.24,0.31,0.19,-0.03,6,
                    trim,Vector3(float(x),0.0,0))
            for s in [-1,1]:
                _block(tool,Vector3(0,0.11,float(s)*0.65),Vector3(2.48,0.20,0.16),trim)
                _block(tool,Vector3(float(s)*1.13,0.36,0),Vector3(0.20,0.30,1.08),metal.lightened(0.21))
        _:
            # Foundry: an armored twin lamp with open-looking dark heat
            # slots, cast ribs, copper feeders and two separate lenses.
            _block(tool,Vector3(0,0.67,0),Vector3(0.43,0.49,0.55),dark)
            _block(tool,Vector3(0,0.45,0),Vector3(2.60,0.13,0.60),metal)
            for i in [-1,1]:
                var x := float(i)*0.65
                _block(tool,Vector3(x,0.24,0),Vector3(1.26,0.38,1.24),dark)
                _block(tool,Vector3(x,0.015,0),Vector3(1.21,0.13,1.18),metal)
                for rib in [-1,0,1]:
                    _block(tool,Vector3(x+float(rib)*0.26,0.34,0.59),
                        Vector3(0.14,0.26,0.16),metal.lightened(0.18))
                Parts._append_taper(tool,0.50,0.43,0.14,-0.085,8,trim,Vector3(x,0,0))

static func kit(theme: int) -> Dictionary:
    if cache.has(theme):
        return cache[theme]
    var dark: Color = CASE[theme]
    var metal: Color = METAL[theme]
    var trim: Color = TRIM[theme]
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.roughness = 0.51
    paint.metallic = 0.18
    var shell := _start()
    # Local +Z faces the racing line.
    _theme_panel(shell,theme,dark,metal,trim)
    var emblem := _start()
    _disc(emblem,Vector3.ZERO,1.41,0.29,dark,16)
    _disc(emblem,Vector3(0,0,0.16),1.32,0.12,metal,16)
    _disc(emblem,Vector3(0,0,0.24),1.16,0.10,dark,16)
    if theme == 0:
        # Brass clockwork wheel, inset axle and ten separate rim teeth.
        for i in 10:
            var a := TAU*float(i)/10.0
            _block(emblem,Vector3(-sin(a)*0.84,cos(a)*0.84,0.38),Vector3(0.30,0.39,0.15),trim,a)
        _disc(emblem,Vector3(0,0,0.39),0.83,0.16,trim)
        _disc(emblem,Vector3(0,0,0.49),0.48,0.11,dark)
        _disc(emblem,Vector3(0,0,0.56),0.24,0.09,metal,8)
    elif theme == 1:
        for i in 6:
            var a := TAU*float(i)/6.0
            var basis := Basis(Vector3.BACK,a)
            _block(emblem,basis*Vector3(0,0.51,0.39),Vector3(0.14,1.04,0.14),trim,a)
            for side in [-1,1]:
                _block(emblem,basis*Vector3(side*0.14,0.69,0.39),Vector3(0.12,0.47,0.13),trim,a-side*0.74)
        _disc(emblem,Vector3(0,0,0.49),0.30,0.10,metal,6)
    else:
        # Industrial foundry mark: a broad anvil over a tapered foot.
        _block(emblem,Vector3(0,0.28,0.39),Vector3(1.77,0.31,0.17),trim)
        _block(emblem,Vector3(0,-0.04,0.39),Vector3(0.70,0.50,0.17),trim)
        _block(emblem,Vector3(0,-0.41,0.39),Vector3(1.22,0.25,0.17),trim)
        for side in [-1,1]:
            _block(emblem,Vector3(side*0.44,0.02,0.39),Vector3(0.16,0.61,0.15),trim,-side*0.76)
    var shade := _start()
    _theme_lamp(shade,theme,dark,metal,trim)
    shell.index()
    emblem.index()
    shade.index()
    cache[theme] = {"shell":shell.commit(),"emblem":emblem.commit(),"lamp":shade.commit(),"paint":paint}
    return cache[theme]
