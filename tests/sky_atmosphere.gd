extends SceneTree
## Atmosphere polish: sky gradient per biome (gated), softer shadows per tier
## and sun-cookie projection on the key light (none in Economy).
const SKY_SHADER := "res://shaders/sky_gradient.gdshader"
const COOKIES := [
    "res://assets/textures/light/sun_cookie_woodworks.png",
    "res://assets/textures/light/sun_cookie_glacier.png",
    "res://assets/textures/light/sun_cookie_forge.png",
]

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
    for i in range(3):
        var word: String = ["woodworks", "glacier", "forge"][i]
        var img := Image.load_from_file(ProjectSettings.globalize_path(COOKIES[i]))
        assert(img != null and img.get_width() == 512 and img.get_height() == 512,
            "Sun cookie missing for %s" % word)
        var dark := 0
        for y in range(0, 512, 16):
            for x in range(0, 512, 16):
                if img.get_pixel(x, y).v < 0.7:
                    dark += 1
        assert(dark > 20 and dark < 1300, "Cookie needs a soft partial pattern (%s: %d dark)" % [word, dark])

    stage.graphics_setting = 1
    stage.graphics_quality = 1
    assert(stage.set_track(0))
    stage._apply_graphics_quality()
    assert(env.sky != null and env.background_mode == Environment.BG_SKY,
        "Balanced uses the gradient sky instead of a flat clear color")
    var sky_mat := env.sky.sky_material as ShaderMaterial
    assert(sky_mat != null and sky_mat.shader.resource_path == SKY_SHADER)
    assert(is_equal_approx(stage.primary_light.shadow_blur, 1.1))
    assert(stage.primary_light.light_projector != null and
        stage.primary_light.light_projector.resource_path == COOKIES[0],
        "Balanced key light must project the Woodworks leaf cookie")
    assert(is_equal_approx(float(sky_mat.get_shader_parameter("glow_strength")), 0.30))
    var wood_zenith: Variant = sky_mat.get_shader_parameter("zenith_color")
    assert(wood_zenith is Color)
    assert(stage.set_track(1))
    stage._apply_graphics_quality()
    assert(stage.primary_light.light_projector.resource_path == COOKIES[1])
    assert(sky_mat.get_shader_parameter("zenith_color") != wood_zenith,
        "Each biome retunes the sky gradient")
    assert(stage.set_track(2))
    stage._apply_graphics_quality()
    assert(stage.primary_light.light_projector.resource_path == COOKIES[2])

    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(stage.primary_light.shadow_blur, 1.7))

    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(env.background_mode == Environment.BG_COLOR,
        "Economy keeps the zero-cost flat background")
    assert(stage.primary_light.light_projector == null,
        "Economy must not sample a light cookie")
    assert(is_equal_approx(stage.primary_light.shadow_blur, 0.0))
    print("SKY_ATMOSPHERE_PASS: per-biome gradient sky, tiered shadow blur, sun-cookie projection and Economy fallback")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_sky_atmosphere_career.cfg"))
    quit(0)
