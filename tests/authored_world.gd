extends SceneTree
## Blender-authored near-track silhouettes bound to the two existing
## 36-instance world batches in every biome: budgets, envelopes, palettes,
## material flags, quality visibility and fallbacks.
const WORLDS = preload("res://scripts/track_universes.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_authored_world.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    assert(WORLDS.AUTHORED_SPIRES.size() == 3 and WORLDS.AUTHORED_ACCENTS.size() == 3)
    var seen := {}
    for biome in range(3):
        stage.return_to_menu()
        assert(stage.set_track(biome))
        var world_name: String = "World_%s" % WORLDS.THEMES[biome].replace(" ","_")
        var world: Node3D = stage.board.get_node(world_name)
        assert(world.get_child_count() == 8,
            "Blender silhouettes must not add world batches")
        var specs := [
            ["SignatureWorldSpires",WORLDS.AUTHORED_SPIRES[biome],900,0.84,1.93],
            ["WorldAccentForms",WORLDS.AUTHORED_ACCENTS[biome],720,0.48,2.22],
        ]
        for spec in specs:
            var batch := world.get_node_or_null(str(spec[0])) as MultiMeshInstance3D
            assert(batch != null and batch.multimesh.instance_count == 36,
                "Biome %d %s keeps its 36 instances" % [biome,spec[0]])
            var mesh := batch.multimesh.mesh as ArrayMesh
            assert(mesh != null and mesh.resource_path == str(spec[1]),
                "Biome %d %s must draw the Blender-authored mesh (got %s)" % [biome,spec[0],
                    mesh.resource_path if mesh != null else "<null>"])
            assert(mesh.get_surface_count() == 1, "Authored silhouette keeps one surface")
            var arrays: Array = mesh.surface_get_arrays(0)
            var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
            var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
            var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
            assert(colors.size() == verts.size() and normals.size() == verts.size())
            assert(verts.size() <= int(spec[2]),
                "Biome %d %s exceeds its vertex budget (%d)" % [biome,spec[0],verts.size()])
            assert(idx.size() >= 36 and idx.size() % 3 == 0)
            var max_i := 0
            for i in idx:
                max_i = maxi(max_i,i)
            assert(max_i == verts.size() - 1, "Indices must cover every vertex")
            for v in verts:
                assert(v.is_finite())
            for nrm in normals:
                assert(nrm.is_finite() and nrm.length() > 0.9)
            var pal := {}
            for c in colors:
                pal[c.to_html()] = true
            assert(pal.size() >= 6,
                "Biome %d %s keeps a layered authored palette (%d)" % [biome,spec[0],pal.size()])
            var aabb := mesh.get_aabb()
            var half: float = float(spec[3])
            assert(aabb.position.x >= -half - 0.02 and aabb.end.x <= half + 0.02 and
                aabb.position.z >= -half - 0.02 and aabb.end.z <= half + 0.02,
                "Biome %d %s must stay inside the old primitive footprint" % [biome,spec[0]])
            assert(absf(aabb.position.y) <= 1.93 and aabb.end.y <= float(spec[4]) and
                aabb.end.y > 0.6,
                "Biome %d %s must stay inside the old vertical envelope" % [biome,spec[0]])
            assert(absf(aabb.position.y + aabb.size.y * 0.5) < 0.25,
                "Authored silhouette stays centred on its batch transform")
            var key := mesh.resource_path
            assert(not seen.has(key),"Each biome silhouette must be distinct")
            seen[key] = true
            var mat := batch.material_override as ShaderMaterial
            assert(mat != null and mat.shader.resource_path == "res://shaders/painted_world.gdshader",
                "Biome %d %s must use the painted world shader" % [biome,spec[0]])
            assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")),
                (0.22 if biome > 0 else 0.0)),
                "Only glacier/forge silhouettes keep the soft emissive glow")
            if biome > 0:
                assert((mat.get_shader_parameter("emission_color") as Color).get_luminance() > 0.1)
            assert(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            assert(batch.visible)
        for quality in range(3):
            stage.set_graphics_quality(quality)
            assert((world.get_node("SignatureWorldSpires") as Node3D).visible and
                (world.get_node("WorldAccentForms") as Node3D).visible,
                "Authored near-track silhouettes stay visible on every quality tier")
        stage.set_graphics_quality(1)
    assert(WORLDS._authored_silhouette("res://assets/models/__missing__.res") == null,
        "Missing authored silhouettes must fall back to the procedural primitives")
    stage.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_authored_world.cfg"))
    print("AUTHORED_WORLD_PASS: 3 biomes x (pine/crystal/foundry spire + shrub/shard/crown accent), 36 instances each, envelopes, palettes, material flags, quality visibility, fallback")
    quit(0)
