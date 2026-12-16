extends MeshInstance3D
## The timing stripe and two lateral landmarks share one render surface.
const Visuals = preload("res://scripts/visuals.gd")
const SIDE_OFFSET := 6.78
const SIGN_HEIGHT := [3.38,3.54,3.68]
const SIGN_FONT = preload("res://assets/fonts/Rajdhani-Bold.ttf")
const PALETTES := [
    [Color("#815338"),Color("#c28650"),Color("#f2c172")],
    [Color("#2a536d"),Color("#54a2c5"),Color("#a4eff7")],
    [Color("#40323e"),Color("#915141"),Color("#ffae70")]
]
static var _meshes: Dictionary = {}
static var _material: StandardMaterial3D

func setup(biome: int, grade: float) -> void:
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
    for side in [-1.0,1.0]:
        var sign := Label3D.new()
        sign.text = "FINISH"
        sign.font = SIGN_FONT
        sign.font_size = 64
        sign.pixel_size = 0.0116
        sign.outline_size = 7
        sign.position = Vector3(side*SIDE_OFFSET,SIGN_HEIGHT[biome],0.57)
        sign.modulate = [Color("#fff2da"),Color("#eafaff"),Color("#ffead1")][biome]
        add_child(sign)

static func _build(biome: int) -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var palette: Array = PALETTES[biome]
    var tile_depth := 0.52 if biome == 0 else 0.38
    for row in range(2):
        var z := (float(row)-0.5)*tile_depth
        for tile in range(12):
            var x := (float(tile)-5.5)*1.06
            var tint := Color("#f7edd5") if (tile+row)%2 == 0 else Color("#212833")
            _box(surface,Vector3(x,0.043,z),Vector3(1.06,0.036,tile_depth),tint)
    # Give the finish an unmistakable dark plaque and pale race colours.
    # All raised parts remain outside the race corridor; the timing
    # stripe and finish trigger still use their original plane.
    for side in [-1.0,1.0]:
        var x: float = side*SIDE_OFFSET
        var sign_y: float = SIGN_HEIGHT[biome]
        var plaque: Color = [Color("#392c26"),Color("#17354f"),Color("#302730")][biome]
        _box(surface,Vector3(x,0.18,0.0),Vector3(1.09,0.36,0.98),palette[0])
        _box(surface,Vector3(x,sign_y,0.09),Vector3(2.12,0.76,0.77),palette[1])
        _box(surface,Vector3(x,sign_y,0.48),Vector3(1.94,0.57,0.105),plaque)
        _box(surface,Vector3(x,sign_y+0.38,0.22),Vector3(2.23,0.10,0.54),palette[2])
        for tile in range(6):
            var stripe := Color("#ebdec6") if tile%2 == 0 else plaque
            _box(surface,Vector3(x+(float(tile)-2.5)*0.25,sign_y-0.31,0.505),
                Vector3(0.25,0.095,0.056),stripe)
        match biome:
            0:
                # A tapered timber pilaster with brass binding and an
                # exposed blackened brace under the finish sign.
                _profile(surface,x,side,[[-0.42,0.28],[0.46,0.28],[0.28,3.03],
                    [0.19,3.22],[-0.37,3.22],[-0.50,2.62]],0.0,0.62,palette[1])
                _profile(surface,x,side,[[0.25,0.28],[0.86,0.28],[0.63,1.33],
                    [0.29,2.38]],0.06,0.51,palette[0])
                for y in [0.56,1.62,2.64]:
                    _box(surface,Vector3(x,y,0.0),Vector3(0.94,0.093,0.67),palette[2])
                _profile(surface,x,side,[[-0.67,3.83],[0.67,3.83],[0.42,4.24],
                    [0.09,4.55],[-0.18,4.45],[-0.44,4.18]],0.04,0.67,palette[0])
                _box(surface,Vector3(x,3.95,0.34),Vector3(1.14,0.085,0.11),palette[2])
            1:
                # Split crystal pillars and a faceted blue crown. The
                # dark sign stays readable against the light mineral ice.
                _profile(surface,x,side,[[-0.41,0.20],[0.45,0.20],[0.64,1.85],
                    [0.39,3.15],[-0.56,3.18],[-0.32,1.44]],0.0,0.71,palette[1])
                _profile(surface,x,side,[[0.22,0.45],[0.91,0.38],[1.02,1.40],
                    [0.55,2.83],[0.39,1.67]],0.19,0.48,palette[0])
                _profile(surface,x,side,[[-0.68,3.98],[-0.04,4.02],[-0.04,4.45],
                    [-0.56,4.83]],0.07,0.51,palette[2])
                _profile(surface,x,side,[[0.04,4.02],[0.65,4.02],[0.91,4.61],
                    [0.34,4.39]],0.10,0.51,palette[1])
            _:
                # Stacked foundry beams with a prominent copper hood,
                # machined braces, and six raised vents in front.
                _profile(surface,x,side,[[-0.55,0.22],[0.49,0.22],[0.42,1.91],
                    [0.31,3.33],[-0.31,3.33],[-0.37,1.90]],0.0,0.73,palette[0])
                _profile(surface,x,side,[[0.30,0.30],[0.97,0.30],[0.81,1.47],
                    [0.38,2.90]],0.08,0.56,palette[1])
                for row in range(6):
                    var vent_y := 0.83+0.29*float(row)
                    _box(surface,Vector3(x,vent_y,0.38),Vector3(0.57,0.105,0.084),palette[1],0.12*side)
                _profile(surface,x,side,[[-0.79,4.10],[0.79,4.10],[0.52,4.52],
                    [-0.52,4.52]],0.06,0.73,palette[0])
                _box(surface,Vector3(x,4.30,0.44),Vector3(1.18,0.13,0.11),palette[2])
    surface.index()
    return surface.commit()

static func _profile(surface: SurfaceTool, x: float, side: float, points: Array,
        z: float, thickness: float, color: Color) -> void:
    var outline := PackedVector2Array()
    for point in points:
        outline.append(Vector2(x+side*float(point[0]),float(point[1])))
    Visuals.append_extruded_profile(surface,outline,z,thickness,color)

static func _box(surface: SurfaceTool, at: Vector3, size: Vector3, tint: Color,
        angle := 0.0) -> void:
    var source: Mesh
    if size.y < 0.15:
        var box := BoxMesh.new()
        box.size = size
        source = box
    else:
        source = Visuals.rounded_box(size,0.065)
    var arrays := source.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var axis := Basis(Vector3.BACK,angle)
    for index in indices:
        surface.set_color(tint)
        surface.set_normal(axis*normals[index])
        surface.add_vertex(at+axis*vertices[index])
