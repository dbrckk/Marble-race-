extends SceneTree
## Biome-coded showroom walls: dedicated shader, one shared material per biome,
## reuses the existing PBR/detail/env maps, tier-gated with the exact flat
## Economy fallback and no extra node.
const WALL_SHADER := "res://shaders/showroom_wall.gdshader"
const PBR := "res://assets/textures/pbr/"
const ALBEDO := [
    PBR + "wood_detail_albedo_rough.png",
    PBR + "ice_detail_albedo_rough.png",
    PBR + "alloy_detail_albedo_rough.png"
]
const NORMAL := [
    PBR + "wood_detail_normal.png",
    PBR + "ice_detail_normal.png",
    PBR + "alloy_detail_normal.png"
]
const ORM := [
    PBR + "wood_detail_orm.png",
    PBR + "ice_detail_orm.png",
    PBR + "alloy_detail_orm.png"
]
const DETAIL := [
    "res://assets/textures/materials/wood_detail.png",
    "res://assets/textures/materials/ice_craze.png",
    "res://assets/textures/materials/alloy_brush.png"
]
const MACRO := PBR + "macro_breakup.png"
const ENV := "res://assets/textures/env/studio_env.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(WALL_SHADER) as Shader
    assert(sh != null, "Showroom wall shader must load")
    for needle in ["wall_style", "surface_albedo", "surface_orm", "detail_mask",
            "fallback_color", "filter_linear_mipmap_anisotropic"]:
        assert(sh.code.find(needle) != -1, "Wall shader missing %s" % needle)
    assert(sh.code.find("visual_quality < 0.5") != -1,
        "Economy must take the flat fallback branch before any texture sample")

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_showroom_walls_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var wall: ShaderMaterial = stage._wall_mat()
        assert(wall != null and wall.shader.resource_path == WALL_SHADER,
            "Walls must use the dedicated wall shader")
        assert(int(wall.get_shader_parameter("wall_style")) == biome)
        assert(wall.get_shader_parameter("fallback_color") == Color("#37353a"),
            "Economy fallback must keep the original dark grey wall")
        assert((wall.get_shader_parameter("surface_albedo") as Texture2D).resource_path == ALBEDO[biome])
        assert((wall.get_shader_parameter("surface_normal") as Texture2D).resource_path == NORMAL[biome])
        assert((wall.get_shader_parameter("surface_orm") as Texture2D).resource_path == ORM[biome])
        assert((wall.get_shader_parameter("surface_macro") as Texture2D).resource_path == MACRO)
        assert((wall.get_shader_parameter("detail_mask") as Texture2D).resource_path == DETAIL[biome])
        assert((wall.get_shader_parameter("env_map") as Texture2D).resource_path == ENV)
        assert(is_equal_approx(float(wall.get_shader_parameter("texture_scale")), [0.16, 0.14, 0.20][biome]))
        assert(is_equal_approx(float(wall.get_shader_parameter("normal_strength")), [0.75, 0.55, 0.80][biome]))
        assert(is_equal_approx(float(wall.get_shader_parameter("panel_strength")), [0.55, 0.45, 0.55][biome]))
        assert(is_equal_approx(float(wall.get_shader_parameter("base_metallic")), [0.0, 0.08, 0.42][biome]))
        assert(is_equal_approx(float(wall.get_shader_parameter("visual_quality")), 1.0))
        assert(is_equal_approx(float(wall.get_shader_parameter("env_strength")), 0.16))

        var walls := 0
        for child in stage.board.get_children():
            if not (child is Node3D) or child.get_child_count() != 1:
                continue
            var art := child.get_child(0) as MeshInstance3D
            if art != null and art.material_override == wall:
                walls += 1
        assert(walls == stage.SEGMENTS * 2,
            "All %d showroom walls must share the biome wall material" % (stage.SEGMENTS * 2))

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(wall.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(wall.get_shader_parameter("env_strength")), 0.28))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(wall.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(wall.get_shader_parameter("env_strength")), 0.0))

    print("SHOWROOM_WALLS_PASS: biome-coded wall shader reuses PBR/detail/env maps, shared by 36 walls, zeroed in Economy")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_showroom_walls_career.cfg"))
    quit(0)
