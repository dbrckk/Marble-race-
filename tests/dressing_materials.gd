extends SceneTree
## Trackside dressing: brass/dark/wood boxes and sector sign plaques reuse
## painted_world through _sculpt_mat(), keeping original roughness/metallic,
## flat colours (mode 1) or vertex palettes (mode 2), and tiered detail/env.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_dressing_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var dressing = stage.board.get_node("ModularBrassAndSilkDressing")
        var gold: ShaderMaterial = dressing._gold
        var dark: ShaderMaterial = dressing._dark
        var wood: ShaderMaterial = dressing._wood
        var plates := dressing.get_node("SectorSignPlates") as MultiMeshInstance3D
        var sign_mat := plates.material_override as ShaderMaterial
        for mat in [gold, dark, wood, sign_mat]:
            assert(mat != null and mat.shader.resource_path == PROP_SHADER,
                "Trackside dressing must use painted_world")
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))
            assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.0))
        assert(is_equal_approx(float(gold.get_shader_parameter("fallback_roughness")), 0.26))
        assert(is_equal_approx(float(gold.get_shader_parameter("fallback_metallic")), 0.65))
        assert((gold.get_shader_parameter("base_tint") as Color).is_equal_approx(
            [Color("#d4a86a"),Color("#a8d1df"),Color("#c98a50")][biome]))
        assert(is_equal_approx(float(dark.get_shader_parameter("fallback_roughness")), 0.43))
        assert(is_equal_approx(float(dark.get_shader_parameter("fallback_metallic")), 0.38))
        assert(is_equal_approx(float(wood.get_shader_parameter("fallback_roughness")),
            [0.68,0.48,0.56][biome]))
        assert(is_equal_approx(float(wood.get_shader_parameter("fallback_metallic")),
            [0.0,0.22,0.32][biome]))
        for mat in [gold, dark, wood]:
            assert(is_equal_approx(float(mat.get_shader_parameter("base_tint_mode")), 1.0))
        assert(is_equal_approx(float(sign_mat.get_shader_parameter("fallback_roughness")), 0.46))
        assert(is_equal_approx(float(sign_mat.get_shader_parameter("fallback_metallic")), 0.30))
        assert(is_equal_approx(float(sign_mat.get_shader_parameter("base_tint_mode")), 2.0))
        assert((sign_mat.get_shader_parameter("base_tint") as Color).is_equal_approx(Color.WHITE))
        assert(dressing.static_batches.size() > 0)
        var logo_plate := false
        for batch in dressing.static_batches:
            var batch_mat := batch.material_override as ShaderMaterial
            assert(batch_mat != null and batch_mat.shader.resource_path == PROP_SHADER,
                "Every dressing batch must belong to a painted material group")
            if (is_equal_approx(float(batch_mat.get_shader_parameter("fallback_roughness")), 0.31) and
                    is_equal_approx(float(batch_mat.get_shader_parameter("fallback_metallic")), 0.20)):
                logo_plate = true
        assert(logo_plate, "Race logo plates must keep their 0.31/0.20 paint")

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for mat in [gold, dark, wood, sign_mat]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(not dressing.visible, "Economy must keep decorative dressing hidden")
        for mat in [gold, dark, wood, sign_mat]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))

    print("DRESSING_MATERIALS_PASS: trackside brass/dark/wood boxes and sign plaques reuse painted_world with exact fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_dressing_materials_career.cfg"))
    quit(0)
