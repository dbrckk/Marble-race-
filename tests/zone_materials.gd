extends SceneTree
## Course mechanics surfaces: speed/ice ribbons and Forge vent footprints reuse
## painted_world via _sculpt_mat() with the historical per-station roughness,
## metallic, emission colour/energy and Economy fallback; warning rims and
## flame plumes stay unshaded StandardMaterial3D.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_zone_materials_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()
        var mech: Node3D = stage.course_mechanics
        assert(mech.zones.size() == 5)
        if biome < 2:
            var ribbon_count := 0
            for zone in mech.zones:
                var ribbon: MeshInstance3D = null
                for child in zone.get_children():
                    if child is MeshInstance3D and child.mesh is BoxMesh:
                        ribbon = child
                        break
                assert(ribbon != null, "Each zone needs its painted ribbon")
                ribbon_count += 1
                var mat := ribbon.material_override as ShaderMaterial
                assert(mat != null and mat.shader.resource_path == PROP_SHADER,
                    "Ribbons must use painted_world")
                assert(is_equal_approx(float(mat.get_shader_parameter("base_tint_mode")), 1.0))
                assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), 0.25))
                assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.32))
                var rough := float(mat.get_shader_parameter("fallback_roughness"))
                if biome == 1:
                    assert(is_equal_approx(rough, 0.16) or is_equal_approx(rough, 0.195) or is_equal_approx(rough, 0.23),
                        "Glacier station roughness must stay in its authored set (got %s)" % rough)
                    assert((mat.get_shader_parameter("emission_color") as Color).is_equal_approx(Color("#7ddaff")))
                else:
                    assert(is_equal_approx(rough, 0.45) or is_equal_approx(rough, 0.505) or is_equal_approx(rough, 0.56),
                        "Woodworks station roughness must stay in its authored set (got %s)" % rough)
                    assert((mat.get_shader_parameter("emission_color") as Color).is_equal_approx(Color("#e6b56e")))
                assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
                assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
                assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))
            assert(ribbon_count == 5)
        else:
            var vent_count := 0
            for zone in mech.zones:
                var footprint := zone.get_node_or_null("VentFootprint") as MeshInstance3D
                assert(footprint != null, "Each Forge zone needs its vent footprint")
                vent_count += 1
                var mat := footprint.material_override as ShaderMaterial
                assert(mat != null and mat.shader.resource_path == PROP_SHADER,
                    "Vent footprint must use painted_world")
                assert((mat.get_shader_parameter("base_tint") as Color).is_equal_approx(Color("#4b4045")))
                assert(is_equal_approx(float(mat.get_shader_parameter("base_tint_mode")), 1.0))
                assert(is_equal_approx(float(mat.get_shader_parameter("fallback_roughness")), 0.38))
                assert(is_equal_approx(float(mat.get_shader_parameter("fallback_metallic")), 0.72))
                assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.0))
                var flame := zone.get_node_or_null("FlameWarning") as MeshInstance3D
                var fire := flame.material_override as StandardMaterial3D
                assert(fire != null and fire.emission_enabled and fire.emission_energy_multiplier > 1.5,
                    "Flame warning must stay emissive StandardMaterial3D")
            assert(vent_count == 5)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        var sample_zone: Node = mech.zones[0]
        var sample: ShaderMaterial
        if biome < 2:
            for child in sample_zone.get_children():
                if child is MeshInstance3D and child.mesh is BoxMesh:
                    sample = child.material_override
                    break
        else:
            sample = (sample_zone.get_node("VentFootprint") as MeshInstance3D).material_override
        assert(sample != null)
        assert(is_equal_approx(float(sample.get_shader_parameter("visual_quality")), 2.0))
        assert(is_equal_approx(float(sample.get_shader_parameter("env_strength")), 0.55))
        assert(is_equal_approx(float(sample.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        assert(is_equal_approx(float(sample.get_shader_parameter("visual_quality")), 0.0))
        assert(is_equal_approx(float(sample.get_shader_parameter("env_strength")), 0.0))
        assert(is_equal_approx(float(sample.get_shader_parameter("detail_strength")), 0.0))

    print("ZONE_MATERIALS_PASS: speed/ice ribbons and vent footprints reuse painted_world, warning rims/flames stay StandardMaterial3D")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_zone_materials_career.cfg"))
    quit(0)
