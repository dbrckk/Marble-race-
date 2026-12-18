extends SceneTree
## Lacquer enamel-relief regression: every painted toy material binds the
## original procedural micro-normal alongside the micro albedo, keeps its
## per-biome relief strength, ships mipmapped, and the existing visual_quality
## uniform still toggles the relief (skipped in Economy).
const NORMAL_PATH := "res://assets/textures/lacquer_normal.png"
const MICRO_PATH := "res://assets/textures/lacquer_micro.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_lacquer_normal_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var expected_strength := [0.55,0.5,0.85]
    for biome in range(3):
        assert(stage.set_track(biome),"Track %d must be reachable" % biome)
        var mat: ShaderMaterial = stage._lacquer(Color("#b17a57"))
        assert(mat.shader.resource_path == "res://shaders/lacquer.gdshader")
        var normal: Texture2D = mat.get_shader_parameter("micro_normal")
        var micro: Texture2D = mat.get_shader_parameter("micro_texture")
        assert(normal != null and normal.resource_path == NORMAL_PATH,
            "Painted toys must bind the authored enamel micro-normal")
        assert(micro != null and micro.resource_path == MICRO_PATH,
            "The existing micro albedo binding must stay intact")
        assert(int(mat.get_shader_parameter("surface_style")) == biome)
        assert(is_equal_approx(float(mat.get_shader_parameter("normal_strength")),expected_strength[biome]),
            "Per-biome enamel relief strength")
        # The material cache returns the same instance per pigment.
        assert(stage._lacquer(Color("#b17a57")) == mat)
        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")),0.0))
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")),1.0))

    var img := (preload(NORMAL_PATH) as Texture2D).get_image()
    assert(img.get_width() == 256 and img.get_height() == 256,"Micro-normal stays a 256px tile")
    assert(img.has_mipmaps(),"The enamel normal requires imported mip levels")
    var sum_r := 0.0
    var sum_g := 0.0
    var sum_b := 0.0
    var sum_sq := 0.0
    var count := 0
    for gy in range(16):
        for gx in range(16):
            var c := img.get_pixel(gx*16+8,gy*16+8)
            sum_r += c.r
            sum_g += c.g
            sum_b += c.b
            sum_sq += c.r*c.r + c.g*c.g
            count += 1
    var mean_r := sum_r/float(count)
    var mean_g := sum_g/float(count)
    var mean_b := sum_b/float(count)
    assert(absf(mean_r-0.5) < 0.05 and absf(mean_g-0.5) < 0.05,
        "A tangent-space normal map must stay centred on flat (%.3f, %.3f)" % [mean_r,mean_g])
    assert(mean_b > 0.92,"A tangent-space normal map must point mostly out of the surface")
    var var_xy := (sum_sq/float(count)) - (mean_r*mean_r + mean_g*mean_g)
    assert(var_xy > 0.0008,"The enamel relief must actually perturb the normal (variance %f)" % var_xy)

    print("LACQUER_NORMAL_PASS: procedural enamel micro-normal bound per biome, relief strengths, mipmapped 256px, Economy toggle")
    stage.queue_free()
    await process_frame
    quit(0)
