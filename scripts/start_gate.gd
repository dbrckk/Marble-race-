extends Node3D
## Two open-sided starting towers with baked trim and six instanced lamps.
## The signal follows the existing countdown and has no authority over it.
const Visuals = preload("res://scripts/visuals.gd")
const TRACK_Z := 2.25
const TOWER_X := 6.1
const READY := Color("#ffc481")
const GO := Color("#8bf3c5")
const DARK_LAMP := Color("#534550")
const SHELLS := [
    [Color("#925932"),Color("#e0b171"),Color("#493022"),Color("#754427")],
    [Color("#4f8da6"),Color("#c0f1f5"),Color("#213c59"),Color("#76bdd2")],
    [Color("#67525a"),Color("#d78c65"),Color("#30232e"),Color("#9b4b37")]
]
static var _frames: Dictionary = {}
static var _lamp_mesh: Mesh
static var _frame_material: StandardMaterial3D
static var _lamp_material: StandardMaterial3D

var lamps: MultiMesh
var signal_stage := -2

func setup(biome: int) -> void:
    if _frame_material == null:
        _frame_material = _colored_material()
        _frame_material.roughness = 0.46
        _frame_material.metallic = 0.22
        _lamp_material = _colored_material()
        _lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        var lens := CylinderMesh.new()
        lens.radial_segments = 8
        lens.rings = 0
        lens.height = 0.045
        lens.bottom_radius = 0.138
        lens.top_radius = 0.115
        _lamp_mesh = lens
    var towers := MeshInstance3D.new()
    towers.name = "StartTowers"
    towers.mesh = _frame(biome)
    towers.material_override = _frame_material
    towers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(towers)

    lamps = MultiMesh.new()
    lamps.transform_format = MultiMesh.TRANSFORM_3D
    lamps.use_colors = true
    lamps.mesh = _lamp_mesh
    lamps.instance_count = 6
    for i in range(lamps.instance_count):
        var side := -1.0 if i < 3 else 1.0
        var pose := Transform3D(Basis(Vector3.RIGHT,PI*0.5),
            Vector3(side*TOWER_X,3.17-float(i%3)*0.34,0.38))
        lamps.set_instance_transform(i,pose)
    var signals := MultiMeshInstance3D.new()
    signals.name = "SignalLamps"
    signals.multimesh = lamps
    signals.material_override = _lamp_material
    signals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(signals)
    set_signal(-1)

func set_signal(stage: int) -> void:
    if signal_stage == stage:
        return
    signal_stage = stage
    for i in range(lamps.instance_count):
        var color := DARK_LAMP
        if stage == 0:
            color = GO
        elif i%3 < stage:
            color = READY
        lamps.set_instance_color(i,color)

static func _colored_material() -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.vertex_color_is_srgb = true
    return material

static func _frame(biome: int) -> ArrayMesh:
    if _frames.has(biome):
        return _frames[biome]
    var palette: Array = SHELLS[biome]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.0,1.0]:
        # All parts remain outside |x|=5.60, including the frame, cap
        # and base. No crossover member to hide the first racing gap.
        _extrude(surface,[-0.40,0.02, 1.37,0.02, 1.24,0.23, -0.34,0.23],
            side,0.0,0.80,palette[2])
        _extrude(surface,[-0.30,0.23, 1.20,0.23, 1.04,0.37, -0.25,0.37],
            side,0.025,0.71,palette[1].darkened(0.20))
        match biome:
            0:
                _clockwork_tower(surface,side,palette)
            1:
                _glacier_tower(surface,side,palette)
            2:
                _forge_tower(surface,side,palette)
        _signal_socket(surface,side,palette)
    surface.index()
    _frames[biome] = surface.commit()
    return _frames[biome]

