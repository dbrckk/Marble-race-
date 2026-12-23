extends Node3D
## Two open-sided starting towers with baked trim and six instanced lamps.
## The signal follows the existing countdown and has no authority over it.
signal display_stage_changed(stage: int)

const TowerPaint = preload("res://shaders/sector_paint.gdshader")
const TOWER_ASSETS := [
    "res://assets/models/start_tower_woodworks.glb",
    "res://assets/models/start_tower_glacier.glb",
    "res://assets/models/start_tower_forge.glb"
]
const Visuals = preload("res://scripts/visuals.gd")
const TRACK_Z := 2.25
const TOWER_X := 6.1
const READY := Color("#ffc481")
const GO := Color("#8bf3c5")
const DARK_LAMP := Color("#302b37")
const SHELLS := [
    [Color("#925932"),Color("#e0b171"),Color("#493022"),Color("#754427")],
    [Color("#4f8da6"),Color("#c0f1f5"),Color("#213c59"),Color("#76bdd2")],
    [Color("#67525a"),Color("#d78c65"),Color("#30232e"),Color("#9b4b37")]
]
static var _frames: Dictionary = {}
static var _sculpted: Dictionary = {}
static var _tower_paints: Dictionary = {}
static var _lamp_mesh: Mesh
static var _frame_material: StandardMaterial3D
static var _lamp_material: StandardMaterial3D

var lamps: MultiMesh
var signal_stage := -2
var _biome := 0
var towers: MeshInstance3D

func setup(biome: int) -> void:
    _biome = biome
    if _frame_material == null:
        _frame_material = _colored_material()
        _frame_material.roughness = 0.46
        _frame_material.metallic = 0.22
        _lamp_material = _colored_material()
        _lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        _lamp_mesh = _signal_lens()
    towers = MeshInstance3D.new()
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
        lamps.set_instance_color(i,signal_lens_ink(stage,i%3))
    display_stage_changed.emit(stage)

static func signal_lens_ink(stage: int, lens: int) -> Color:
    if stage == 0:
        # The last countdown lamp lives at the top. GO moves
        # to the brighter centre lens, not just another hue.
        return GO if lens == 1 else DARK_LAMP
    return READY if lens < stage else DARK_LAMP

## A wide instrument lens survives the chase camera's sub-pixel edge loss.
## Local +Y faces forward after the original instance rotation; the dark
## chamfer covers the bright socket sides without adding another draw.
static func _signal_lens() -> ArrayMesh:
    var profile := PackedVector2Array([
        Vector2(1.0,0.55), Vector2(0.69,1.0),
        Vector2(-0.69,1.0), Vector2(-1.0,0.55),
        Vector2(-1.0,-0.55), Vector2(-0.69,-1.0),
        Vector2(0.69,-1.0), Vector2(1.0,-0.55)
    ])
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_normal(Vector3.UP)
    var center := Vector3(0,0.0225,0)
    for i in range(profile.size()):
        var a := profile[i]
        var b := profile[(i+1)%profile.size()]
        var inner_a := Vector3(a.x*0.19,center.y,a.y*0.086)
        var inner_b := Vector3(b.x*0.19,center.y,b.y*0.086)
        var outer_a := Vector3(a.x*0.225,0.008,a.y*0.133)
        var outer_b := Vector3(b.x*0.225,0.008,b.y*0.133)
        surface.set_color(Color("#282329"))
        for vertex in [outer_a,outer_b,inner_b,outer_a,inner_b,inner_a]:
            surface.add_vertex(vertex)
        surface.set_color(Color.WHITE)
        for vertex in [center,inner_a,inner_b]:
            surface.add_vertex(vertex)
    surface.index()
    return surface.commit()

func set_art_quality(quality: int) -> void:
    if quality <= 0:
        towers.mesh = _frame(_biome)
        towers.material_override = _frame_material
        return
    var art := _authored_frame(_biome)
    if art == null:
        return
    towers.mesh = art
    if not _tower_paints.has(_biome):
        var paint := ShaderMaterial.new()
        paint.shader = TowerPaint
        paint.set_shader_parameter("baked_roughness",[0.57,0.44,0.46][_biome])
        paint.set_shader_parameter("baked_metallic",[0.14,0.08,0.24][_biome])
        _tower_paints[_biome] = paint
    towers.material_override = _tower_paints[_biome]

