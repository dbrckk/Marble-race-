extends SceneTree

# Run with Godot 4.5.1 Compatibility and a real 960×540 viewport.
# See assets/licenses/ASSET-SOURCES.md for the offline image-build command.
var output := OS.get_environment("MR_CAPTURES")
func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if not args.is_empty():
        output = args[0]
    if output.is_empty() or not output.is_absolute_path() or not DirAccess.dir_exists_absolute(output):
        push_error("Provide an existing absolute output folder after --.")
        quit(2)
        return
    call_deferred("_capture")

func save_image(name: String) -> void:
    for frame in range(3):
        await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    assert(image.get_width() == 960 and image.get_height() == 540)
    assert(image.save_png(output.path_join(name+".png")) == OK)

func shot(g: Node3D, at: Vector3, focus: Vector3, lens: float, name: String) -> void:
    g.camera.global_position = at
    g.camera.look_at(focus)
    g.camera.fov = lens
    g._update_roof_visibility()
    g._update_showroom_lamps(at.z-4.0)
    await save_image(name)

func _capture() -> void:
    var g = load("res://scenes/main.tscn").instantiate()
    root.add_child(g)
    await process_frame
    g.set_process(false)
    g.set_physics_process(false)
    g.career.save_path = "user://circuit_gallery_capture.cfg"
    g.career.unlocked = 3
    for theme in range(3):
        g.return_to_menu()
        assert(g.set_track(theme))
        g.race_variation = 0
        g.start_race("Grip Tape")
        g.set_graphics_quality(2)
        g.ui._hide_all()
        assert(g.selected_track == theme and g.racers.size() == 30)
        match theme:
            0:
                await shot(g,Vector3(-3.85,g.height_at(16.0)+5.10,16.0),
                    Vector3(-0.2,g.height_at(-9.0)+1.4,-9.0),60.0,"wood-grid")
            1:
                g.rival_render.clear()
                g.player.mesh.hide()
                var p: Vector3 = g.shortcut_route.point_at(-56.0)
                var q: Vector3 = g.shortcut_route.point_at(-76.0)
                await shot(g,p+Vector3(-float(g.shortcut_route.side)*3.6,4.0,5.0),
                    q+Vector3(-float(g.shortcut_route.side)*2.1,0.65,0),57.0,"ice-bridge")
            2:
                g.rival_render.clear()
                g.player.mesh.hide()
                await shot(g,Vector3(1.95,g.height_at(-174.0)+4.5,-174.0),
                    Vector3(0.1,g.height_at(-193.0)+2.05,-193.0),63.0,"forge-finish")
    print("CIRCUIT_PHOTO_CAPTURE_PASS: three actual circuits rendered at 960x540")
    quit()
