extends MeshInstance3D
## Flush timing apron and two open-wing landmarks share one render surface.
const Visuals = preload("res://scripts/visuals.gd")
const VertexArt = preload("res://scripts/peg_art.gd")
const SIDE_OFFSET := 6.78
const SIGN_HEIGHT := [3.38,3.54,3.68]
const SIGN_FONT = preload("res://assets/fonts/Rajdhani-Bold.ttf")
const PALETTES := [
    [Color("#815338"),Color("#c28650"),Color("#f2c172")],
    [Color("#2a536d"),Color("#54a2c5"),Color("#a4eff7")],
    [Color("#40323e"),Color("#915141"),Color("#ffae70")]
]
static var _meshes: Dictionary = {}
static var _showcase: Dictionary = {}
var _biome := 0
static var _material: StandardMaterial3D

func setup(biome: int, grade: float) -> void:
    _biome = biome
    if not _meshes.has(biome):
        _meshes[biome] = _build(biome)
    mesh = _meshes[biome]
    if _material == null:
        _material = StandardMaterial3D.new()
        _material.vertex_color_use_as_albedo = true
        _material.vertex_color_is_srgb = true
        _material.roughness = 0.48
        _material.metallic = 0.19
    material_override = _material
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    rotation.x = -atan(grade)
    var french := TranslationServer.get_locale().begins_with("fr")
    var caption := "ARRIVÉE" if french else "FINISH"
    var font_size := 56 if french else 64
    const SIGN_PIXELS := 0.0116
    const OUTLINE := 7
    # Fit the 1.92 m plaque including both outline edges, without shrinking cap height.
    var width := (SIGN_FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+
        OUTLINE*2)*SIGN_PIXELS
    for side in [-1.0,1.0]:
        var sign := Label3D.new()
        sign.text = caption
        sign.font = SIGN_FONT
        sign.font_size = font_size
        sign.pixel_size = SIGN_PIXELS
        sign.outline_size = OUTLINE
        sign.scale.x = minf(1.0,1.86/maxf(0.01,width))
        sign.position = Vector3(side*SIDE_OFFSET,SIGN_HEIGHT[biome],0.57)
        sign.modulate = [Color("#fff2da"),Color("#eafaff"),Color("#ffead1")][biome]
        add_child(sign)

func set_art_quality(quality: int) -> void:
    if quality <= 0:
        mesh = _meshes[_biome]
        return
    if not _showcase.has(_biome):
        var shape := _load_showcase(_biome)
        _showcase[_biome] = _build(_biome,shape) if shape != null else _meshes[_biome]
    mesh = _showcase[_biome]

static func _load_showcase(biome: int) -> ArrayMesh:
    var path: String = [
        "res://assets/models/finish_wing_woodworks.glb",
        "res://assets/models/finish_wing_glacier.glb",
        "res://assets/models/finish_wing_forge.glb"
    ][biome]
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var root := scene.instantiate()
    var model := root as MeshInstance3D
    if model == null:
        var geometry_nodes := root.find_children("*","MeshInstance3D",true,false)
        if geometry_nodes.size() == 1:
            model = geometry_nodes.front() as MeshInstance3D
    if model == null or model.mesh == null or model.mesh.get_surface_count() != 1:
        root.free()
        return null
    var data: Array = model.mesh.surface_get_arrays(0)
    root.free()
    var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
    for i in colors.size():
        colors[i] = colors[i].linear_to_srgb()
    data[Mesh.ARRAY_COLOR] = colors
    var art := ArrayMesh.new()
    art.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    return art

