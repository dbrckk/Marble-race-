extends SceneTree
## Forge road uses the dedicated brushed-alloy shader: neutral steel from scan
## luminance, brushed streak map, thermal oxide, stretched studio reflection.
const ALLOY_SHADER := "res://shaders/alloy.gdshader"
const ALLOY_BRUSH := "res://assets/textures/materials/alloy_brush.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_forge_material_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    assert(stage.set_track(2))
    var sh := load(ALLOY_SHADER) as Shader
    assert(sh != null, "Alloy shader must compile and load")
    for needle in ["brush_map", "oxide_color", "smear", "surface_macro", "visual_quality > 0.5", "env_map"]:
        assert(sh.code.find(needle) != -1, "Alloy shader missing %s" % needle)
    var road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]), true)
    assert(road.shader.resource_path == ALLOY_SHADER, "Forge road uses the dedicated alloy shader")
    assert((road.get_shader_parameter("brush_map") as Texture2D).resource_path == ALLOY_BRUSH)
    assert((road.get_shader_parameter("surface_orm") as Texture2D).resource_path ==
        "res://assets/textures/pbr/alloy_detail_orm.png")
    assert((road.get_shader_parameter("env_map") as Texture2D).resource_path ==
        "res://assets/textures/env/studio_env.png")
    var alloy_tint: Color = road.get_shader_parameter("alloy_color")
    assert(alloy_tint.b > alloy_tint.r, "Alloy tint must stay cool (blue above red)")
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.40))
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.62))
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(road.get_shader_parameter("env_strength")), 0.0))
    print("FORGE_MATERIAL_PASS: dedicated brushed alloy shader, brush/oxide mask, macro breakup and tier gating")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_forge_material_career.cfg"))
    quit(0)
