extends SceneTree
## Micro-normal and wood fibre detail overlay: shared maps bound per material,
## shader-side normal compositing, tier gating and Economy zeroing.
const MICRO := "res://assets/textures/materials/micro_normal.png"
const WOOD := "res://assets/textures/materials/wood_detail.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var wood_sh := load("res://shaders/wood.gdshader") as Shader
    var ice_sh := load("res://shaders/ice.gdshader") as Shader
    var alloy_sh := load("res://shaders/alloy.gdshader") as Shader
    for pair in [[wood_sh, "wood_detail"], [wood_sh, "micro_normal"], [ice_sh, "micro_normal"], [alloy_sh, "micro_normal"]]:
        assert(pair[0] != null and pair[0].code.find(pair[1]) != -1, "Shader missing %s" % pair[1])
    assert(wood_sh.code.find("detail_strength") != -1)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_texture_detail_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    assert(stage.set_track(0))
    var road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert((road.get_shader_parameter("micro_normal") as Texture2D).resource_path == MICRO)
    assert((road.get_shader_parameter("wood_detail") as Texture2D).resource_path == WOOD)
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("micro_strength")), 0.55))
    assert(is_equal_approx(float(road.get_shader_parameter("detail_strength")), 0.55))
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("micro_strength")), 0.85))
    assert(is_equal_approx(float(road.get_shader_parameter("detail_strength")), 0.85))
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("micro_strength")), 0.0))
    assert(is_equal_approx(float(road.get_shader_parameter("detail_strength")), 0.0))
    assert(stage.set_track(1))
    var ice: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert((ice.get_shader_parameter("micro_normal") as Texture2D).resource_path == MICRO)
    assert(stage.set_track(2))
    var alloy: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert((alloy.get_shader_parameter("micro_normal") as Texture2D).resource_path == MICRO)
    print("TEXTURE_DETAIL_PASS: micro-normal and wood detail maps bound per material, composited, tier-gated and zeroed in Economy")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_texture_detail_career.cfg"))
    quit(0)