static func _build(biome: int,showcase: ArrayMesh = null) -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var palette: Array = PALETTES[biome]
    var dark: Color = [Color("#342a27"),Color("#17354f"),Color("#302730")][biome]
    var white: Color = [Color("#f8ecd5"),Color("#f1f8fb"),Color("#f8e9da")][biome]
    if showcase == null:
        _stock_apron(surface,biome,palette[2],white)
    else:
        _timing_apron(surface,biome)
        # Keep the new flush timing paint and original Blender towers in
        # the same single opaque surface. No collision or tracker is attached.
        VertexArt.stamp(surface,showcase,Transform3D.IDENTITY)
        surface.index()
        var detailed := surface.commit()
        detailed.resource_name = "FinishShowcase_%d" % biome
        return detailed
    for side in [-1.0,1.0]:
        var x: float = side*SIDE_OFFSET
        var y: float = SIGN_HEIGHT[biome]
        # All geometry above the stripe stays outside the same open race
        # window, with no beam across the lane, including all upper lenses.
        _box(surface,Vector3(x+side*0.13,0.17,0.0),Vector3(1.33,0.34,1.17),dark)
        _box(surface,Vector3(x+side*0.13,0.35,0.01),Vector3(1.20,0.10,1.04),palette[1])
        match biome:
            0:
                _timber_wing(surface,x,side,palette,dark)
            1:
                _ice_wing(surface,x,side,palette,dark)
            _:
                _forge_wing(surface,x,side,palette,dark)
        # Recessed timing plaque. The original two Label3Ds still draw over
        # these faces and remain at the exact same world-space locations.
        _profile(surface,x,side,[[-1.10,y-0.31],[-0.94,y-0.46],[0.93,y-0.46],
            [1.12,y-0.28],[1.10,y+0.31],[0.91,y+0.45],[-0.93,y+0.45],
            [-1.10,y+0.28]],0.10,0.74,palette[1])
        _box(surface,Vector3(x,y,0.474),Vector3(1.94,0.57,0.105),dark)
        _box(surface,Vector3(x,y+0.38,0.46),Vector3(1.92,0.061,0.152),palette[2])
        for tile in range(8):
            var tint: Color = white if tile%2 == 0 else dark
            _box(surface,Vector3(x+(float(tile)-3.5)*0.22,y-0.344,0.489),
                Vector3(0.218,0.074,0.074),tint)
    surface.index()
    return surface.commit()

static func _stock_apron(surface: SurfaceTool, biome: int, accent: Color, white: Color) -> void:
    var tile_depth := 0.52 if biome == 0 else 0.38
    _floor_patch(surface,-6.37,6.37,-tile_depth-0.144,tile_depth+0.144,
        0.050,Color("#171c27"))
    for row in range(2):
        var near := float(row-1)*tile_depth
        for tile in range(12):
            var x := float(tile-6)*1.06
            var paint := white if (tile+row)%2 == 0 else Color("#212833")
            _floor_patch(surface,x,x+1.06,near,near+tile_depth,0.058,paint)
    for edge in [-1.0,1.0]:
        var z: float = edge*(tile_depth+0.076)
        for block in range(3):
            var x := float(block-1)*4.12
            _floor_patch(surface,x-1.94,x+1.94,z-0.024,z+0.024,0.057,accent)

static func _timing_apron(surface: SurfaceTool, biome: int) -> void:
    # Ivory timing ceramic in a material-matched face: bronze/ebony,
    # porcelain/slate or pale alloy/oxide. Positive Z faces the racers.
    # Two equal-depth checker rows still meet exactly at the timing plane.
    const DARK := [Color("#30262a"),Color("#172737"),Color("#201e29")]
    const LIGHT := [Color("#fff0cf"),Color("#eafaff"),Color("#fff1dc")]
    const INLAY := [Color("#d39958"),Color("#80d0e0"),Color("#df9464")]
    const LAND := [Color("#5a4034"),Color("#304c64"),Color("#53333c")]
    const DEPTH := 0.74
    _floor_patch(surface,-6.37,6.37,-0.98,0.98,0.050,LAND[biome])
    for row in range(2):
        var near := float(row-1)*DEPTH
        for tile in range(12):
            var x := float(tile-6)*1.06
            var paint: Color = LIGHT[biome] if (tile+row)%2 == 0 else DARK[biome]
            # A soft longitudinal shine within the tiles, no directional
            # arrow or animation. Opposite rows mirror about z=0.
            var shaded := paint.darkened(0.13) if (tile+row)%2 == 0 else paint.lightened(0.08)
            _floor_patch(surface,x,x+1.06,near,near+DEPTH,0.058,
                shaded if row == 0 else paint,paint if row == 0 else shaded,true)
    for edge in [-1.0,1.0]:
        var z: float = edge*0.86
        # Reuse the six old accent quads, with a wider satin band in
        # three matching segments. The center break is never a route cue.
        for block in range(3):
            var x := float(block-1)*4.12
            var tint: Color = INLAY[biome] if block == 1 else INLAY[biome].darkened(0.12)
            _floor_patch(surface,x-1.94,x+1.94,z-0.055,z+0.055,0.057,tint)

