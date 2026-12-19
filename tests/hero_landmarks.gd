extends SceneTree
## Hero landmarks: the three signature monuments and their animated accents
## reuse painted_world via _world_prop_mat("hero") and _sculpt_mat(), keeping
## original roughness/metallic/emission and Economy fallbacks; tiering applies.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_hero_landmarks_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var sig = stage.board.get_node("TrackSignatureLandmarks")
        var hero := sig.hero.material_override as ShaderMaterial
        var detail := sig.details.material_override as ShaderMaterial
        assert(hero != null and hero.shader.resource_path == PROP_SHADER,
            "Signature hero mesh must use painted_world")
        assert(detail != null and detail.shader.resource_path == PROP_SHADER,
            "Signature animated accents must use painted_world")
        assert(hero == stage._world_prop_mat("hero"),
            "Signature hero mesh must share the hero material")
        assert(sig.detail_material is ShaderMaterial and sig.detail_material == detail,
            "detail_material must reference the shader accent material")
        assert(is_equal_approx(float(hero.get_shader_parameter("fallback_roughness")), [0.72,0.26,0.39][biome]))
        assert(is_equal_approx(float(hero.get_shader_parameter("fallback_metallic")), [0.06,0.10,0.62][biome]))
        assert(is_equal_approx(float(hero.get_shader_parameter("emission_energy")), 0.0))
        var hero_mode = hero.get_shader_parameter("base_tint_mode")
        assert(hero_mode == null or is_equal_approx(float(hero_mode), 0.0))
        assert(is_equal_approx(float(detail.get_shader_parameter("fallback_roughness")), 0.40))
        assert(is_equal_approx(float(detail.get_shader_parameter("fallback_metallic")),
            (0.19 if biome < 2 else 0.42)))
        assert(is_equal_approx(float(detail.get_shader_parameter("emission_energy")),
            [0.14,0.64,1.04][biome]))
        assert(is_equal_approx(float(detail.get_shader_parameter("detail_strength")), 0.45))
        for mat in [hero, detail]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
        assert(sig.hero.multimesh.instance_count == 12)
        assert(sig.details.multimesh.instance_count > 0)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for mat in [hero, detail]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        for mat in [hero, detail]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))

    print("HERO_LANDMARKS_PASS: signature monuments and animated accents reuse painted_world with exact Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_hero_landmarks_career.cfg"))
    quit(0)
