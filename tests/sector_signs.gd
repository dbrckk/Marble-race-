extends SceneTree
## Sector boards: the six side labels are fixed plaques on one authored GPU
## batch instead of raw billboard text floating over the scene.
const DRESSING = preload("res://scripts/course_dressing.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var dressing: Node3D = game.board.get_node_or_null("ModularBrassAndSilkDressing")
    assert(dressing != null)
    assert(DRESSING.SIGN_YAW > 0.2 and DRESSING.SIGN_YAW < 0.7)
    var plates := dressing.get_node_or_null("SectorSignPlates") as MultiMeshInstance3D
    assert(plates != null, "Sector boards need their batched plaque layer")
    var mesh := plates.multimesh.mesh as ArrayMesh
    assert(mesh != null and mesh.resource_path == DRESSING.AUTHORED_SIGN,
        "Sector boards must draw the Blender-authored plaque")
    assert(plates.multimesh.instance_count == 6, "One plaque per section marker")
    assert(plates.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
    assert(plates.get_child_count() == 0)
    assert(not (plates as Node) is CollisionObject3D)
    assert(mesh.get_surface_count() == 1)
    var arrays: Array = mesh.surface_get_arrays(0)
    var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    assert(colors.size() == verts.size() and normals.size() == verts.size())
    assert(verts.size() > 500 and verts.size() <= 1200,
        "Sector plaque keeps a tight vertex budget (%d)" % verts.size())
    assert(idx.size() >= 1200 and idx.size() % 3 == 0)
    var max_i := 0
    for i in idx:
        max_i = maxi(max_i,i)
    assert(max_i == verts.size() - 1)
    var pal := {}
    for c in colors:
        pal[c.to_html()] = true
    assert(pal.size() >= 6, "Steel, slate, trim and copper palette needed (%d)" % pal.size())
    var aabb := mesh.get_aabb()
    assert(aabb.size.x > 2.5 and aabb.size.x <= 2.72,
        "Plaque width must frame the section text (%.2f)" % aabb.size.x)
    assert(aabb.size.y > 2.2 and aabb.size.y <= 2.55,
        "Plaque + mounting post must ground the board")
    assert(aabb.position.y <= -1.8 and aabb.end.y > 0.4,
        "Post reaches the ground while the crown clears the board top")
    var mat := plates.material_override as ShaderMaterial
    assert(mat != null and mat.shader.resource_path == "res://shaders/painted_world.gdshader" and
        is_equal_approx(float(mat.get_shader_parameter("base_tint_mode")), 2.0) and
        (mat.get_shader_parameter("base_tint") as Color).is_equal_approx(Color.WHITE),
        "Plaque must display its authored vertex palette through painted_world")
    # Labels are fixed to the board orientation and stay one per marker.
    var markers := 0
    for child in dressing.get_children():
        if child.name.begins_with("SectionMarker"):
            markers += 1
            var label := child as Label3D
            assert(label != null and label.billboard == BaseMaterial3D.BILLBOARD_DISABLED,
                "Section marker must sit fixed on its plaque, not billboard raw")
            assert(is_equal_approx(label.rotation.y,DRESSING.SIGN_YAW))
            assert(label.text.contains("/  18"))
            assert(label.outline_size <= 4)
        assert(not child is CollisionObject3D, "Decor must not add colliders")
    assert(markers == 6, "Six sector boards stay")
    # Fallback contract: a missing authored resource returns the primitive.
    var prim := BoxMesh.new()
    assert(DRESSING._authored_sign(prim) != prim,
        "Authored sign must be available in this build")
    print("SECTOR_SIGNS_PASS: six grounded Blender plaques, fixed labels angled to the lane, steel/slate/copper palette, one GPU batch, fallback hook")
    game.queue_free()
    for i in range(3):
        await process_frame
    quit(0)
