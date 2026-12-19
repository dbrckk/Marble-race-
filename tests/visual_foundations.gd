extends SceneTree
## Visual foundations: 8x anisotropic PBR sampling, soft shadow filter,
## Ultra 4x MSAA, contrast-adaptive sharpening and ordered dithering per tier.
const ANISO := "rendering/textures/default_filters/anisotropic_filtering_level"
const SOFT_FILTER := "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"
const SHADOW_SIZE := "rendering/lights_and_shadows/directional_shadow/size"
const ANISO_SHADERS := [
    "res://shaders/wood.gdshader",
    "res://shaders/lacquer.gdshader",
    "res://shaders/ice.gdshader",
    "res://shaders/alloy.gdshader",
    "res://shaders/showroom_wall.gdshader",
    "res://shaders/world_terrain.gdshader",
    "res://shaders/painted_world.gdshader",
]

func _initialize() -> void:
    call_deferred("_run")

func _shader_has(path: String, needle: String) -> bool:
    var sh := load(path) as Shader
    assert(sh != null, "Shader must load: %s" % path)
    return sh.code.find(needle) != -1

func _run() -> void:
    assert(int(ProjectSettings.get_setting(ANISO)) == 3,
        "Project-wide anisotropic filtering must be 8x")
    assert(int(ProjectSettings.get_setting(SOFT_FILTER)) == 3,
        "Directional soft shadow filter must be raised to Soft High")
    assert(int(ProjectSettings.get_setting(SHADOW_SIZE)) == 4096,
        "Directional shadow atlas must stay 4096")
    for path in ANISO_SHADERS:
        assert(_shader_has(path, "filter_linear_mipmap_anisotropic"),
            "Tiling sampler needs anisotropic hint: %s" % path)

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_visual_foundations_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var mat: ShaderMaterial = stage.screen_post_material
    assert(mat != null and _shader_has("res://shaders/screen_post.gdshader", "uniform float sharpen"))
    assert(_shader_has("res://shaders/screen_post.gdshader", "uniform float dither"))

    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")), 0.24),
        "Balanced needs gentle CAS sharpen")
    assert(is_equal_approx(float(mat.get_shader_parameter("dither")), 0.0020),
        "Balanced needs ordered dithering to kill banding")
    assert(stage.get_viewport().msaa_3d == Viewport.MSAA_DISABLED)

    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")), 0.34))
    assert(stage.get_viewport().msaa_3d == Viewport.MSAA_4X,
        "Ultra raises hardware AA to 4x")

    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")), 0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("dither")), 0.0))
    assert(stage.get_viewport().msaa_3d == Viewport.MSAA_DISABLED)
    print("VISUAL_FOUNDATIONS_PASS: 8x anisotropic PBR sampling, soft shadow filter, Ultra 4x MSAA, CAS sharpen and ordered dither per tier")
    stage.queue_free()
    await process_frame
    quit(0)
