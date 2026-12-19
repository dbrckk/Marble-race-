extends SceneTree
## Painted world props: biome-authored spires/accent forms, near foreground
## silhouettes and skyline landmarks share one shader, reuse the lacquer micro
## maps + studio env, preserve the old flat roughness/metallic/emission in
## Economy and gate every added effect by tier.
const PROP_SHADER := "res://shaders/painted_world.gdshader"
const WORLDS = preload("res://scripts/track_universes.gd")
const MICRO := "res://assets/textures/lacquer_micro.png"
const MICRO_N := "res://assets/textures/lacquer_normal.png"
const ENV := "res://assets/textures/env/studio_env.png"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(PROP_SHADER) as Shader
    assert(sh != null, "Painted world prop shader must load")
    for needle in ["COLOR.rgb", "micro_texture", "micro_normal", "CLEARCOAT",
            "emission_energy", "detail_strength", "fallback_roughness",
            "filter_linear_mipmap_anisotropic"]:
        assert(sh.code.find(needle) != -1, "World prop shader missing %s" % needle)
    assert(sh.code.find("visual_quality > 0.5") != -1,
        "Painted world shader must gate every added effect behind visual_quality")

    var rough := {
        "near": [0.82, 0.24, 0.43],
        "spires": [0.72, 0.30, 0.50],
        "landmarks": [0.83, 0.38, 0.58],
    }
    var metal := {
        "near": [0.0, 0.17, 0.69],
        "spires": [0.0, 0.10, 0.42],
        "landmarks": [0.0, 0.12, 0.43],
    }

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_world_props_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        var world: Node3D = stage.board.get_node("World_%s" % WORLDS.THEMES[biome].replace(" ", "_"))
        assert(world.get_child_count() == 8, "Painted props must not add a world batch")
        var near: ShaderMaterial = stage._world_prop_mat("near")
        var spires: ShaderMaterial = stage._world_prop_mat("spires")
        var landmarks: ShaderMaterial = stage._world_prop_mat("landmarks")
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        assert(world.near_forms.material_override == near,
            "Near foreground silhouettes must use the painted world shader")
        assert(world.signature_landmarks.material_override == landmarks,
            "Skyline landmarks must use the painted world shader")
        assert((world.get_node("SignatureWorldSpires") as MultiMeshInstance3D).material_override == spires)
        assert((world.get_node("WorldAccentForms") as MultiMeshInstance3D).material_override == spires)

        for kind in ["near", "spires", "landmarks"]:
            var mat: ShaderMaterial = stage._world_prop_mat(kind)
            assert(mat.shader.resource_path == PROP_SHADER,
                "World props must use the dedicated painted shader")
            assert((mat.get_shader_parameter("micro_texture") as Texture2D).resource_path == MICRO)
            assert((mat.get_shader_parameter("micro_normal") as Texture2D).resource_path == MICRO_N)
            assert((mat.get_shader_parameter("env_map") as Texture2D).resource_path == ENV)
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), rough[kind][biome]))
            assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), metal[kind][biome]))
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))
        assert(is_equal_approx(float(spires.get_shader_parameter("emission_energy")), 0.22 if biome > 0 else 0.0))
        assert(is_equal_approx(float(near.get_shader_parameter("emission_energy")), 0.0))
        assert(is_equal_approx(float(landmarks.get_shader_parameter("emission_energy")), 0.0))
        if biome > 0:
            assert((spires.get_shader_parameter("emission_color") as Color).get_luminance() > 0.1)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for kind in ["near", "spires", "landmarks"]:
            var mat: ShaderMaterial = stage._world_prop_mat(kind)
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        for kind in ["near", "spires", "landmarks"]:
            var mat: ShaderMaterial = stage._world_prop_mat(kind)
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))

    print("WORLD_PROPS_PASS: painted world shader covers near forms, authored spires/accents and landmarks, reuses lacquer maps/env, zeroed in Economy")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_world_props_career.cfg"))
    quit(0)
