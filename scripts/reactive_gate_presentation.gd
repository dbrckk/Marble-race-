extends RefCounted
## Purely visual upgrade of the existing two render slots. Authentication
## of hazards, motion and near-miss rewards stays in the race director.

const PAINT := preload("res://shaders/sector_paint.gdshader")
const LENS := preload("res://shaders/reactive_gate_lens.gdshader")
const TREAD := preload("res://shaders/reactive_gate_footprint.gdshader")
const MODELS := [
    "res://assets/models/reactive_gates/reactive_gate_woodworks.glb",
    "res://assets/models/reactive_gates/reactive_gate_glacier.glb",
    "res://assets/models/reactive_gates/reactive_gate_forge.glb",
]
const FINISHES := [Color("#27312f"),Color("#263d51"),Color("#2b2528")]
const REACH := 27.0
const TAIL := 3.2
static var cached_meshes: Dictionary = {}
var theme := 0
var original: Array[ArrayMesh] = []
var shell_nodes: Array[MeshInstance3D] = []
var signal_nodes: Array[MeshInstance3D] = []
var original_paint: Material
var shell_paint: ShaderMaterial
var lamp_paints: Array[ShaderMaterial] = []
var stamp: MeshInstance3D
var stamp_paint: ShaderMaterial
var enabled := false
var focus := -1

func setup(parent: Node3D, biome: int, spare: Array[ArrayMesh], original_material: Material) -> void:
    theme = biome
    original = spare
    original_paint = original_material
    stamp = MeshInstance3D.new()
    stamp.name = "FocusedHazardFootprint"
    var plane := PlaneMesh.new()
    plane.size = Vector2(2.42,1.48)
    stamp.mesh = plane
    stamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    stamp_paint = ShaderMaterial.new()
    stamp_paint.shader = TREAD
    stamp_paint.set_shader_parameter("tread",FINISHES[theme])
    stamp.material_override = stamp_paint
    stamp.visible = false
    parent.add_child(stamp)

func register(shell: MeshInstance3D, detail: MeshInstance3D) -> void:
    shell_nodes.append(shell)
    signal_nodes.append(detail)

static func mesh_kit(theme_index: int) -> Array[ArrayMesh]:
    if cached_meshes.has(theme_index):
        return cached_meshes[theme_index]
    var kit: Array[ArrayMesh] = []
    if not ResourceLoader.exists(MODELS[theme_index],"PackedScene"):
        return kit
    var packed := load(MODELS[theme_index]) as PackedScene
    if packed == null:
        return kit
    var root := packed.instantiate()
    for part in ["ReactiveShell","ReactiveSignal"]:
        var node := root.find_child(part,true,false) as MeshInstance3D
        if node == null or node.transform != Transform3D.IDENTITY or not node.mesh is ArrayMesh:
            break
        var sculpt := node.mesh as ArrayMesh
        if sculpt.get_surface_count() != 1:
            break
        kit.append(sculpt)
    root.free()
    if kit.size() != 2:
        kit.clear()
    cached_meshes[theme_index] = kit
    return kit

func set_quality(quality: int) -> void:
    var wants := quality > 0
    if wants == enabled:
        return
    var kit: Array[ArrayMesh] = mesh_kit(theme) if wants else original
    if kit.size() != 2:
        return
    if wants and shell_paint == null:
        shell_paint = ShaderMaterial.new()
        shell_paint.shader = PAINT
        shell_paint.set_shader_parameter("baked_roughness",[0.47,0.34,0.43][theme])
        shell_paint.set_shader_parameter("baked_metallic",[0.18,0.21,0.41][theme])
        for node in signal_nodes:
            var lens := ShaderMaterial.new()
            lens.shader = LENS
            lamp_paints.append(lens)
    for i in shell_nodes.size():
        if not is_instance_valid(shell_nodes[i]) or not is_instance_valid(signal_nodes[i]):
            continue
        shell_nodes[i].mesh = kit[0]
        signal_nodes[i].mesh = kit[1]
        shell_nodes[i].material_override = shell_paint if wants else original_paint
        signal_nodes[i].material_override = lamp_paints[i] if wants else original_paint
    enabled = wants
    if not enabled:
        hide_stamp()

func hide_stamp() -> void:
    focus = -1
    if is_instance_valid(stamp) and stamp.visible:
        stamp.visible = false

func apply_signal(index: int, color: Color, strength: float) -> void:
    if not enabled or index >= lamp_paints.size():
        return
    var lens := lamp_paints[index]
    lens.set_shader_parameter("live_tint",color)
    lens.set_shader_parameter("signal_strength",strength)

func set_stamp(index: int, pose: Transform3D, color: Color, strength: float, travel: float) -> void:
    if not enabled or not is_instance_valid(stamp):
        return
    focus = index
    stamp.transform = pose
    stamp_paint.set_shader_parameter("signal_tint",color)
    stamp_paint.set_shader_parameter("engaging",strength)
    stamp_paint.set_shader_parameter("drift",travel)
    stamp.visible = true
