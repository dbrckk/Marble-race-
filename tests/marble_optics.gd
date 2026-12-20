extends SceneTree
## Marble glass upgrade: a shared band function sampled twice (surface +
## refracted view) for inner parallax, plus Fresnel thin-film iridescence.
const MARBLE_SHADER := "res://shaders/marble.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(MARBLE_SHADER) as Shader
    assert(sh != null, "Marble shader must compile and load")
    for needle in ["inner_depth", "iridescence", "marble_bands", "transpose(mat3(MODEL_MATRIX))",
            "spectrum", "patina_map", "patina_strength"]:
        assert(sh.code.find(needle) != -1, "Marble shader missing %s" % needle)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_marble_optics_career.cfg"
    stage.career.unlocked = 3
    assert(stage.set_track(0))
    stage.set_process(false)
    stage.set_physics_process(false)
    stage.start_race("Grip Tape")
    assert(stage.player.glass_material != null)
    var mat: ShaderMaterial = stage.player.glass_material
    assert(mat.shader.resource_path == MARBLE_SHADER)
    var rival: ShaderMaterial = stage.rival_render.material
    assert(rival != null and rival.shader.resource_path == MARBLE_SHADER)
    assert((mat.get_shader_parameter("patina_map") as Texture2D).resource_path ==
        "res://assets/textures/materials/marble_patina.png")
    assert((rival.get_shader_parameter("patina_map") as Texture2D).resource_path ==
        "res://assets/textures/materials/marble_patina.png")
    stage.set_graphics_quality(1)
    assert(is_equal_approx(float(mat.get_shader_parameter("inner_depth")), 0.10))
    assert(is_equal_approx(float(mat.get_shader_parameter("iridescence")), 0.45))
    assert(is_equal_approx(float(mat.get_shader_parameter("patina_strength")), 0.55))
    assert(is_equal_approx(float(rival.get_shader_parameter("inner_depth")), 0.10))
    assert(is_equal_approx(float(rival.get_shader_parameter("iridescence")), 0.45))
    assert(is_equal_approx(float(rival.get_shader_parameter("patina_strength")), 0.55))
    stage.set_graphics_quality(2)
    assert(is_equal_approx(float(mat.get_shader_parameter("inner_depth")), 0.16))
    assert(is_equal_approx(float(mat.get_shader_parameter("iridescence")), 0.75))
    assert(is_equal_approx(float(mat.get_shader_parameter("patina_strength")), 0.85))
    assert(is_equal_approx(float(rival.get_shader_parameter("inner_depth")), 0.16))
    assert(is_equal_approx(float(rival.get_shader_parameter("iridescence")), 0.75))
    assert(is_equal_approx(float(rival.get_shader_parameter("patina_strength")), 0.85))
    stage.set_graphics_quality(0)
    assert(is_equal_approx(float(mat.get_shader_parameter("inner_depth")), 0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("iridescence")), 0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("patina_strength")), 0.0))
    assert(is_equal_approx(float(rival.get_shader_parameter("inner_depth")), 0.0))
    assert(is_equal_approx(float(rival.get_shader_parameter("iridescence")), 0.0))
    assert(is_equal_approx(float(rival.get_shader_parameter("patina_strength")), 0.0))
    print("MARBLE_OPTICS_PASS: shared band depth, refracted inner layer, thin-film iridescence and patina gated per tier")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_marble_optics_career.cfg"))
    quit(0)