static func _timber_wing(surface: SurfaceTool, x: float, side: float,
        palette: Array, dark: Color) -> void:
    # Laminated bent timber and an open stopwatch yoke. The branching
    # silhouette is visible even through the foreground chase rail.
    _profile(surface,x,side,[[-0.45,0.38],[0.37,0.38],[0.31,2.50],[0.28,3.98],
        [0.61,5.08],[0.40,5.34],[0.05,5.28],[-0.24,4.27],
        [-0.39,3.04],[-0.35,1.06]],-0.075,0.75,palette[0])
    _profile(surface,x,side,[[0.33,0.38],[0.98,0.38],[0.94,1.67],[0.78,2.80],
        [0.91,4.34],[1.31,5.22],[1.12,5.50],[0.82,5.32],[0.52,4.58],
        [0.53,3.15],[0.48,1.38]],0.09,0.67,dark)
    for row in [0.72,1.67,2.70,4.44]:
        _box(surface,Vector3(x+side*0.09,row,0.04),Vector3(0.94,0.089,0.89),palette[2])
    var center := Vector2(0.72,5.61)
    _medal(surface,x,side,center,0.81,0.165,0.66,palette[1],16)
    _medal(surface,x,side,center,0.68,0.490,0.085,dark,16)
    _medal(surface,x,side,center,0.58,0.534,0.058,palette[0],14)
    for tick in range(8):
        var angle := TAU*float(tick)/8.0
        var offset := center+Vector2.from_angle(angle)*0.48
        _box(surface,Vector3(x+side*offset.x,offset.y,0.573),
            Vector3(0.105,0.037,0.038),palette[2],side*angle)
    _box(surface,Vector3(x+side*(center.x+0.126),center.y+0.09,0.576),
        Vector3(0.41,0.042,0.047),palette[2],side*0.69)

static func _ice_wing(surface: SurfaceTool, x: float, side: float,
        palette: Array, dark: Color) -> void:
    # Tall asymmetric split keels and pale face facets on the ridge.
    _profile(surface,x,side,[[-0.40,0.40],[0.46,0.37],[0.68,2.10],[0.41,3.16],
        [0.39,4.84],[0.00,6.43],[-0.29,6.02],[-0.54,4.56],[-0.52,2.95]],
        -0.02,0.75,palette[1])
    _profile(surface,x,side,[[0.23,0.45],[0.88,0.42],[1.57,2.21],
        [1.25,4.83],[1.46,5.77],[0.98,5.27],[0.83,4.30],[0.42,3.48]],
        -0.07,0.71,palette[0])
    _profile(surface,x,side,[[-0.46,4.73],[-0.24,6.06],[0.00,6.43],
        [0.12,5.09],[-0.06,4.61]],0.19,0.45,palette[2])
    _profile(surface,x,side,[[0.82,3.35],[1.13,4.96],[1.46,5.77],
        [1.35,4.57],[1.24,3.94]],0.205,0.39,palette[1].lightened(0.24))
    _profile(surface,x,side,[[-0.43,0.78],[-0.20,0.65],[0.14,1.90],
        [0.03,2.90],[-0.13,2.12]],0.30,0.20,dark)
    _profile(surface,x,side,[[-0.34,0.96],[-0.24,0.84],[0.03,1.89],
        [-0.02,2.35],[-0.16,1.78]],0.357,0.102,palette[2])

