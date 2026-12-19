extends SceneTree
## Painted safety rails: vertex-coloured enamel on the existing instanced batch
## with micro-normal relief, clearcoat and Fresnel studio reflections per tier.
const RAIL_SHADER := "res://shaders/painted_rail.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(RAIL_SHADER) as Shader
    assert(sh != null and sh.code.find("COLOR.rgb") != -1 and sh.code.find("micro_normal") != -1
        and sh.code.find("CLEARCOAT") != -1, "Rail shader must compile and sample vertex paint")
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_rail_finish_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    for biome in range(3):
        assert(stage.set_track(biome))
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var rails: MultiMeshInstance3D = stage.track_surface.get_node("ProfiledSafetyRails")
        var material: ShaderMaterial = rails.material_override
        assert(material != null and material.shader.resource_path == RAIL_SHADER,
            "Rails use the dedicated painted shader")
        assert((material.get_shader_parameter("micro_normal") as Texture2D).resource_path ==
            "res://assets/textures/lacquer_normal.png")
        assert((material.get_shader_parameter("micro_texture") as Texture2D).resource_path ==
            "res://assets/textures/lacquer_micro.png")
        assert((material.get_shader_parameter("env_map") as Texture2D).resource_path ==
            "res://assets/textures/env/studio_env.png")
        assert(is_equal_approx(float(material.get_shader_parameter("base_roughness")), [0.54, 0.27, 0.36][biome]))
        assert(is_equal_approx(float(material.get_shader_parameter("base_metallic")), [0.12, 0.10, 0.42][biome]))
        assert(is_equal_approx(float(material.get_shader_parameter("visual_quality")), 1.0))
        assert(is_equal_approx(float(material.get_shader_parameter("env_strength")), 0.45))
        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(material.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(material.get_shader_parameter("env_strength")), 0.70))
        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(material.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(material.get_shader_parameter("env_strength")), 0.0))
        assert(rails.get_child_count() == 0, "Rail shader adds no extra child node")
    print("RAIL_FINISH_PASS: painted rails with micro-normal, clearcoat and Fresnel studio reflections per tier")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_rail_finish_career.cfg"))
    quit(0)
