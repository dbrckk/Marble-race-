extends SceneTree
## Native render-submission benchmark. This is intentionally not an FPS test.
## Use a clean Godot user profile and the same renderer/build/window on both runs.
## MR_OUT selects a writable screenshot directory; MR_QUALITY must be 0, 1 or 2.
var game
var out: String
var failed := false
func _initialize() -> void:
    call_deferred("_capture")
func check(ok: bool, why: String) -> void:
    if not ok:
        failed = true
        printerr("CHECK ", why)
func _capture() -> void:
    out = OS.get_environment("MR_OUT")
    var raw_quality := OS.get_environment("MR_QUALITY")
    if out.is_empty() or not out.is_absolute_path() or not raw_quality in ["0","1","2"]:
        printerr("Use absolute MR_OUT and MR_QUALITY=0 (Economy), 1 (Balanced) or 2 (Ultra)")
        quit(2)
        return
    # A benchmark changes video settings and exercises a new career. Never
    # run it against the player's ordinary Godot user directory.
    if not OS.has_feature("linux") or (
        OS.get_environment("XDG_DATA_HOME").simplify_path() != out.path_join("data").simplify_path() or
        OS.get_environment("XDG_CONFIG_HOME").simplify_path() != out.path_join("config").simplify_path()):
        printerr("Use Linux with isolated XDG_DATA_HOME=MR_OUT/data and XDG_CONFIG_HOME=MR_OUT/config")
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        printerr("Cannot create screenshot directory")
        quit(2)
        return
    var quality := int(raw_quality)
    if DisplayServer.get_name() == "headless":
        printerr("Requires a real Godot viewport; --headless is unsupported")
        quit(2)
        return
    game=load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    game.career.unlocked=3
    for biome in range(3):
        game.return_to_menu()
        check(game.set_track(biome),"track")
        game.race_variation=0
        game.set_graphics_quality(quality)
        game.ui.menu_quick_race.pressed.emit()
        await process_frame
        check(game.racers.size()==30,"30 rigid bodies")
        # Suppress only nondeterministic decorative particles symmetrically for image parity.
        for typename in ["GPUParticles3D","CPUParticles3D"]:
            for n in game.find_children("*",typename,true,false):
                n.visible=false
        game.countdown=.62
        game._process(1.0/60)
        await capture_frame(biome,"grid")
        game.countdown=.008
        game._process(1.0/60)
        check(game.race_state=="RACING" and not game.player.freeze,"real GO")
        # Measure identical camera coverage, not player-path or simulated physics speed.
        for racer in game.racers:
            racer.freeze = true
        for row in [["chase",-38.0,false],["bridge",-80.0,true],["return",-104.0,false],["late",-154.0,false]]:
            for i in range(game.racers.size()):
                var racer = game.racers[i]
                var rank := i if racer != game.player else 0
                var z: float = row[1] + (float(rank/5)*1.46 if racer != game.player else 0.0)
                var x: float = game.track_center_at(z)
                if racer != game.player:
                    x += (float(rank%5)-2.0)*1.53
                var pos := Vector3(x,game.height_at(z)+.39,z)
                if racer == game.player and row[2]:
                    pos = game.shortcut_route.point_at(z)+Vector3.UP*.43
                racer.global_position = pos
                racer.linear_velocity=Vector3(0,0,-23.0)
            game.race_time=11.0
            game._update_camera(1.0/60,true)
            await capture_frame(biome,row[0])
    quit(1 if failed else 0)

func capture_frame(biome: int, label: String) -> void:
    var columns: Array = []
    for frame in range(8):
        await process_frame
        await RenderingServer.frame_post_draw
        var mat: Array = []
        for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_TYPE_CANVAS]:
            var sample: Array = []
            for info in [Viewport.RENDER_INFO_OBJECTS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME]:
                sample.append(root.get_render_info(pass_type,info))
            mat.append(sample)
        if frame>=4:
            columns.append(mat)
    var path := "%s/%d-%s.png" % [out,biome,label]
    check(root.get_texture().get_image().save_png(path)==OK,"save "+path)
    print("MR_PERF ",JSON.stringify({"biome":biome,"pose":label,"camera":str(game.camera.global_transform),"fov":game.camera.fov,"count":game.racers.size(),"player":str(game.player.position),"draws":columns}))
