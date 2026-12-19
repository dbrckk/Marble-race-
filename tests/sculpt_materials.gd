extends SceneTree
## Sculpted passage surfaces: banked apexes, gateway ridges, canopy bays and
## their glow trims use painted_world via tinted shader materials, keeping the
## old roughness/metallic/emission/Economy clearcoat with tiered detail/env.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(PROP_SHADER) as Shader
    assert(sh != null and sh.code.find("base_tint_mode") != -1,
        "Painted world shader must support tinted sculpted surfaces")
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_sculpt_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()

        var bank := stage.course_sculptures.bank_surfaces.material_override as ShaderMaterial
        var apex := stage.course_sculptures.apex_inlays.material_override as ShaderMaterial
        var ridges := stage.course_sculptures.vault_roofs.material_override as ShaderMaterial
        var canopy := stage.course_sculptures.canopy_panels.material_override as ShaderMaterial
        var lights := stage.course_sculptures.vault_highlights.material_override as ShaderMaterial
        var trims := stage.course_sculptures.canopy_trims.material_override as ShaderMaterial
        var posts := stage.course_sculptures.vault_posts.material_override as ShaderMaterial
        for mat in [bank, apex, ridges, canopy, lights, trims]:
            assert(mat != null and mat.shader.resource_path == PROP_SHADER,
                "Sculpted surfaces must use painted_world")
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), [0.68,0.22,0.39][biome]))
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), [0.05,0.12,0.68][biome]))
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_clearcoat")),
                (0.42 if biome == 1 else 0.0)))
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))

        assert(is_equal_approx(float(bank.get_shader_parameter("base_tint_mode")), 1.0))
        assert(is_equal_approx(float(apex.get_shader_parameter("base_tint_mode")), 1.0))
        assert(is_equal_approx(float(lights.get_shader_parameter("base_tint_mode")), 1.0))
        assert(is_equal_approx(float(trims.get_shader_parameter("base_tint_mode")), 1.0))
        assert(is_equal_approx(float(ridges.get_shader_parameter("base_tint_mode")), 2.0))
        assert(is_equal_approx(float(canopy.get_shader_parameter("base_tint_mode")), 2.0))
        assert(is_equal_approx(float(bank.get_shader_parameter("emission_energy")), 0.0))
        assert(is_equal_approx(float(apex.get_shader_parameter("emission_energy")),
            0.54 * [1.0,0.72,1.0][biome]))
        assert(is_equal_approx(float(lights.get_shader_parameter("emission_energy")),
            1.15 * [1.0,0.72,1.0][biome]))
        assert(is_equal_approx(float(trims.get_shader_parameter("emission_energy")),
            0.42 * [1.0,0.72,1.0][biome]))
        assert(posts != null and posts.shader.resource_path == PROP_SHADER,
            "Passage piers must remain on painted_world")

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for mat in [bank, ridges, apex]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        for mat in [bank, ridges, apex, canopy, lights, trims]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))
        assert(is_equal_approx(float(ridges.get_shader_parameter("base_tint_mode")), 2.0))

    print("SCULPT_MATERIALS_PASS: banked apexes, gateway ridges, canopy bays and glow trims reuse painted_world with exact Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_sculpt_materials_career.cfg"))
    quit(0)
