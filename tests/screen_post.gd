extends SceneTree
## Lens-post regression: one fullscreen screen pass on a CanvasLayer below the
## HUD, hidden in Economy, retuned per biome and per tier, with a smooth pulse
## that follows boost/speed. No new 3D light, shadow map or draw call is added.
const SHADER_PATH := "res://shaders/screen_post.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_screen_post_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var rect: ColorRect = stage.screen_post_rect
    var mat: ShaderMaterial = stage.screen_post_material
    assert(is_instance_valid(rect) and mat != null,"The lens screen pass must exist")
    assert(stage.screen_post_layer is CanvasLayer and stage.screen_post_layer.name == "ScreenFinish")
    assert(stage.screen_post_layer.layer == 0 and stage.screen_post_layer.layer < stage.ui.layer,
        "The lens pass sits below the HUD CanvasLayer so text stays pixel-crisp")
    assert(rect.name == "ScreenPost" and rect.material == mat)
    assert(rect.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "The lens pass must never intercept a touch")
    assert(mat.shader != null and mat.shader.resource_path == SHADER_PATH)

    # Economy: the backbuffer read is skipped and the pulse is zeroed.
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(not rect.visible,"Economy must skip the fullscreen backbuffer read")
    assert(is_equal_approx(float(mat.get_shader_parameter("pulse")),0.0))

    # Balanced on Woodworks: filmic grade + AA, no grain, narrow split.
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(rect.visible and stage.screen_post_layer.visible)
    assert(is_equal_approx(float(mat.get_shader_parameter("exposure")),1.02))
    assert(is_equal_approx(float(mat.get_shader_parameter("contrast")),1.07))
    assert(is_equal_approx(float(mat.get_shader_parameter("saturation")),1.09))
    assert(mat.get_shader_parameter("tint") == Color(1.035,1.006,0.955))
    assert(mat.get_shader_parameter("shadow_tone") == Color(0.014,0.02,0.022))
    assert(is_equal_approx(float(mat.get_shader_parameter("vignette_strength")),0.33))
    assert(mat.get_shader_parameter("vignette_color") == Color("#0b0d0a"))
    assert(is_equal_approx(float(mat.get_shader_parameter("aberration")),0.0009))
    assert(is_equal_approx(float(mat.get_shader_parameter("aa_strength")),1.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("grain")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")),0.24))
    assert(is_equal_approx(float(mat.get_shader_parameter("dither")),0.0020))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom")),0.10))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_wide")),0.62))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_threshold")),0.80))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_knee")),0.16))
    assert(mat.get_shader_parameter("bloom_tint") == Color(1.0,0.93,0.86))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_streak")),0.30))
    assert(mat.get_shader_parameter("streak_tint") == Color(0.84,0.92,1.0))
    assert(mat.get_shader_parameter("highlight_tone") == Color(0.020,0.012,0.002))

    # Ultra: faint grain and a wider chromatic split on the same single pass.
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(rect.visible)
    assert(is_equal_approx(float(mat.get_shader_parameter("grain")),0.011))
    assert(is_equal_approx(float(mat.get_shader_parameter("aberration")),0.0016))
    assert(is_equal_approx(float(mat.get_shader_parameter("aa_strength")),1.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")),0.34))
    assert(is_equal_approx(float(mat.get_shader_parameter("dither")),0.0020))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom")),0.18))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_wide")),0.95))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_streak")),0.55))
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()

    # Per-biome retune through the existing set_track path.
    assert(stage.set_track(1))
    assert(is_equal_approx(float(mat.get_shader_parameter("contrast")),1.06))
    assert(is_equal_approx(float(mat.get_shader_parameter("exposure")),1.01))
    assert(mat.get_shader_parameter("tint") == Color(0.958,1.004,1.062))
    assert(mat.get_shader_parameter("vignette_color") == Color("#060c14"))
    assert(mat.get_shader_parameter("highlight_tone") == Color(0.002,0.014,0.030))
    assert(stage.set_track(2))
    assert(is_equal_approx(float(mat.get_shader_parameter("exposure")),1.0))
    assert(mat.get_shader_parameter("tint") == Color(1.044,0.994,0.948))
    assert(mat.get_shader_parameter("highlight_tone") == Color(0.034,0.016,0.002))
    assert(mat.get_shader_parameter("shadow_tone") == Color(0.026,0.011,0.009))

    # Pulse: full on boost in RACING and written to the shader uniform.
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.boosting = true
    stage.boost_energy = 1.0
    # Boost visuals require actual forward motion, not a stationary flag.
    stage.player.linear_velocity = Vector3(0.0,0.0,-12.0)
    stage.screen_pulse = 0.0
    stage.screen_pulse_applied = 0.0
    for i in range(6):
        stage._update_screen_pulse(0.12)
    assert(stage.screen_pulse > 0.5,"Boost must drive the lens pulse toward full")
    assert(absf(float(mat.get_shader_parameter("pulse")) - stage.screen_pulse) < 0.01,
        "The pulse value must reach the shader uniform")
    # Calm in the menu: the pulse decays back to zero.
    stage.boosting = false
    stage.race_state = "MENU"
    for i in range(30):
        stage._update_screen_pulse(0.2)
    assert(stage.screen_pulse < 0.02,"The showroom keeps the lens calm")
    assert(float(mat.get_shader_parameter("pulse")) < 0.02)
    # Economy again: hidden and pulse reset even if it was mid-decay.
    stage.screen_pulse = 0.6
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(not rect.visible and stage.screen_pulse == 0.0)
    assert(is_equal_approx(float(mat.get_shader_parameter("pulse")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("sharpen")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("dither")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_wide")),0.0))
    assert(is_equal_approx(float(mat.get_shader_parameter("bloom_streak")),0.0))

    print("SCREEN_POST_PASS: lens pass below HUD, Economy skip, per-biome/tier grade, FXAA strength and boost pulse")
    stage.queue_free()
    await process_frame
    quit(0)
