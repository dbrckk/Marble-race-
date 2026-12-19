extends SceneTree
## Atmosphere polish: sky gradient per biome (gated), softer shadows per tier
## and sun-cookie projection on the key light (none in Economy).
const SKY_SHADER := "res://shaders/sky_gradient.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_sky_atmosphere_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var env: Environment = stage.world_environment
    var sky_shader := load(SKY_SHADER) as Shader
    assert(sky_shader != null and sky_shader.code.find("EYEDIR") != -1)
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    assert(stage.set_track(0))
    stage._apply_graphics_quality()
    assert(env.sky != null and env.background_mode == Environment.BG_SKY,
        "Balanced uses the gradient sky instead of a flat clear color")
    var sky_mat := env.sky.sky_material as ShaderMaterial
    assert(sky_mat != null and sky_mat.shader.resource_path == SKY_SHADER)
    assert(is_equal_approx(stage.primary_light.shadow_blur, 1.35))
    assert(is_equal_approx(float(sky_mat.get_shader_parameter("glow_strength")), 0.30))
    var wood_zenith: Variant = sky_mat.get_shader_parameter("zenith_color")
    assert(wood_zenith is Color)
    assert(stage.set_track(1))
    stage._apply_graphics_quality()
    assert(sky_mat.get_shader_parameter("zenith_color") != wood_zenith,
        "Each biome retunes the sky gradient")
    assert(stage.set_track(2))
    stage._apply_graphics_quality()

    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(stage.primary_light.shadow_blur, 2.10))

    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(env.background_mode == Environment.BG_COLOR,
        "Economy keeps the zero-cost flat background")
    assert(is_equal_approx(stage.primary_light.shadow_blur, 0.0))
    print("SKY_ATMOSPHERE_PASS: per-biome gradient sky, tiered shadow blur and Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_sky_atmosphere_career.cfg"))
    quit(0)
