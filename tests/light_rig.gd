extends SceneTree
## Studio light rig: richer three-light sculpting on Balanced/Ultra while the
## Economy tier keeps the exact previous values (no new light, no new shadow map).
const KEY_COLORS := [Color("#ffecd5"), Color("#e2f4ff"), Color("#ffe0c5")]
const KEY_COLORS_HIGH := [Color("#ffe8cc"), Color("#dff3ff"), Color("#ffd9b4")]
const FILL_COLORS := [Color("#cee6ce"), Color("#c5eaff"), Color("#bdc6e5")]
const FILL_COLORS_HIGH := [Color("#cfe9d0"), Color("#bfe8ff"), Color("#c4c8f0")]
const AMBIENT_COLORS := [Color("#e0e6d9"), Color("#d7eaff"), Color("#dfdce4")]
const AMBIENT_COLORS_HIGH := [Color("#eaf3e2"), Color("#dff2ff"), Color("#ece3f1")]
const LAMP_COLORS_HIGH := [Color("#ffdca6"), Color("#cfe8ff"), Color("#ffbe86")]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_light_rig_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var key: DirectionalLight3D = stage.get_node("LargeSoftbox")
    var fill: DirectionalLight3D = stage.get_node("CoolFill")
    var env: Environment = stage.world_environment
    assert(key == stage.primary_light, "The key rig reuses the existing studio softbox")
    var light_count := 0
    for child in stage.get_children():
        if child is Light3D:
            light_count += 1
    assert(light_count == 3, "Exactly three lights exist: key, fill and hero spot (no new light)")
    # Economy keeps the exact pre-pass rig.
    for biome in range(3):
        assert(stage.set_track(biome))
        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(key.light_color == KEY_COLORS[biome], "Economy key colour unchanged")
        assert(is_equal_approx(key.light_energy, [1.30, 1.26, 1.30][biome]))
        assert(is_equal_approx(key.light_specular, 0.62))
        assert(not key.shadow_enabled)
        assert(fill.light_color == FILL_COLORS[biome])
        assert(is_equal_approx(fill.light_energy, [0.42, 0.46, 0.42][biome] * 0.88))
        assert(is_equal_approx(fill.light_specular, 0.0))
        assert(env.ambient_light_color == AMBIENT_COLORS[biome])
        assert(is_equal_approx(env.ambient_light_energy, [0.50, 0.52, 0.50][biome]))
        assert(stage.workshop_lamps.size() >= 8, "Pendant practicals stay on the existing lamp rig")
        for lamp in stage.workshop_lamps:
            assert(lamp.light_color == Color("#ffe3b4"), "Economy pendant colour unchanged")
            assert(is_equal_approx(lamp.light_energy, 0.22))
            assert(is_equal_approx(lamp.omni_range, 19.0))
    # Balanced raises sculpting, fill and ambient and softens shadows.
    for biome in range(3):
        assert(stage.set_track(biome))
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        assert(key.light_color == KEY_COLORS_HIGH[biome])
        assert(is_equal_approx(key.light_energy, [1.40, 1.34, 1.38][biome]))
        assert(is_equal_approx(key.light_specular, 0.78))
        assert(is_equal_approx(key.shadow_blur, 1.35))
        assert(is_equal_approx(key.shadow_opacity, 0.92))
        assert(fill.light_color == FILL_COLORS_HIGH[biome])
        assert(is_equal_approx(fill.light_energy, [0.56, 0.62, 0.56][biome]))
        assert(is_equal_approx(fill.light_specular, 0.18))
        assert(env.ambient_light_color == AMBIENT_COLORS_HIGH[biome])
        assert(is_equal_approx(env.ambient_light_energy, [0.56, 0.59, 0.55][biome]))
        assert(is_equal_approx(env.tonemap_exposure, [1.04, 1.07, 1.01][biome]))
        assert(is_equal_approx(env.adjustment_brightness, 1.02))
        assert(is_equal_approx(env.adjustment_contrast, 1.05))
        assert(is_equal_approx(env.adjustment_saturation, [1.09, 1.09, 1.06][biome]))
        for lamp in stage.workshop_lamps:
            assert(lamp.light_color == LAMP_COLORS_HIGH[biome], "Balanced pendant palette matches the biome")
            assert(is_equal_approx(lamp.light_energy, 0.30))
            assert(is_equal_approx(lamp.omni_range, 22.0))
    # Ultra: slightly stronger key specular, softer shadows.
    stage.set_track(0)
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(key.light_energy, 1.44))
    assert(is_equal_approx(key.light_specular, 0.84))
    assert(is_equal_approx(key.shadow_blur, 2.10))
    assert(is_equal_approx(key.shadow_opacity, 0.86))
    assert(is_equal_approx(fill.light_energy, 0.56 * 1.06))
    for lamp in stage.workshop_lamps:
        assert(lamp.light_color == LAMP_COLORS_HIGH[0])
        assert(is_equal_approx(lamp.light_energy, 0.36))
        assert(is_equal_approx(lamp.omni_range, 25.0))
    print("LIGHT_RIG_PASS: studio key/fill/ambient retuned on Balanced and Ultra, Economy unchanged, no new light")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_light_rig_career.cfg"))
    quit(0)
