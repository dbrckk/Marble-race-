extends MeshInstance3D
## A nonphysical theatre relief mounted behind, never on, the timing plane.
const RELIEF_SHADER := preload("res://shaders/finish_relief.gdshader")
const MODELS := [
    "res://assets/models/finish_relief/finish_relief_woodworks.glb",
    "res://assets/models/finish_relief/finish_relief_glacier.glb",
    "res://assets/models/finish_relief/finish_relief_forge.glb",
]
static var _sculpts: Dictionary = {}
var finish_paint: ShaderMaterial

func install(biome: int) -> bool:
    mesh = _load_relief(biome)
    if mesh == null:
        return false
    name = "FinishTrophyRelief"
    finish_paint = ShaderMaterial.new()
    finish_paint.shader = RELIEF_SHADER
    material_override = finish_paint
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return true

static func _load_relief(biome: int) -> ArrayMesh:
    if _sculpts.has(biome):
        return _sculpts[biome] as ArrayMesh
    if not ResourceLoader.exists(MODELS[biome],"PackedScene"):
        return null
    var packed := load(MODELS[biome]) as PackedScene
    if packed == null:
        return null
    var source := packed.instantiate()
    var model := source as MeshInstance3D
    if model == null:
        var children := source.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            model = children[0] as MeshInstance3D
    var sculpt: ArrayMesh
    if model != null and model.transform == Transform3D.IDENTITY and model.mesh is ArrayMesh:
        var candidate := model.mesh as ArrayMesh
        if candidate.get_surface_count() == 1:
            sculpt = candidate
    source.free()
    _sculpts[biome] = sculpt
    return sculpt

func clear() -> void:
    set_ceremony(0.0,0.0)

func set_ceremony_tint(tint: Color) -> void:
    finish_paint.set_shader_parameter("ceremony_tint",tint)

func set_ceremony(amount: float, reveal: float) -> void:
    finish_paint.set_shader_parameter("arrival",amount)
    finish_paint.set_shader_parameter("reveal",reveal)
