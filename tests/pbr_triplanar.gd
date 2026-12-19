extends SceneTree
## PBR library: ORM maps (AO / roughness / metallic), tileable macro breakup
## and the triplanar wood shader bound per biome, Economy-off.
const PBR := "res://assets/textures/pbr/"
const ORM := [PBR + "wood_detail_orm.png", PBR + "ice_detail_orm.png", PBR + "alloy_detail_orm.png"]
const MACRO := PBR + "macro_breakup.png"
const EXPECTED_SIZE := [1024, 1024, 512]
const METAL_MIN := [0.0, 0.0, 0.75]
const ROUGH_BAND := [[0.50, 0.92], [0.22, 0.50], [0.30, 0.60]]

func _initialize() -> void:
    call_deferred("_run")

func _mean_abs(path: String) -> float:
    var img := Image.load_from_file(ProjectSettings.globalize_path(path))
    assert(img != null, "Missing image: %s" % path)
    return float(img.get_width())

func _mean(img: Image, channel: int) -> float:
    var total := 0.0
    var count := 0
    for gy in range(8):
        for gx in range(8):
            var x: int = int(float(gx + 0.5) / 8.0 * img.get_width())
            var y: int = int(float(gy + 0.5) / 8.0 * img.get_height())
            var c := img.get_pixel(x, y)
            total += [c.r, c.g, c.b][channel]
            count += 1
    return total / float(count)

func _run() -> void:
    var macro_img := Image.load_from_file(ProjectSettings.globalize_path(MACRO))
    assert(macro_img != null and macro_img.get_width() == 512 and macro_img.get_height() == 512,
        "Tileable macro breakup map must exist at 512px")
    var sum := 0.0
    var sq := 0.0
    var values := []
    for y in range(0, 512, 8):
        for x in range(0, 512, 8):
            var v := macro_img.get_pixel(x, y).r
            values.append(v)
            sum += v
    var mean := sum / float(values.size())
    for v in values:
        sq += (v - mean) * (v - mean)
    var std := sqrt(sq / float(values.size()))
    assert(std > 0.05 and std < 0.30, "Macro map needs moderate contrast (std %.3f)" % std)

    for i in range(3):
        var orm := Image.load_from_file(ProjectSettings.globalize_path(ORM[i]))
        assert(orm != null and orm.get_width() == EXPECTED_SIZE[i] and orm.get_height() == EXPECTED_SIZE[i],
            "ORM map resolution mismatch: %s" % ORM[i])
        var tex := load(ORM[i]) as Texture2D
        assert(tex != null and tex.get_image().has_mipmaps(),
            "ORM map must be imported with mipmaps (%s)" % ORM[i])
        var ao := _mean(orm, 0)
        var rough := _mean(orm, 1)
        var metal := _mean(orm, 2)
        assert(ao > 0.55 and ao <= 1.0, "AO must darken crevices only (%s: %.2f)" % [ORM[i], ao])
        assert(metal >= METAL_MIN[i] and metal <= 0.95,
            "Metallic channel mismatch for set %d (%.2f)" % [i, metal])
        var band: Array = ROUGH_BAND[i]
        assert(rough > float(band[0]) + 0.03 and rough < float(band[1]) - 0.03,
            "ORM roughness must stay inside its calibrated finish band (%s: %.2f)" % [ORM[i], rough])

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_pbr_triplanar_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    for biome in range(3):
        assert(stage.set_track(biome))
        var road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
        var bound_orm: Texture2D = road.get_shader_parameter("surface_orm")
        var bound_macro: Texture2D = road.get_shader_parameter("surface_macro")
        assert(bound_orm != null and bound_orm.resource_path == ORM[biome], "Road must bind its ORM map")
        assert(bound_macro != null and bound_macro.resource_path == MACRO, "Road must bind the shared macro map")
        assert(road.shader.resource_path == [
            "res://shaders/wood.gdshader",
            "res://shaders/ice.gdshader",
            "res://shaders/alloy.gdshader"][biome])
    var sh := load("res://shaders/wood.gdshader") as Shader
    assert(sh.code.find("surface_orm") != -1 and sh.code.find("surface_macro") != -1)
    assert(sh.code.find("filter_linear_mipmap_anisotropic") != -1)
    assert(sh.code.find("AO =") != -1, "Wood shader must drive AO from the ORM red channel")
    assert(sh.code.find("varying vec3 local_normal") != -1, "Triplanar projection needs the local normal")
    var probe: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(probe.get_shader_parameter("macro_strength")), 0.18))
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(probe.get_shader_parameter("macro_strength")), 0.14))
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(probe.get_shader_parameter("macro_strength")), 0.0))
    print("PBR_TRIPLANAR_PASS: ORM AO/rough/metal maps, tileable macro breakup, triplanar wood shader and Economy gating")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_pbr_triplanar_career.cfg"))
    quit(0)
