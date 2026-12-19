extends SceneTree
## Biome-coded world terrain: dedicated shader for rolling side terrain and
## depth ridges, reusing the existing PBR/detail/env maps, tier-gated with the
## exact flat Economy fallback and no extra batch/node.
const TERRAIN_SHADER := "res://shaders/world_terrain.gdshader"
const WORLDS = preload("res://scripts/track_universes.gd")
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
const NEAR_FALLBACK := [Color("#315544"), Color("#6098b4"), Color("#272d35")]
const FAR_FALLBACK := [Color("#244333"), Color("#426e82"), Color("#302e36")]
const FAR_ROUGH := [0.96, 0.44, 0.78]
const FAR_METAL := [0.0, 0.12, 0.24]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(TERRAIN_SHADER) as Shader
    assert(sh != null, "World terrain shader must load")
    for needle in ["terrain_style", "surface_albedo", "surface_orm", "detail_mask",
            "fallback_color", "fallback_roughness", "filter_linear_mipmap_anisotropic"]:
        assert(sh.code.find(needle) != -1, "Terrain shader missing %s" % needle)
    assert(sh.code.find("visual_quality < 0.5") != -1,
        "Economy must take the flat fallback branch before any texture sample")

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_world_terrain_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        var world: Node3D = stage.board.get_node("World_%s" % WORLDS.THEMES[biome].replace(" ", "_"))
        var side: MultiMeshInstance3D = world.get_node("RollingSideTerrain")
        var ridges: MultiMeshInstance3D = world.depth_ridges
        assert(world.get_child_count() == 8, "Terrain must not add a GPU batch")
        assert(side.multimesh.instance_count == 36 and ridges.multimesh.instance_count == 12)

        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var near: ShaderMaterial = stage._terrain_mat(false)
        var far: ShaderMaterial = stage._terrain_mat(true)
        assert(side.material_override == near and ridges.material_override == far,
            "Both terrain batches must use the shared terrain materials")
        for mat in [near, far]:
            assert(mat.shader.resource_path == TERRAIN_SHADER,
                "Terrain must use the dedicated terrain shader")
            assert(int(mat.get_shader_parameter("terrain_style")) == biome)
            assert((mat.get_shader_parameter("surface_albedo") as Texture2D).resource_path == ALBEDO[biome])
            assert((mat.get_shader_parameter("surface_normal") as Texture2D).resource_path == NORMAL[biome])
            assert((mat.get_shader_parameter("surface_orm") as Texture2D).resource_path == ORM[biome])
            assert((mat.get_shader_parameter("surface_macro") as Texture2D).resource_path == MACRO)
            assert((mat.get_shader_parameter("detail_mask") as Texture2D).resource_path == DETAIL[biome])
            assert((mat.get_shader_parameter("env_map") as Texture2D).resource_path == ENV)
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("macro_strength")), 0.26))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.14))
            assert(float(mat.get_shader_parameter("texture_scale")) > 0.5)
            assert(float(mat.get_shader_parameter("normal_strength")) > 0.2)

        assert(near.get_shader_parameter("fallback_color") == NEAR_FALLBACK[biome],
            "Near terrain Economy fallback must keep the original biome color")
        assert(far.get_shader_parameter("fallback_color") == FAR_FALLBACK[biome],
            "Depth ridge Economy fallback must keep the original biome color")
        assert(is_equal_approx(float(near.get_shader_parameter("fallback_roughness")), 0.75))
        assert(is_equal_approx(float(near.get_shader_parameter("fallback_metallic")), 0.0))
        assert(is_equal_approx(float(far.get_shader_parameter("fallback_roughness")), FAR_ROUGH[biome]))
        assert(is_equal_approx(float(far.get_shader_parameter("fallback_metallic")), FAR_METAL[biome]))

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for mat in [near, far]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("macro_strength")), 0.36))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.24))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        for mat in [near, far]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("macro_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))

    print("WORLD_TERRAIN_PASS: biome-coded terrain shader reuses PBR/detail/env maps for side terrain and depth ridges, zeroed in Economy")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_world_terrain_career.cfg"))
    quit(0)
