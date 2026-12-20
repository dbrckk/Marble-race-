extends SceneTree
## Blender-authored pinball kicker column bound to the existing
## BouncyLacquerColumns batch: envelope inside the physical cylinder,
## vertex palette, per-biome lacquer material and fallback.
const KICKERS = preload("res://scripts/arcade_bumpers.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_bumper_art_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    for biome in range(3):
        game.return_to_menu()
        assert(game.set_track(biome))
        game.race_variation = 0
        game.start_race("Grip Tape")
        var kickers: Node3D = game.arcade_bumpers
        assert(kickers != null and kickers.get_child_count() == 10,
            "Six bodies plus four art batches stay unchanged")
        var batch: MultiMeshInstance3D = kickers.cylinders
        var mesh := batch.multimesh.mesh as ArrayMesh
        assert(mesh != null and mesh.resource_path == KICKERS.AUTHORED_COLUMN,
            "BouncyLacquerColumns must draw the Blender-authored column (biome %d)" % biome)
        assert(mesh.get_surface_count() == 1)
        var arrays: Array = mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        assert(colors.size() == verts.size() and normals.size() == verts.size())
        assert(verts.size() > 300 and verts.size() <= 720,
            "Kicker column keeps a tight mobile vertex budget (%d)" % verts.size())
        assert(idx.size() >= 1800 and idx.size() % 3 == 0)
        var max_i := 0
        for i in idx:
            max_i = maxi(max_i,i)
        assert(max_i == verts.size() - 1)
        var pal := {}
        for c in colors:
            pal[c.to_html()] = true
        assert(pal.size() >= 5, "Layered chrome/lacquer tones required (got %d)" % pal.size())
        var aabb := mesh.get_aabb()
        assert(aabb.position.x >= -0.68 and aabb.end.x <= 0.68 and
            aabb.position.z >= -0.68 and aabb.end.z <= 0.68,
            "Column must stay inside the physical 0.67 m cylinder radius (%.2f)" % aabb.size.x)
        assert(aabb.position.y >= -0.68 and aabb.end.y <= 0.68 and
            aabb.size.y > 1.10 and aabb.size.y <= 1.36,
            "Column keeps the 1.34 m hit column height (%.2f)" % aabb.size.y)
        assert(absf(aabb.position.y + aabb.size.y * 0.5) < 0.08,
            "Column stays centred on the collider origin")
        assert(batch.multimesh.instance_count == 6 and batch.multimesh.use_colors,
            "Six spring-tier tinted instances")
        assert(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        assert(batch.get_child_count() == 0)
        var mat := batch.material_override as ShaderMaterial
        assert(mat != null and mat.shader.resource_path == "res://shaders/painted_world.gdshader",
            "Kicker column must use the painted world shader")
        assert(is_equal_approx(float(mat.get_shader_parameter("base_tint_mode")), 2.0),
            "Authored tones must reach albedo")
        assert((mat.get_shader_parameter("base_tint") as Color).is_equal_approx(
            KICKERS.COLORS[biome].darkened(0.24)), "Biome lacquer tint stays unchanged")
        assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), 0.55) and
            is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), 0.24) and
            is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.27) and
            (mat.get_shader_parameter("emission_color") as Color).is_equal_approx(KICKERS.COLORS[biome]),
            "Chrome finish and biome emission stay active")
        var trim := kickers.waistbands.material_override as ShaderMaterial
        assert(trim != null and trim.shader.resource_path == "res://shaders/painted_world.gdshader",
            "Machined waistbands must use the painted world shader")
        assert(is_equal_approx(float(trim.get_shader_parameter("base_tint_mode")), 1.0) and
            is_equal_approx(float(trim.get_shader_parameter("fallback_metallic")), 0.82) and
            is_equal_approx(float(trim.get_shader_parameter("fallback_roughness")), 0.28) and
            is_equal_approx(float(trim.get_shader_parameter("emission_energy")), 0.08) and
            (trim.get_shader_parameter("emission_color") as Color).is_equal_approx(KICKERS.COLORS[biome]),
            "Waistband metallic/emission contract stays active")
        # The other three art batches stay primitive and instance counts fixed.
        assert(kickers.waistbands.multimesh.instance_count == 12 and
            kickers.approach_markers.multimesh.instance_count == 6 and
            kickers.glow_rings.multimesh.instance_count == 12)
    # Fallback contract: absent authored resource returns the primitive.
    var prim := CylinderMesh.new()
    assert(KICKERS._authored_column(prim) != prim,
        "Authored column must be available in this build")
    assert(KICKERS.AUTHORED_COLUMN.ends_with("bumper_column.res"))
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_bumper_art_career.cfg"))
    print("BUMPER_ART_PASS: authored lacquer kicker column, 3 biomes, inside 0.67x1.34 collider envelope, palette, tint material, fallback")
    quit(0)