static func _forge_wing(surface: SurfaceTool, x: float, side: float,
        palette: Array, dark: Color) -> void:
    # Twin matte support stacks, stepped copper floodlight hood and an
    # inset array: a lighting look baked to the same unlit/no-shadow surface.
    _profile(surface,x,side,[[-0.47,0.40],[0.52,0.40],[0.46,2.02],
        [0.36,3.37],[0.38,5.71],[0.25,6.09],[-0.32,6.09],
        [-0.43,5.69],[-0.33,3.35],[-0.46,2.05]],0.0,0.84,palette[0])
    _profile(surface,x,side,[[0.38,0.37],[0.96,0.37],[1.16,1.63],
        [1.07,4.55],[1.29,5.19],[1.11,5.66],[0.74,5.66],[0.64,4.54]],
        0.08,0.78,dark)
    _profile(surface,x,side,[[-0.57,5.39],[1.31,5.39],[1.46,5.78],
        [1.25,6.07],[-0.46,6.07],[-0.67,5.76]],0.081,0.83,palette[1])
    _box(surface,Vector3(x+side*0.43,5.72,0.523),Vector3(1.66,0.43,0.095),dark)
    for col in range(5):
        for row in range(2):
            var offset := 0.43+(float(col)-2.0)*0.255
            var tint: Color = palette[2] if row == 0 else palette[1].lightened(0.31)
            _box(surface,Vector3(x+side*offset,5.64+float(row)*0.16,0.584),
                Vector3(0.18,0.093,0.065),tint)
    for vent in range(5):
        var y := 0.77+0.272*float(vent)
        _box(surface,Vector3(x+side*0.14,y,0.438),
            Vector3(0.68,0.12,0.096),palette[1] if vent%2==0 else dark)

static func _medal(surface: SurfaceTool, x: float, side: float, center: Vector2,
        radius: float, z: float, thickness: float, tint: Color, sides: int) -> void:
    var outline: Array = []
    for facet in range(sides):
        var point := center+Vector2.from_angle(TAU*float(facet)/float(sides))*radius
        outline.append([point.x,point.y])
    _profile(surface,x,side,outline,z,thickness,tint)

static func _floor_patch(surface: SurfaceTool,left: float,right: float,
        near: float,far: float,y: float,paint: Color,
        far_paint := Color.WHITE,blend := false) -> void:
    var points := [Vector3(left,y,near),Vector3(right,y,near),
        Vector3(right,y,far),Vector3(left,y,far)]
    for corner in [0,1,2,0,2,3]:
        surface.set_color(far_paint if blend and corner >= 2 else paint)
        surface.set_normal(Vector3.UP)
        surface.add_vertex(points[corner])

static func _profile(surface: SurfaceTool, x: float, side: float, points: Array,
        z: float, thickness: float, color: Color) -> void:
    var outline := PackedVector2Array()
    for point in points:
        outline.append(Vector2(x+side*float(point[0]),float(point[1])))
    Visuals.append_extruded_profile(surface,outline,z,thickness,color)

static func _box(surface: SurfaceTool, at: Vector3, size: Vector3, tint: Color,
        angle := 0.0) -> void:
    # Native BoxMesh supplies clockwise indices for trim. Avoid borrowing
    # the shared rounded shell's opposite cover winding for the timing face.
    var source := BoxMesh.new()
    source.size = size
    var arrays := source.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var axis := Basis(Vector3.BACK,angle)
    for index in indices:
        surface.set_color(tint)
        surface.set_normal(axis*normals[index])
        surface.add_vertex(at+axis*vertices[index])