static func _clockwork_tower(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Shaped timber yoke and narrow brass elbow hold a large timing wheel.
    _extrude(surface,[-0.23,0.34, 0.47,0.34, 0.40,2.50, 0.18,3.55,
            0.30,4.35, 0.08,4.46, -0.20,4.02, -0.35,3.24, -0.14,2.45],
        side,0.0,0.56,ink[0])
    _extrude(surface,[0.37,0.36, 0.91,0.36, 0.94,1.14, 0.77,2.04,
            1.04,3.57, 0.83,4.18, 0.64,4.18, 0.74,3.47, 0.50,1.92],
        side,-0.072,0.49,ink[3])
    _extrude(surface,[0.53,0.78, 0.66,1.01, 0.53,2.13, 0.42,2.40],
        side,0.243,0.075,ink[1])
    _extrude(surface,[-0.24,1.02, 0.65,1.02, 0.64,1.18, -0.22,1.18],
        side,0.09,0.52,ink[1])
    _extrude(surface,[-0.31,3.46, 1.19,3.46, 1.09,3.63, -0.27,3.63],
        side,0.064,0.58,ink[3])
    var center := Vector2(0.64,4.15)
    var gear: Array = []
    for tooth in range(12):
        for step in range(4):
            var angle := TAU*(float(tooth)+float(step)*0.25)/12.0
            var radius := 0.68 if step == 1 or step == 2 else 0.56
            var pt := center+Vector2.from_angle(angle)*radius
            gear.append_array([pt.x,pt.y])
    _extrude(surface,gear,side,0.04,0.45,ink[1])
    _disk(surface,side,center,0.46,0.278,0.060,ink[2],16)
    _annulus(surface,side,center,0.410,0.387,0.313,ink[1],16)
    for tick in range(8):
        var angle := TAU*float(tick)/8.0
        var mid := center+Vector2.from_angle(angle)*0.319
        _inlay(surface,side,mid,Vector2(0.052,0.024),angle,0.315,ink[1])
    _inlay(surface,side,center+Vector2(0.08,0.09),Vector2(0.26,0.034),
        0.83,0.316,ink[1])
    _inlay(surface,side,center+Vector2(-0.02,0.055),Vector2(0.14,0.040),
        1.92,0.320,ink[1])
    _disk(surface,side,center,0.050,0.316,0.038,ink[3],8)

static func _glacier_tower(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Asymmetric ice blade with physically separate ribs. The lapped
    # polygons use distinct depths for the broad, light-catching facets.
    _extrude(surface,[-0.27,0.35, 0.58,0.35, 0.62,1.80, 0.52,3.10,
            0.12,4.87, -0.27,4.33, -0.43,3.48, -0.22,2.24],
        side,0.0,0.66,ink[0])
    _extrude(surface,[0.48,0.36, 1.12,0.39, 1.39,1.22, 1.54,2.77,
            1.19,3.49, 0.98,2.88, 0.71,1.90],
        side,-0.04,0.59,ink[2])
    _extrude(surface,[0.95,0.53, 1.34,1.25, 1.48,2.70, 1.19,3.49,
            1.15,2.57],side,0.234,0.11,ink[3])
    _extrude(surface,[-0.43,3.48, -0.27,4.33, 0.12,4.87, 0.19,3.90,
            -0.02,3.64],side,0.114,0.52,ink[1])
    _extrude(surface,[0.14,1.32, 0.43,1.05, 0.48,2.05, 0.39,3.23,
            0.19,3.90, 0.23,2.59],side,0.307,0.070,ink[3])
    _extrude(surface,[-0.16,0.57, -0.09,0.54, 0.04,1.05, 0.01,1.82,
            -0.08,1.70],side,0.332,0.060,ink[1])
    for step in range(3):
        var y := 0.51+float(step)*0.19
        _extrude(surface,[0.36,y, 0.67,y+0.07, 0.58,y+0.13, 0.29,y+0.065],
            side,0.348,0.058,ink[1])

static func _forge_tower(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Twinned angular exhausts behind a set of raised copper cooling bars.
    _extrude(surface,[-0.30,0.37, 0.59,0.37, 0.61,2.60, 0.46,2.86,
            0.41,4.24, -0.20,4.24, -0.34,3.84, -0.28,2.57],
        side,0.0,0.60,ink[0])
    _extrude(surface,[0.56,0.35, 1.18,0.35, 1.26,1.91, 1.12,3.09,
            1.13,4.53, 0.75,4.53, 0.63,3.17],
        side,-0.098,0.55,ink[2])
    _extrude(surface,[0.63,4.39, 1.24,4.39, 1.20,4.67, 0.70,4.67],
        side,-0.066,0.63,ink[1])
    _extrude(surface,[-0.31,4.09, 0.52,4.09, 0.47,4.40, -0.26,4.40],
        side,-0.024,0.69,ink[1])
    _extrude(surface,[-0.21,4.40, 0.42,4.40, 0.39,4.52, -0.18,4.52],
        side,-0.027,0.57,ink[2])
    _extrude(surface,[0.55,0.52, 1.09,0.52, 1.15,1.96, 0.85,2.17, 0.57,1.79],
        side,0.239,0.16,ink[2])
    for row in range(5):
        var y := 0.73+float(row)*0.22
        _extrude(surface,[0.57,y, 1.08,y+0.04, 1.06,y+0.125, 0.54,y+0.09],
            side,0.326,0.097,ink[1] if row%2 == 0 else ink[3])
    _extrude(surface,[-0.27,3.56, 0.47,3.56, 0.43,3.71, -0.21,3.71],
        side,0.11,0.51,ink[1])
    _extrude(surface,[-0.23,3.79, 0.40,3.79, 0.35,3.92, -0.16,3.92],
        side,0.108,0.50,ink[3])

static func _signal_socket(surface: SurfaceTool, side: float, ink: Array) -> void:
    _extrude(surface,[-0.24,2.25, 0.24,2.25, 0.29,2.42, 0.29,3.27,
            0.19,3.43, -0.19,3.43, -0.29,3.27, -0.29,2.42],
        side,0.317,0.079,ink[2])
    # Rings surround the existing lens volumes; no bezel crosses a lens.
    for index in range(3):
        var center := Vector2(0,3.17-float(index)*0.34)
        _annulus(surface,side,center,0.167,0.144,0.379,ink[1],8)

static func _disk(surface: SurfaceTool, side: float, center: Vector2,
        radius: float, z: float, thickness: float, paint: Color, sides: int) -> void:
    var points: Array = []
    for part in range(sides):
        var pt := center+Vector2.from_angle(TAU*float(part)/float(sides))*radius
        points.append_array([pt.x,pt.y])
    _extrude(surface,points,side,z,thickness,paint)

static func _inlay(surface: SurfaceTool, side: float, center: Vector2, size: Vector2,
        angle: float, z: float, paint: Color) -> void:
    var axis := Vector2.from_angle(angle)*size.x*0.5
    var cross := axis.normalized().orthogonal()*size.y*0.5
    _face(surface,side,center-axis-cross,center-axis+cross,
        center+axis+cross,center+axis-cross,z,paint)

static func _annulus(surface: SurfaceTool, side: float, center: Vector2,
        outer: float, inner: float, z: float, paint: Color, sides: int) -> void:
    for part in range(sides):
        var a := Vector2.from_angle(TAU*float(part)/float(sides))
        var b := Vector2.from_angle(TAU*float(part+1)/float(sides))
        _face(surface,side,center+a*inner,center+a*outer,
            center+b*outer,center+b*inner,z,paint)

static func _face(surface: SurfaceTool, side: float, a: Vector2, b: Vector2,
        c: Vector2, d: Vector2, z: float, paint: Color) -> void:
    var order: Array[Vector2] = [a,b,c,a,c,d]
    if (b-a).cross(c-a)*side > 0.0:
        order = [a,c,b,a,d,c]
    for point in order:
        surface.set_color(paint)
        surface.set_normal(Vector3.BACK)
        surface.add_vertex(Vector3(side*(TOWER_X+point.x),point.y,z))

static func _extrude(surface: SurfaceTool, points: Array, side: float,
        z: float, thickness: float, paint: Color) -> void:
    var outline := PackedVector2Array()
    for i in range(0,points.size(),2):
        outline.append(Vector2(side*(TOWER_X+float(points[i])),float(points[i+1])))
    Visuals.append_extruded_profile(surface,outline,z,thickness,paint)
