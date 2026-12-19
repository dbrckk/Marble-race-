extends SceneTree
## Opening/final obstacle shells and ground paint reuse painted_world through
## _world_prop_mat("opening") with the original roughness 0.57, metallic 0,
## emission #232121 at 0.24 and tiered detail/env; Economy keeps the fallback.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_opening_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var mat: ShaderMaterial = stage._world_prop_mat("opening")
        assert(mat.shader.resource_path == PROP_SHADER)
        assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), 0.57))
        assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), 0.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.24))
        assert((mat.get_shader_parameter("emission_color") as Color).is_equal_approx(Color("#232121")))
        assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
        assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))

        var opening: MeshInstance3D = stage.board.get_node("Course_01/OpeningObstacleArt") as MeshInstance3D
        var final_art: MeshInstance3D = stage.final_obstacle_art as MeshInstance3D
        assert(opening.material_override == mat,
            "Opening obstacle art must use the shared opening material")
        assert(final_art != null and final_art.material_override == mat,
            "Final obstacle art must use the shared opening material")
        assert(opening.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        assert(final_art.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        assert(opening.get_child_count() == 0 and final_art.get_child_count() == 0)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
        assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))
        assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), 0.57))

    print("OPENING_MATERIALS_PASS: opening/final obstacle shells and ground paint reuse painted_world with exact Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_opening_materials_career.cfg"))
    quit(0)