static func _authored_frame(biome: int) -> ArrayMesh:
    if _sculpted.has(biome):
        return _sculpted[biome]
    var scene := load(TOWER_ASSETS[biome]) as PackedScene
    if scene == null:
        return null
    var asset := scene.instantiate()
    var model := asset as MeshInstance3D
    if model == null:
        var candidates := asset.find_children("*","MeshInstance3D",true,false)
        if candidates.size() == 1:
            model = candidates.front() as MeshInstance3D
    var art: ArrayMesh
    if model != null and model.mesh is ArrayMesh and model.mesh.get_surface_count() == 1:
        art = model.mesh
    asset.free()
    _sculpted[biome] = art
    return art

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
        var plinth_end: float = [1.32,1.30,1.34][biome]
        _extrude(surface,[-0.45,0.02, plinth_end,0.02, plinth_end+0.07,0.24,
            -0.37,0.24],side,0.0,0.94,palette[2])
        _extrude(surface,[-0.38,0.24, plinth_end-0.09,0.24, plinth_end-0.32,0.44,
            -0.31,0.44],side,0.08,0.76,palette[0])
        _inlay(surface,side,Vector2(0.38,0.15),Vector2(1.34,0.077),0.0,0.471,palette[1])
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
    # A clockmaker's principal instrument: one silhouette, with a bright
    # chapter ring and hands that read through the grid from the chase view.
    _extrude(surface,[-0.29,0.42, 0.59,0.42, 0.74,2.52, 1.18,3.55,
            1.15,4.52, 0.58,4.95, -0.22,4.71, -0.44,3.92,
            -0.31,3.43, -0.12,2.14],side,0.0,0.67,ink[0])
    _extrude(surface,[0.58,0.43, 1.11,0.43, 1.24,1.36,
            1.03,2.63, 0.85,3.22],side,-0.064,0.56,ink[2])
    _inlay(surface,side,Vector2(0.76,1.28),Vector2(1.22,0.092),1.42,0.343,ink[1])
    _inlay(surface,side,Vector2(0.38,1.17),Vector2(0.74,0.082),1.66,0.344,ink[3])
    _inlay(surface,side,Vector2(0.24,2.07),Vector2(1.06,0.086),0.0,0.346,ink[1])
    var center := Vector2(0.46,4.37)
    var gear: Array = []
    for tooth in range(10):
        for step in range(4):
            var angle := TAU*(float(tooth)+float(step)*0.25)/10.0
            var radius := 0.79 if step == 1 or step == 2 else 0.69
            var pt := center+Vector2.from_angle(angle)*radius
            gear.append_array([pt.x,pt.y])
    _extrude(surface,gear,side,0.21,0.35,ink[1])
    _disk(surface,side,center,0.60,0.398,0.03,ink[2],14)
    _annulus(surface,side,center,0.53,0.486,0.420,ink[1],14)
    for tick in range(8):
        var angle := TAU*float(tick)/8.0
        var mid := center+Vector2.from_angle(angle)*0.411
        _inlay(surface,side,mid,Vector2(0.081,0.042),angle,0.423,ink[1])
    _inlay(surface,side,center+Vector2(0.083,0.090),Vector2(0.30,0.060),
        0.81,0.425,ink[1])
    _inlay(surface,side,center+Vector2(-0.102,0.081),Vector2(0.25,0.050),
        2.48,0.427,ink[1])
    _disk(surface,side,center,0.069,0.429,0.036,ink[1],8)

