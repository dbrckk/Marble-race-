extends SceneTree
## Bake the Blender-authored hero landmarks (assets/models/hero_*.glb) into
## single-surface ArrayMesh resources the existing MultiMesh pipeline can draw:
## every glTF surface is merged into one vertex-coloured triangle surface
## (material name `hex_RRGGBB` -> sRGB vertex tint + the same facet tone
## modulation the old procedural builder used).  Run:
##   <godot> --headless --path . --script res://tools/bake_authored_heroes.gd
const SOURCES := [
    ["hero_woodworks", "res://assets/models/hero_woodworks.glb"],
    ["hero_glacier", "res://assets/models/hero_glacier.glb"],
    ["hero_forge", "res://assets/models/hero_forge.glb"],
    ["sail_woodworks", "res://assets/models/sail_woodworks.glb"],
    ["detail_ice_branch", "res://assets/models/detail_ice_branch.glb"],
    ["detail_forge_collar", "res://assets/models/detail_forge_collar.glb"],
    ["detail_bumper_band", "res://assets/models/detail_bumper_band.glb"],
    ["detail_bumper_cap", "res://assets/models/detail_bumper_cap.glb"],
    ["detail_block_top", "res://assets/models/detail_block_top.glb"],
    ["detail_block_foot", "res://assets/models/detail_block_foot.glb"],
    ["spire_woodworks", "res://assets/models/spire_woodworks.glb"],
    ["shrub_woodworks", "res://assets/models/shrub_woodworks.glb"],
    ["spire_glacier", "res://assets/models/spire_glacier.glb"],
    ["shrub_glacier", "res://assets/models/shrub_glacier.glb"],
    ["spire_forge", "res://assets/models/spire_forge.glb"],
    ["crown_forge", "res://assets/models/crown_forge.glb"],
    ["bumper_column", "res://assets/models/bumper_column.glb"],
    ["sector_sign", "res://assets/models/sector_sign.glb"],
    ["sector_post", "res://assets/models/sector_post.glb"],
]

func _initialize() -> void:
    call_deferred("_run")

func _find_mesh(node: Node) -> Mesh:
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        return (node as MeshInstance3D).mesh
    for child in node.get_children():
        var found := _find_mesh(child)
        if found != null:
            return found
    return null

func _surface_tint(mesh: Mesh, surface: int) -> Color:
    var mat: Material = mesh.surface_get_material(surface)
    if mat != null:
        var nm: String = mat.resource_name
        if nm.begins_with("hex_") and nm.length() == 10:
            return Color("#" + nm.substr(4))
        if mat is BaseMaterial3D:
            return (mat as BaseMaterial3D).albedo_color
    return Color("#b08858")

func _run() -> void:
    var paint_axis := Vector3(0.48,0.80,0.36).normalized()
    for entry in SOURCES:
        var model_name: String = entry[0]
        var path: String = entry[1]
        var packed: PackedScene = load(path)
        assert(packed != null,"Missing authored model: %s" % path)
        var inst: Node = packed.instantiate()
        var mesh := _find_mesh(inst)
        assert(mesh != null,"No MeshInstance3D mesh inside %s" % path)
        var out_v := PackedVector3Array()
        var out_n := PackedVector3Array()
        var out_c := PackedColorArray()
        var out_i := PackedInt32Array()
        var palette := {}
        for s in range(mesh.get_surface_count()):
            var arrays: Array = mesh.surface_get_arrays(s)
            var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
            assert(norms.size() == verts.size(),"Surface normals missing in %s surface %d" % [path,s])
            var tint := _surface_tint(mesh,s)
            palette[tint.to_html(false)] = true
            var base := out_v.size()
            for i in range(verts.size()):
                var n := norms[i].normalized()
                var tone := clampf(n.dot(paint_axis),-1.0,1.0)
                var col := tint.lightened(tone*0.07) if tone >= 0.0 else tint.darkened(-tone*0.10)
                out_v.append(verts[i])
                out_n.append(n)
                out_c.append(col)
            var idx = arrays[Mesh.ARRAY_INDEX]
            if idx != null and (idx as PackedInt32Array).size() > 0:
                for k in (idx as PackedInt32Array):
                    out_i.append(base + k)
            else:
                for k in range(verts.size()):
                    out_i.append(base + k)
        var out := ArrayMesh.new()
        var packed_arrays := []
        packed_arrays.resize(Mesh.ARRAY_MAX)
        packed_arrays[Mesh.ARRAY_VERTEX] = out_v
        packed_arrays[Mesh.ARRAY_NORMAL] = out_n
        packed_arrays[Mesh.ARRAY_COLOR] = out_c
        packed_arrays[Mesh.ARRAY_INDEX] = out_i
        out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packed_arrays)
        out.resource_name = "AuthoredHero_" + model_name
        var out_path := "res://assets/models/%s.res" % model_name
        var err := ResourceSaver.save(out,out_path)
        assert(err == OK,"Failed to save %s (%s)" % [out_path,error_string(err)])
        var aabb := out.get_aabb()
        print("AUTHORED_HERO %s: surfaces=1 verts=%d tris=%d palette=%d aabb=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f)" % [
            model_name,out_v.size(),out_i.size() / 3,palette.size(),aabb.position.x,aabb.position.y,aabb.position.z,
            aabb.size.x,aabb.size.y,aabb.size.z])
        inst.free()
    print("AUTHORED_HEROES_BAKED")
    quit(0)
