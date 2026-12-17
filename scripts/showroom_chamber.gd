extends MeshInstance3D
## A non-colliding, shadowless architectural silhouette for the middle sector.
## The original enclosure stays physically and visually intact in Economy.

const ANCHOR_Z := -71.0
const SPAN := Vector2(-91.0,-51.0)
const PAINT := preload("res://shaders/sector_paint.gdshader")
const TIMBER_PAINT := preload("res://shaders/woodworks_chamber.gdshader")
const MODELS := [
    "res://assets/models/chambers/chamber_woodworks.glb",
    "res://assets/models/chambers/chamber_glacier.glb",
    "res://assets/models/chambers/chamber_forge.glb",
]
static var _sculpts: Dictionary = {}
var quality := 0
var below := true

static func _model(theme: int) -> ArrayMesh:
    if _sculpts.has(theme):
        return _sculpts[theme] as ArrayMesh
    if not ResourceLoader.exists(MODELS[theme],"PackedScene"):
        return null
    var kit := load(MODELS[theme]) as PackedScene
    if kit == null:
        return null
    var root := kit.instantiate()
    var art := root as MeshInstance3D
    if art == null:
        var children := root.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            art = children[0] as MeshInstance3D
    var sculpt: ArrayMesh
    if art != null and art.transform == Transform3D.IDENTITY and art.mesh is ArrayMesh:
        var candidate := art.mesh as ArrayMesh
        if candidate.get_surface_count() == 1:
            sculpt = candidate
    root.free()
    _sculpts[theme] = sculpt
    return sculpt

func install(theme: int, road_y: float) -> bool:
    mesh = _model(theme)
    if mesh == null:
        return false
    name = "MidcourseChamber"
    position = Vector3(0,road_y,ANCHOR_Z)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var paint := ShaderMaterial.new()
    paint.shader = TIMBER_PAINT if theme == 0 else PAINT
    paint.set_shader_parameter("baked_roughness",[0.57,0.38,0.51][theme])
    paint.set_shader_parameter("baked_metallic",[0.11,0.04,0.38][theme])
    material_override = paint
    visible = false
    return true

static func owns_relief_at(z: float) -> bool:
    return z >= SPAN.x+4.0 and z <= SPAN.y-4.0

func set_quality(next: int) -> void:
    quality = next
    visible = quality > 0 and below

func update_cutaway(altitude: float) -> void:
    # Small hysteresis: an ordinary bump on the bridge cannot make the room
    # flicker while elevated modes still get a clean, continuous cutaway.
    var next := altitude < (10.05 if below else 9.45)
    if below == next:
        return
    below = next
    visible = quality > 0 and below