static func _glacier_tower(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Asymmetric ice prism clasp: large opaque facets and a dark split
    # between the blades, rather than a transparent effect around signals.
    _extrude(surface,[-0.28,0.40, 0.56,0.40, 0.56,1.86, 0.38,2.55,
            0.57,3.73, 0.03,5.17, -0.40,4.21, -0.44,3.55, -0.24,2.45],
        side,0.0,0.61,ink[0])
    _extrude(surface,[0.58,0.43, 1.13,0.50, 1.47,1.68, 1.44,3.63,
            1.14,4.66, 0.74,3.87, 0.91,2.93, 0.68,1.70],
        side,-0.06,0.70,ink[2])
    _face(surface,side,Vector2(-0.40,4.21),Vector2(0.03,5.17),
        Vector2(0.17,4.22),Vector2(-0.11,3.61),0.31,ink[1])
    _face(surface,side,Vector2(0.17,4.22),Vector2(0.03,5.17),
        Vector2(0.57,3.73),Vector2(0.21,3.53),0.312,ink[3])
    _face(surface,side,Vector2(0.74,3.87),Vector2(1.14,4.66),
        Vector2(1.30,3.83),Vector2(1.09,2.77),0.296,ink[3])
    _face(surface,side,Vector2(1.09,2.77),Vector2(1.30,3.83),
        Vector2(1.47,1.68),Vector2(1.12,0.59),0.298,ink[0])
    _face(surface,side,Vector2(-0.20,0.67),Vector2(0.44,1.05),
        Vector2(0.36,2.19),Vector2(-0.13,1.41),0.309,ink[3])
    _inlay(surface,side,Vector2(0.08,1.44),Vector2(0.62,0.086),1.08,0.313,ink[1])

static func _forge_tower(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Broad armored duct and straight vertical bronze fins. Lower casing
    # remains planted, while the chimneys silhouette clear of the track.
    _extrude(surface,[-0.36,0.41, 0.62,0.41, 0.74,1.65, 0.60,2.46,
            0.60,3.56, 0.43,4.50, -0.36,4.50, -0.43,3.73, -0.27,2.10],
        side,0.0,0.72,ink[0])
    _extrude(surface,[0.56,0.46, 1.18,0.49, 1.32,1.82, 1.12,2.91,
            1.34,3.50, 1.35,4.94, 0.78,4.94, 0.76,3.60, 0.66,2.44],
        side,-0.075,0.70,ink[2])
    _extrude(surface,[0.70,4.85, 1.45,4.85, 1.45,5.11, 0.70,5.11],
        side,-0.055,0.78,ink[1])
    _extrude(surface,[-0.42,4.38, 0.51,4.38, 0.47,4.62, -0.39,4.62],
        side,0.08,0.74,ink[1])
    _extrude(surface,[-0.26,3.75, 0.43,3.75, 0.43,4.35, -0.26,4.35],
        side,0.33,0.16,ink[2])
    for fin in range(5):
        var x := -0.19+float(fin)*0.135
        _face(surface,side,Vector2(x,3.81),Vector2(x+0.053,3.87),
            Vector2(x+0.053,4.30),Vector2(x,4.27),0.416,
            ink[1] if fin%2 == 0 else ink[3])
    _inlay(surface,side,Vector2(1.04,3.87),Vector2(1.24,0.105),PI*0.5,0.285,ink[1])
    _inlay(surface,side,Vector2(0.37,1.51),Vector2(1.05,0.131),1.35,0.365,ink[3])
    for row in range(3):
        var y := 0.72+float(row)*0.28
        _face(surface,side,Vector2(-0.18,y),Vector2(0.28,y+0.036),
            Vector2(0.32,y+0.12),Vector2(-0.15,y+0.08),0.363,ink[1])

static func _signal_socket(surface: SurfaceTool, side: float, ink: Array) -> void:
    # Recessed timing pod frames the six unchanged lenses. Light-colored
    # perimeter and dark face remain legible on every quality setting.
    _extrude(surface,[-0.28,2.18, 0.28,2.18, 0.39,2.33, 0.39,3.31,
            0.28,3.48, -0.29,3.48, -0.39,3.33, -0.39,2.33],
        side,0.25,0.25,ink[1].darkened(0.12))
    _extrude(surface,[-0.24,2.23, 0.24,2.23, 0.34,2.38, 0.34,3.28,
            0.24,3.43, -0.24,3.43, -0.34,3.28, -0.34,2.38],
        side,0.327,0.104,Color("#211c24"))
    for index in range(3):
        var center := Vector2(0.0,3.17-float(index)*0.34)
        _annulus(surface,side,center,0.173,0.142,0.380,ink[1],8)
    for x in [-0.275,0.275]:
        _inlay(surface,side,Vector2(x,2.82),Vector2(0.74,0.041),PI*0.5,0.381,ink[3])
    _inlay(surface,side,Vector2(0.0,3.39),Vector2(0.29,0.029),0.0,0.381,ink[1])
    _inlay(surface,side,Vector2(0.0,2.27),Vector2(0.29,0.029),0.0,0.381,ink[1])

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
