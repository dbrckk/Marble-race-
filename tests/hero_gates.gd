extends SceneTree
## Hero start/finish material pass: StartTowers and FinishLine reuse the
## existing painted_world shader via _world_prop_mat("gate"/"finish"), with
## the exact old roughness/metallic in Economy; signal lamps stay unshaded.
const PROP_SHADER := "res://shaders/painted_world.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_hero_gates_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)

    for biome in range(3):
        assert(stage.set_track(biome), "Track %d must be reachable" % biome)
        stage.graphics_setting = 1
        stage.graphics_quality = 1
        stage._apply_graphics_quality()

        var gate: Node3D = stage.start_gate
        var towers: MeshInstance3D = gate.get_node("StartTowers") as MeshInstance3D
        var lamps: MultiMeshInstance3D = gate.get_node("SignalLamps") as MultiMeshInstance3D
        var finish: MeshInstance3D = stage.board.get_node("FinishLine") as MeshInstance3D
        var gate_mat: ShaderMaterial = stage._world_prop_mat("gate")
        var finish_mat: ShaderMaterial = stage._world_prop_mat("finish")

        assert(gate.get_child_count() == 2 and towers.mesh.get_surface_count() == 1)
        assert(lamps.multimesh.instance_count == 6 and lamps.multimesh.use_colors)
        assert(towers.material_override == gate_mat,
            "Start towers must use the shared gate material")
        assert(finish.material_override == finish_mat,
            "Finish line must use the shared finish material")
        assert(gate_mat.shader.resource_path == PROP_SHADER)
        assert(finish_mat.shader.resource_path == PROP_SHADER)
        assert(is_equal_approx(float(gate_mat.get_shader_parameter("fallback_roughness")), 0.46))
        assert(is_equal_approx(float(gate_mat.get_shader_parameter("fallback_metallic")), 0.22))
        assert(is_equal_approx(float(finish_mat.get_shader_parameter("fallback_roughness")), 0.48))
        assert(is_equal_approx(float(finish_mat.get_shader_parameter("fallback_metallic")), 0.19))
        for mat in [gate_mat, finish_mat]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 1.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.34))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.45))
            assert(is_equal_approx(float(mat.get_shader_parameter("emission_energy")), 0.0))

        var lamp_mat: StandardMaterial3D = lamps.material_override as StandardMaterial3D
        assert(lamp_mat != null and lamp_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
            "Signal lamps must keep their unshaded material")
        assert(lamp_mat.vertex_color_use_as_albedo and lamp_mat.vertex_color_is_srgb)

        stage.graphics_setting = 2
        stage.graphics_quality = 2
        stage._apply_graphics_quality()
        for mat in [gate_mat, finish_mat]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 2.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.55))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.70))

        stage.graphics_setting = 0
        stage.graphics_quality = 0
        stage._apply_graphics_quality()
        for mat in [gate_mat, finish_mat]:
            assert(is_equal_approx(float(mat.get_shader_parameter("visual_quality")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("env_strength")), 0.0))
            assert(is_equal_approx(float(mat.get_shader_parameter("detail_strength")), 0.0))

    print("HERO_GATES_PASS: start towers and finish line reuse painted_world with exact Economy fallback, lamps unchanged")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_hero_gates_career.cfg"))
    quit(0)
