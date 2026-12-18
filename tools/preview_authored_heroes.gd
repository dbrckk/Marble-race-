extends SceneTree
## Dev preview: renders the three baked Blender hero landmarks side by side
## with the same vertex-colour material the game uses, saving a 1280x720 PNG.
## Run under a display (e.g. Xvfb/llvmpipe wrapper):
##   XDG_DATA_HOME=<tmp> <xrun> <godot> --rendering-driver opengl3 --resolution 1280x720 \
##       --path . --script res://tools/preview_authored_heroes.gd
const PATHS := [
    "res://assets/models/hero_woodworks.res",
    "res://assets/models/hero_glacier.res",
    "res://assets/models/hero_forge.res",
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var we := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#1c222b")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#dfe8ef")
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    we.environment = env
    world.add_child(we)
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-38.0,-32.0,0.0)
    key.light_color = Color("#fff0d6")
    key.light_energy = 1.35
    key.light_specular = 0.6
    world.add_child(key)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-25.0,150.0,0.0)
    fill.light_color = Color("#cfe4f4")
    fill.light_energy = 0.4
    world.add_child(fill)
    for i in range(PATHS.size()):
        var mesh: ArrayMesh = load(PATHS[i])
        assert(mesh != null,"Missing baked hero: %s" % PATHS[i])
        var mat := StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo = true
        mat.vertex_color_is_srgb = true
        mat.roughness = [0.62,0.26,0.39][i]
        mat.metallic = [0.06,0.10,0.62][i]
        var mi := MeshInstance3D.new()
        mi.mesh = mesh
        mi.material_override = mat
        mi.position = Vector3((float(i)-1.0)*3.35,0.4,0.0)
        mi.rotation_degrees = Vector3(0.0,(float(i)-1.0)*-22.0,0.0)
        world.add_child(mi)
    # Floor disc so the monuments sit on something.
    var floor_mesh := CylinderMesh.new()
    floor_mesh.top_radius = 6.0
    floor_mesh.bottom_radius = 6.0
    floor_mesh.height = 0.1
    floor_mesh.radial_segments = 24
    var floor_inst := MeshInstance3D.new()
    floor_inst.mesh = floor_mesh
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color("#2a323d")
    floor_mat.roughness = 0.8
    floor_inst.material_override = floor_mat
    floor_inst.position = Vector3(0.0,-2.95,0.0)
    world.add_child(floor_inst)
    var cam := Camera3D.new()
    cam.fov = 38.0
    world.add_child(cam)
    cam.look_at_from_position(Vector3(0.0,0.2,14.8),Vector3(0.0,-0.1,0.0))
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    var img := root.get_viewport().get_texture().get_image()
    var save_path := "user://hero_preview.png"
    img.save_png(save_path)
    print("HERO_PREVIEW_SAVED ", ProjectSettings.globalize_path(save_path), " ", img.get_size())
    quit(0)
