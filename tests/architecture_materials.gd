extends SceneTree
## Passage architecture: portal piers, bridge pylons/trusses and bypass arches
## reuse painted_world through _world_prop_mat("arch"), keeping the original
## roughness/metallic/Economy clearcoat and adding tiered detail/env.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(PROP_SHADER) as Shader
    assert(sh != null and sh.code.find("fallback_clearcoat") != -1,
        "Painted world shader must expose fallback_clearcoat for Economy arches")
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_architecture_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var arch: ShaderMaterial = stage._world_prop_mat("arch")
        assert(arch.shader.resource_path == PROP_SHADER)
        assert(is_equal_approx(float(arch.get_shader_parameter("fallback_roughness")), [0.69,0.28,0.43][biome]))
        assert(is_equal_approx(float(arch.get_shader_parameter("fallback_metallic")), [0.10,0.12,0.52][biome]))
        assert(is_equal_approx(float(arch.get_shader_parameter("fallback_clearcoat")),
            (0.42 if biome == 1 else 0.0)))
        assert(is_equal_approx(float(arch.get_shader_parameter("emission_energy")), 0.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("visual_quality")), 1.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("env_strength")), 0.34))
        assert(is_equal_approx(float(arch.get_shader_parameter("detail_strength")), 0.45))

        assert(stage.course_sculptures.vault_posts.material_override == arch,
            "Passage piers must use the shared architecture material")
        for label in ["BatchedBypassBridgePylons", "BatchedBypassBridgeTrusses",
                "BypassPrecisionPortalArches"]:
            var node := stage.shortcut_route.find_child(label, true, false) as MultiMeshInstance3D
            assert(node != null and node.material_override == arch,
                "%s must use the shared architecture material" % label)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(arch.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("env_strength")), 0.55))
        assert(is_equal_approx(float(arch.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(arch.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("env_strength")), 0.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("detail_strength")), 0.0))
        assert(is_equal_approx(float(arch.get_shader_parameter("fallback_clearcoat")),
            (0.42 if biome == 1 else 0.0)))

    print("ARCHITECTURE_MATERIALS_PASS: passage piers, bridge pylons/trusses and bypass arches reuse painted_world with Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_architecture_materials_career.cfg"))
    quit(0)
