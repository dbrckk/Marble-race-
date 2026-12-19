extends SceneTree
## Blender-authored peg bands/caps and obstacle top plates/footings bound
## into the four existing PremiumObstacleFinishes GPU batches: budgets,
## palettes, silhouette sizes, per-instance tints and fallbacks.
const OBSTACLE_FINISH = preload("res://scripts/obstacle_finish.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var race = load("res://scenes/main.tscn").instantiate()
    root.add_child(race)
    await process_frame
    var finish: Node3D = race.board.get_node_or_null("PremiumObstacleFinishes")
    assert(finish != null, "Missing batched obstacle finish container")
    assert(finish.get_child_count() == 4, "Exactly four artwork batches expected")
    var post_count: int = finish.post_count
    var block_count: int = finish.block_count
    assert(post_count > 0 and block_count > 0,
        "Menu course must already register pegs (%d) and blocks (%d)" % [post_count, block_count])
    var specs := [
        ["PostChromeBands","res://assets/models/detail_bumper_band.res",640,post_count*2],
        ["PostColorInlays","res://assets/models/detail_bumper_cap.res",640,post_count],
        ["ObstacleInsetPlates","res://assets/models/detail_block_top.res",900,block_count],
        ["ObstacleRubberFootings","res://assets/models/detail_block_foot.res",760,block_count],
    ]
    for spec in specs:
        var node := finish.get_node_or_null(str(spec[0])) as MultiMeshInstance3D
        assert(node != null, "Missing obstacle detail batch: %s" % spec[0])
        var mm: MultiMesh = node.multimesh
        var mesh := mm.mesh as ArrayMesh
        assert(mesh != null and mesh.resource_path == str(spec[1]),
            "%s must draw the Blender-authored mesh (got %s)" % [spec[0],mm.mesh.resource_path if mm.mesh != null else "<null>"])
        assert(mesh.get_surface_count() == 1, "Authored batch keeps one surface")
        var arrays: Array = mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        assert(colors.size() == verts.size() and normals.size() == verts.size())
        assert(verts.size() <= int(spec[2]),
            "%s exceeds the per-instance vertex budget (%d)" % [spec[0],verts.size()])
        assert(idx.size() >= 60 and idx.size() % 3 == 0)
        var max_i := 0
        for i in idx:
            max_i = maxi(max_i,i)
        assert(max_i == verts.size() - 1, "Authored detail indices must cover every vertex")
        for n in normals:
            assert(n.is_finite() and n.length() > 0.9)
        var pal := {}
        for c in colors:
            pal[c.to_html()] = true
        assert(pal.size() >= 3, "%s keeps layered vertex tones (got %d)" % [spec[0],pal.size()])
        assert(mm.use_colors and mm.instance_count == int(spec[3]) and int(spec[3]) > 0,
            "%s keeps per-instance tints and its original instance count" % spec[0])
        assert(mm.transform_format == MultiMesh.TRANSFORM_3D)
        var mat := node.material_override as ShaderMaterial
        assert(mat != null and mat.shader.resource_path == "res://shaders/painted_world.gdshader",
            "%s must use the painted world shader" % spec[0])
        var mode = mat.get_shader_parameter("base_tint_mode")
        assert(mode == null or is_equal_approx(float(mode), 0.0),
            "%s keeps vertex-colour albedo times per-instance tint" % spec[0])
        assert(node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        assert(node.get_child_count() == 0, "Obstacle art adds no colliders or children")
        assert(node.visible, "Obstacle detail batches are visible on standard quality")

    var band_aabb := (finish.get_node("PostChromeBands").multimesh.mesh as ArrayMesh).get_aabb()
    assert(band_aabb.size.x > 2.05 and band_aabb.size.x < 2.3 and
        band_aabb.size.z > 2.05 and band_aabb.size.z < 2.3,
        "Peg band must keep the 1.12 outer-radius silhouette (%.2f)" % band_aabb.size.x)
    assert(band_aabb.size.y > 0.2 and band_aabb.size.y < 0.36)
    var cap_aabb := (finish.get_node("PostColorInlays").multimesh.mesh as ArrayMesh).get_aabb()
    assert(cap_aabb.size.x <= 1.62 and cap_aabb.size.z <= 1.62,
        "Peg cap must stay within the old 0.80 radius (%.2f)" % cap_aabb.size.x)
    assert(cap_aabb.size.y > 0.18 and cap_aabb.size.y <= 0.30)
    var top_aabb := (finish.get_node("ObstacleInsetPlates").multimesh.mesh as ArrayMesh).get_aabb()
    assert(top_aabb.size.x <= 1.01 and top_aabb.size.z <= 1.01 and top_aabb.size.y <= 1.30,
        "Top plate must stay inside the scaled 1x1x1 unit envelope")
    assert(top_aabb.position.y < -0.3 and top_aabb.end.y > 0.62,
        "Top plate relief must rise well above its slab")
    var foot_aabb := (finish.get_node("ObstacleRubberFootings").multimesh.mesh as ArrayMesh).get_aabb()
    assert(foot_aabb.size.x <= 1.01 and foot_aabb.size.z <= 1.01 and foot_aabb.size.y <= 1.01)
    assert(foot_aabb.position.y <= -0.49 and foot_aabb.end.y >= 0.49,
        "Footing keeps the full unit height so it wraps the block underside")
    # Fallback contract: an unknown key returns the primitive unchanged.
    var fallback := TorusMesh.new()
    assert(OBSTACLE_FINISH._authored("__missing__", fallback) == fallback,
        "Missing authored mesh must fall back to the primitive batch")
    assert(OBSTACLE_FINISH.AUTHORED_MESHES.size() == 4)
    print("OBSTACLE_DETAILS_PASS: Blender peg band/cap and block plate/foot batches, %d pegs, %d blocks, vertex budgets, palettes, tints, fallback" % [post_count,block_count])
    quit(0)
