extends SceneTree
## Premium obstacle finishes: chrome bands, colour inlays, inset plates and
## rubber footings reuse painted_world through _world_prop_mat("bump_*"),
## preserving per-instance vertex tints, the original roughness/metallic pair
## per batch and tiered detail/env; Economy keeps the batches hidden.
const PROP_SHADER := "res://shaders/painted_world.gdshader"
const SPECS := [
    ["PostChromeBands", "bump_band", 0.25, 0.66],
    ["PostColorInlays", "bump_cap", 0.30, 0.23],
    ["ObstacleInsetPlates", "bump_plate", 0.35, 0.17],
    ["ObstacleRubberFootings", "bump_foot", 0.77, 0.01],
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_bumper_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var finish: Node3D = stage.board.get_node("PremiumObstacleFinishes")
        assert(finish.get_child_count() == 4)
        for spec in SPECS:
            var batch := finish.get_node(str(spec[0])) as MultiMeshInstance3D
            var mat := batch.material_override as ShaderMaterial
            assert(mat != null and mat.shader.resource_path == PROP_SHADER,
                "%s must use painted_world" % spec[0])
            assert(mat == stage._world_prop_mat(str(spec[1])),
                "%s must share its bump role material" % spec[0])
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), float(spec[2])),
                "%s must keep roughness %s" % [spec[0], spec[2]])
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), float(spec[3])),
                "%s must keep metallic %s" % [spec[0], spec[3]])
            assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))
            var mode = mat.get_shader_parameter("base_tint_mode")
            assert(mode == null or is_equal_approx(float(mode), 0.0),
                "%s must keep its vertex-colour x instance tint" % spec[0])
            assert(batch.multimesh.use_colors and batch.multimesh.instance_count > 0)
            assert(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            assert(batch.get_child_count() == 0)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for spec in SPECS:
            var mat := (finish.get_node(str(spec[0])) as MultiMeshInstance3D).material_override as ShaderMaterial
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(not finish.visible, "Economy must keep obstacle detail batches hidden")
        for spec in SPECS:
            var mat := (finish.get_node(str(spec[0])) as MultiMeshInstance3D).material_override as ShaderMaterial
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))

    print("BUMPER_MATERIALS_PASS: obstacle chrome bands, inlays, inset plates and rubber footings reuse painted_world with exact fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_bumper_materials_career.cfg"))
    quit(0)
