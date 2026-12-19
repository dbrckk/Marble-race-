extends SceneTree
## Glacier road uses the dedicated ice shader: crack/frost mask, ice ORM,
## clear-vs-frost roughness, back-scatter rim and tier-gated reflections.
const ICE_SHADER := "res://shaders/ice.gdshader"
const ICE_MASK := "res://assets/textures/materials/ice_craze.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_glacier_material_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    assert(stage.set_track(1))
    var sh := load(ICE_SHADER) as Shader
    assert(sh != null, "Ice shader must compile and load")
    for needle in ["ice_mask", "cracks", "frost", "CLEARCOAT", "visual_quality > 0.5", "env_map"]:
        assert(sh.code.find(needle) != -1, "Ice shader missing %s" % needle)
    var road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert(road.shader.resource_path == ICE_SHADER, "Glacier road uses the dedicated ice shader")
    assert((road.get_shader_parameter("ice_mask") as Texture2D).resource_path == ICE_MASK)
    assert((road.get_shader_parameter("surface_orm") as Texture2D).resource_path ==
        "res://assets/textures/pbr/ice_detail_orm.png")
    assert((road.get_shader_parameter("env_map") as Texture2D).resource_path ==
        "res://assets/textures/env/studio_env.png")
    assert(road.get_shader_parameter("ice_tint") is Color)
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("visual_quality")), 1.0))
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.40))
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.62))
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.0))
    stage.set_track(0)
    var wood_road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert(wood_road.shader.resource_path == "res://shaders/wood.gdshader")
    print("GLACIER_MATERIAL_PASS: dedicated ice shader, crack/frost mask binding, ice ORM and tier gating")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_glacier_material_career.cfg"))
    quit(0)
