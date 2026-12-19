extends SceneTree
## Finish flash: a brief golden lens accent on the existing screen pass when
## the player crosses the line, decayed by _update_screen_pulse, never on DNF
## and exactly zero in Economy. No new pass/light/draw call.
const SHADER_PATH := "res://shaders/screen_post.gdshader"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var sh := load(SHADER_PATH) as Shader
    assert(sh != null and sh.code.find("uniform float finish_flash") != -1,
        "The lens pass must declare a finish_flash uniform")
    assert(sh.code.find("finish_flash > 0.0001") != -1,
        "The finish flash must be gated so it costs nothing when zero")

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_finish_flash_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var mat: ShaderMaterial = stage.screen_post_material

    # Balanced: a player finish triggers the flash and it reaches the shader.
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    assert(is_instance_valid(stage.player), "A local player must exist")
    stage.player.finished = true
    stage.player.finish_time = 40.0
    stage.last_result = {"finished": true, "stars": 3}
    stage._end_race()
    assert(stage.finish_flash > 0.9, "A player finish must trigger the lens flash")
    stage._update_screen_pulse(0.05)
    assert(float(mat.get_shader_parameter("finish_flash")) > 0.8,
        "The finish flash value must reach the lens uniform")
    for i in range(24):
        stage._update_screen_pulse(0.1)
    assert(stage.finish_flash <= 0.001, "The finish flash must decay quickly")
    assert(float(mat.get_shader_parameter("finish_flash")) <= 0.001,
        "The decayed flash must be written back to the shader")

    # DNF / eliminated: no flash.
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.finish_flash = 0.0
    stage.finish_flash_applied = 0.0
    stage.player.eliminated = true
    stage._end_race()
    assert(stage.finish_flash <= 0.001, "A DNF must not trigger the finish flash")

    # A new race resets any residual flash.
    stage.finish_flash = 0.75
    stage.finish_flash_applied = 0.75
    mat.set_shader_parameter("finish_flash", 0.75)
    stage.start_race("Grip Tape")
    assert(stage.finish_flash == 0.0 and stage.finish_flash_applied == 0.0,
        "Starting a new race must reset the flash state")
    assert(is_equal_approx(float(mat.get_shader_parameter("finish_flash")), 0.0))

    # Economy: post pass hidden and uniform zeroed even if it was mid-flash.
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    stage.finish_flash = 0.8
    stage.finish_flash_applied = 0.8
    mat.set_shader_parameter("finish_flash", 0.8)
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(not stage.screen_post_rect.visible, "Economy must keep the lens pass off")
    assert(stage.finish_flash == 0.0 and stage.finish_flash_applied == 0.0)
    assert(is_equal_approx(float(mat.get_shader_parameter("finish_flash")), 0.0))

    print("FINISH_FLASH_PASS: golden finish lens flash triggers on player finish, decays, never fires on DNF and is zero in Economy")
    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_finish_flash_career.cfg"))
    quit(0)
