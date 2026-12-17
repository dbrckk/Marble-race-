extends RefCounted
## Original Blender templates, normalized to the unchanged CylinderShape3D.
const MODELS := [
    "res://assets/models/board_peg_woodworks.glb",
    "res://assets/models/board_peg_glacier.glb",
    "res://assets/models/board_peg_forge.glb"
]
static var _sets: Dictionary = {}

static func piece(theme: int, index: int) -> ArrayMesh:
    if not _sets.has(theme):
        var scene := load(MODELS[theme]) as PackedScene
        if scene == null:
            return null
        var root := scene.instantiate()
        var meshes: Array[ArrayMesh] = []
        for label in ["PegBody","PegCrown"]:
            var node := root.find_child(label,true,false) as MeshInstance3D
            if node == null or node.mesh == null or node.mesh.get_surface_count() != 1:
                root.free()
                return null
            var data: Array = node.mesh.surface_get_arrays(0)
            var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
            for i in colors.size():
                colors[i] = colors[i].linear_to_srgb()
            data[Mesh.ARRAY_COLOR] = colors
            var part := ArrayMesh.new()
            part.resource_name = "%s_Blender_%d" % [label,theme]
            part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
            meshes.append(part)
        root.free()
        _sets[theme] = meshes
    return _sets[theme][index]

static func stamp(target: SurfaceTool, source: ArrayMesh, pose: Transform3D) -> void:
    var data: Array = source.surface_get_arrays(0)
    var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
    var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
    var normal_transform := pose.basis.inverse().transposed()
    # Expand this indexed asset into the parent module's mixed unindexed
    # stream; SurfaceTool indexes everything together after all the paint.
    for index in indices:
        target.set_normal((normal_transform*normals[index]).normalized())
        target.set_color(colors[index])
        target.add_vertex(pose*positions[index])
