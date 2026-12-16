extends RefCounted
## Purely visual assets for the existing local TurboHalo. No body/shape.
const PAINT = preload("res://shaders/boost_halo.gdshader")
const MODELS := [
    "res://assets/models/boost_halo_woodworks.glb",
    "res://assets/models/boost_halo_glacier.glb",
    "res://assets/models/boost_halo_forge.glb"
]
static var _sculpts: Dictionary = {}

static func sculpt(track: int) -> ArrayMesh:
    if _sculpts.has(track):
        return _sculpts[track]
    var scene := load(MODELS[track]) as PackedScene
    if scene == null:
        return null
    var asset := scene.instantiate()
    var instance := asset as MeshInstance3D
    if instance == null:
        instance = asset.find_child("BoostHalo",true,false) as MeshInstance3D
    var mesh: ArrayMesh = instance.mesh as ArrayMesh if instance != null else null
    asset.free()
    _sculpts[track] = mesh
    return mesh
