extends SceneTree
## Studio environment reflections on the hero marble, lacquer surfaces and
## premium glass skins: shared equirect binding, per-tier strength, Economy off.
const ENV := "res://assets/textures/env/studio_env.png"
const SHADERS := [
    "res://shaders/marble.gdshader",
    "res://shaders/premium_marble_glass.gdshader",
    "res://shaders/lacquer.gdshader",
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var img := Image.load_from_file(ProjectSettings.globalize_path(ENV))
    assert(img != null and img.get_width() == 2048 and img.get_height() == 1024,
        "Studio equirect must exist at 2048x1024")
    var mean := 0.0
    var peak := 0.0
    var blue_peak := 0.0
    for y in range(0, 1024, 64):
        for x in range(0, 2048, 64):
            var c := img.get_pixel(x, y)
            mean += c.v
            peak = maxf(peak, c.v)
            blue_peak = maxf(blue_peak, c.b - c.r)
    mean /= float(32 * 16)
    assert(mean > 0.05 and mean < 0.60, "Studio env mean luminance must be moderate (%.2f)" % mean)
    assert(peak > 0.6, "Studio env must contain readable softbox highlights")
    var seam := 0.0
    for y in range(0, 1024, 16):
        seam += absf(img.get_pixel(0, y).v - img.get_pixel(2047, y).v)
    seam /= 64.0
    assert(seam < 0.03, "Studio equirect must wrap horizontally (seam %.3f)" % seam)
    assert(blue_peak > 0.08, "Studio env needs a cool fill/strip contrast (%.2f)" % blue_peak)
    for path in SHADERS:
        var sh := load(path) as Shader
        assert(sh != null and sh.code.find("env_map") != -1 and sh.code.find("env_strength") != -1,
            "Shader must sample the studio env: %s" % path)

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_materials_gloss_career.cfg"
    stage.career.unlocked = 3
    assert(stage.set_track(0))
    stage.set_process(false)
    stage.set_physics_process(false)
    stage.start_race("Grip Tape")
    assert(stage.player.glass_material != null)
    var marble: ShaderMaterial = stage.player.glass_material
    assert(marble.shader.resource_path == "res://shaders/marble.gdshader")
    assert((marble.get_shader_parameter("env_map") as Texture2D).resource_path == ENV)
    stage.set_graphics_quality(1)
    assert(is_equal_approx(float(marble.get_shader_parameter("env_strength")), 0.55))
    stage.set_graphics_quality(2)
    assert(is_equal_approx(float(marble.get_shader_parameter("env_strength")), 0.85))
    stage.set_graphics_quality(0)
    assert(is_equal_approx(float(marble.get_shader_parameter("env_strength")), 0.0))

    var lacquer: ShaderMaterial = null
    for key in stage.render_materials:
        if str(key).begins_with("lacquer_"):
            lacquer = stage.render_materials[key] as ShaderMaterial
            break
    assert(lacquer != null, "At least one lacquer material must exist")
    assert((lacquer.get_shader_parameter("env_map") as Texture2D).resource_path == ENV)
    stage.set_graphics_quality(2)
    assert(is_equal_approx(float(lacquer.get_shader_parameter("env_strength")), 0.80))
    stage.set_graphics_quality(1)
    assert(is_equal_approx(float(lacquer.get_shader_parameter("env_strength")), 0.50))
    stage.set_graphics_quality(0)
    assert(is_equal_approx(float(lacquer.get_shader_parameter("env_strength")), 0.0))
    print("MATERIALS_GLOSS_PASS: studio equirect, marble and lacquer env binding, tier strength and Economy off")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_materials_gloss_career.cfg"))
    quit(0)
