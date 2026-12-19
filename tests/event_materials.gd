extends SceneTree
## Timed event hazards: the moving obstacle bodies reuse painted_world via
## _world_prop_mat("event") with the historical biome roughness/metallic, while
## the independent warning halos stay unshaded StandardMaterial3D; Forge piston
## steel uses a flat tinted painted_world material with its old 0.32 roughness.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_event_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var director: Node3D = stage.race_director
        var metal: ShaderMaterial = stage._world_prop_mat("event")
        assert(metal.shader.resource_path == PROP_SHADER)
        assert(is_equal_approx(float(metal.get_shader_parameter("fallback_roughness")),
            [0.56,0.34,0.42][biome]))
        assert(is_equal_approx(float(metal.get_shader_parameter("fallback_metallic")),
            [0.12,0.24,0.54][biome]))
        assert(is_equal_approx(float(metal.get_shader_parameter("emission_energy")), 0.0))
        assert(is_equal_approx(float(metal.get_shader_parameter("visual_quality")), 1.0))
        assert(is_equal_approx(float(metal.get_shader_parameter("env_strength")), 0.34))
        assert(is_equal_approx(float(metal.get_shader_parameter("detail_strength")), 0.45))
        var mode = metal.get_shader_parameter("base_tint_mode")
        assert(mode == null or is_equal_approx(float(mode), 0.0))

        var body := director.obstacles[0] as AnimatableBody3D
        var art := body.get_node("TimedObstacleArt") as MeshInstance3D
        assert(art.material_override == metal,
            "Timed obstacle bodies must use the shared event material")
        assert(body.get_child(2).material_override == metal,
            "Timed obstacle detail inlays must use the shared event material")
        assert(body.get_child(2).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        var halo := director.warning_rings[0].material_override as StandardMaterial3D
        assert(halo != null and halo.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
            "Warning halos must stay unshaded StandardMaterial3D")

        if biome == 2:
            var socket := director.get_node("PistonSocket_00") as MeshInstance3D
            var steel := socket.material_override as ShaderMaterial
            assert(steel != null and steel.shader.resource_path == PROP_SHADER,
                "Forge piston steel must use painted_world")
            assert((steel.get_shader_parameter("base_tint") as Color).is_equal_approx(Color("#797d80")))
            assert(is_equal_approx(float(steel.get_shader_parameter("fallback_roughness")), 0.32))
            assert(is_equal_approx(float(steel.get_shader_parameter("fallback_metallic")), 0.54))
            assert(is_equal_approx(float(steel.get_shader_parameter("base_tint_mode")), 1.0))
            assert(is_equal_approx(float(steel.get_shader_parameter("emission_energy")), 0.0))
            assert(is_equal_approx(float(steel.get_shader_parameter("visual_quality")), 1.0))

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(metal.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(metal.get_shader_parameter("env_strength")), 0.55))
        assert(is_equal_approx(float(metal.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(metal.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(metal.get_shader_parameter("env_strength")), 0.0))
        assert(is_equal_approx(float(metal.get_shader_parameter("detail_strength")), 0.0))

    print("EVENT_MATERIALS_PASS: timed event hazards reuse painted_world, piston steel keeps flat tint, warning halos stay unshaded")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_event_materials_career.cfg"))
    quit(0)
