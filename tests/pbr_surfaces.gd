extends SceneTree
## Authored PBR detail pack regression: every road finish binds its own CC0
## photo-scanned detail set (albedo + roughness in alpha, GL normal), timber
## rooms/props always use the plank set, tints keep the calibrated palette,
## the textures are mipmapped RGBA and roughness stays inside the finish band.

const WOOD_ALBEDO := "res://assets/textures/pbr/wood_detail_albedo_rough.png"
const WOOD_NORMAL := "res://assets/textures/pbr/wood_detail_normal.png"
const ICE_ALBEDO := "res://assets/textures/pbr/ice_detail_albedo_rough.png"
const ICE_NORMAL := "res://assets/textures/pbr/ice_detail_normal.png"
const ALLOY_ALBEDO := "res://assets/textures/pbr/alloy_detail_albedo_rough.png"
const ALLOY_NORMAL := "res://assets/textures/pbr/alloy_detail_normal.png"
const WOOD_ORM := "res://assets/textures/pbr/wood_detail_orm.png"
const ICE_ORM := "res://assets/textures/pbr/ice_detail_orm.png"
const ALLOY_ORM := "res://assets/textures/pbr/alloy_detail_orm.png"
const MACRO := "res://assets/textures/pbr/macro_breakup.png"

func _initialize() -> void:
    call_deferred("_run")

func _sample_roughness(image: Image) -> float:
    var total := 0.0
    var count := 0
    for gy in range(8):
        for gx in range(8):
            var x: int = int(float(gx+0.5) / 8.0 * image.get_width())
            var y: int = int(float(gy+0.5) / 8.0 * image.get_height())
            total += image.get_pixel(x,y).a
            count += 1
    return total / float(count)

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_pbr_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    var expected_albedo := [WOOD_ALBEDO,ICE_ALBEDO,ALLOY_ALBEDO]
    var expected_normal := [WOOD_NORMAL,ICE_NORMAL,ALLOY_NORMAL]
    var expected_orm := [WOOD_ORM,ICE_ORM,ALLOY_ORM]
    var expected_strength := [1.35,1.5,1.0]
    var expected_size := [1024,1024,512]
    var rough_band := [[0.50,0.92],[0.22,0.50],[0.30,0.60]]
    var expected_shader := ["res://shaders/wood.gdshader","res://shaders/ice.gdshader","res://shaders/alloy.gdshader"]
    for biome in range(3):
        assert(stage.set_track(biome),"Track %d must be reachable" % biome)
        var road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]),true)
        assert(road.shader.resource_path == expected_shader[biome],
            "Road must use its biome shader (%s)" % expected_shader[biome])
        assert(int(road.get_shader_parameter("surface_finish")) == biome,
            "Road material must declare its finish")
        var albedo: Texture2D = road.get_shader_parameter("surface_albedo")
        var normal: Texture2D = road.get_shader_parameter("surface_normal")
        assert(albedo != null and albedo.resource_path == expected_albedo[biome],
            "Road must bind the authored albedo/roughness detail set for its biome")
        assert(normal != null and normal.resource_path == expected_normal[biome],
            "Road must bind the authored normal map for its biome")
        assert(is_equal_approx(float(road.get_shader_parameter("normal_strength")),expected_strength[biome]))
        var orm: Texture2D = road.get_shader_parameter("surface_orm")
        assert(orm != null and orm.resource_path == expected_orm[biome],
            "Road must bind its ORM map (AO / roughness / metallic)")
        var macro: Texture2D = road.get_shader_parameter("surface_macro")
        assert(macro != null and macro.resource_path == MACRO,
            "Road must bind the tileable macro breakup noise")
        var img := albedo.get_image()
        var nimg := normal.get_image()
        assert(img.get_width() == expected_size[biome] and img.get_height() == expected_size[biome],
            "Unexpected detail resolution")
        assert(img.has_mipmaps() and nimg.has_mipmaps(),
            "Authored PBR textures require imported mip levels")
        assert(img.detect_alpha(),"The roughness must travel in the albedo alpha channel")
        var mean_rough := _sample_roughness(img)
        var band: Array = rough_band[biome]
        assert(mean_rough > float(band[0]) + 0.04 and mean_rough < float(band[1]) - 0.04,
            "Authored roughness out of its calibrated finish band: %f" % mean_rough)
        # The cached material is reused instead of rebuilt per call.
        assert(stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]),true) == road)

    # Timber rooms and species props always use the plank set (finish 0),
    # regardless of the currently selected biome (Forge is active here).
    var room: ShaderMaterial = stage._wood_mat(Color("#604535"))
    assert(int(room.get_shader_parameter("surface_finish")) == 0)
    assert((room.get_shader_parameter("surface_albedo") as Texture2D).resource_path == WOOD_ALBEDO)
    assert((room.get_shader_parameter("surface_normal") as Texture2D).resource_path == WOOD_NORMAL)
    assert(room != stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]),true),
        "Room timber and road finish must stay separate materials")

    # Economy keeps the authored albedo but switches the relief off through
    # the existing visual_quality uniform; no new shader path is required.
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    var forge_road: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]),true)
    assert(is_equal_approx(float(forge_road.get_shader_parameter("visual_quality")),0.0))
    assert(is_equal_approx(float(forge_road.get_shader_parameter("macro_strength")),0.0))
    assert((forge_road.get_shader_parameter("surface_albedo") as Texture2D).resource_path == ALLOY_ALBEDO)
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(is_equal_approx(float(forge_road.get_shader_parameter("visual_quality")),1.0))
    assert(is_equal_approx(float(forge_road.get_shader_parameter("macro_strength")),0.14))

    print("PBR_SURFACES_PASS: per-biome authored detail sets, roughness bands, mipmapped RGBA, room timber and Economy relief toggle")
    stage.queue_free()
    await process_frame
    quit(0)
