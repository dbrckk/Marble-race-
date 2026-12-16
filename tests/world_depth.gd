extends SceneTree
## Distinct 3D world depth on nine real playable layouts. All new terrain
## silhouettes and ambient accents stay off the physical road and bypass,
## use bounded, collision-free GPU batches, and obey Android quality modes.
const WORLDS = preload("res://scripts/track_universes.gd")
const BYPASS = preload("res://scripts/shortcut_route.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_world_depth.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var checked := 0
    for biome in range(3):
        stage.return_to_menu()
        assert(stage.set_track(biome))
        for layout in range(3):
            stage.race_variation = layout
            stage.start_race("Grip Tape")
            assert(stage.built_variation == layout and stage.racers.size() == stage.MARBLE_COUNT)
            var name: String = "World_%s" % (
                WORLDS.THEMES[biome].replace(" ","_"))
            var world: Node3D = stage.board.get_node(name) as Node3D
            var route: Node3D = stage.shortcut_route
            for z in [-52.0,-70.0,-86.0,-100.0]:
                var center: Vector3 = route.point_at(z)
                var side: float = route.side
                var offset: float = WORLDS.bridge_safe_prop_x(route,center.x,z,side,0.90)
                for edge_z in [z-0.90,z,z+0.90]:
                    var deck: Vector3 = route.point_at(edge_z)
                    assert((offset-deck.x)*side >= BYPASS.WIDTH*0.5+1.60)
                assert(WORLDS.bridge_safe_prop_x(route,center.x,z,-side,0.90) == center.x)
            assert(world.get_child_count() == 8,
                "The biome, four depth layers and trackside beacons use eight GPU batches")
            assert(world.depth_ridges.multimesh.instance_count == 12)
            assert(world.near_forms.multimesh.instance_count == 36)
            var foreground: ArrayMesh = world.near_forms.multimesh.mesh
            assert(foreground == WORLDS.foreground_mesh(biome) and foreground.get_surface_count() == 1)
            var painted: Array = foreground.surface_get_arrays(0)
            var vertices: PackedVector3Array = painted[Mesh.ARRAY_VERTEX]
            var colors: PackedColorArray = painted[Mesh.ARRAY_COLOR]
            assert(vertices.size() > 100 and vertices.size() < 1300)
            assert(colors.size() == vertices.size())
            var palette: Dictionary = {}
            for tint in colors:
                palette[tint] = true
            assert(palette.size() >= 5)
            for vertex in vertices:
                assert(vertex.is_finite() and Vector2(vertex.x,vertex.z).length() <= [1.15,0.87,0.92][biome]+0.001)
                assert(absf(vertex.y) <= [1.90,2.60,2.55][biome]+0.001)
            assert(world.near_forms.material_override.vertex_color_use_as_albedo)
            assert(world.near_forms.material_override.vertex_color_is_srgb)
            assert(world.accent_lights.multimesh.instance_count == 36)
            assert(world.distant_positions.size() == 12)
            assert(world.near_positions.size() == 36)
            assert(world.glow_positions.size() == 36)
            assert(world.signature_landmarks.multimesh.instance_count == 12)
            assert(world.landmark_positions.size() == 12)
            assert(is_instance_valid(world.course_beacons))
            assert(world.course_beacons.multimesh.instance_count == 36,
                "Both track edges need 18 speed reference markers")
            for child in world.get_children():
                assert(child is MultiMeshInstance3D and
                    child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                    "The extra world atmosphere may not create any physics or shadow passes")
            for point in world.distant_positions:
                var p: Vector3 = point
                assert(p.is_finite() and
                    absf(p.x-stage.track_center_at(p.z)) >= WORLDS.FAR_SHOULDER-0.01,
                    "Landscape silhouettes must remain safely outside the entire race")
            for point in world.near_positions:
                var p: Vector3 = point
                assert(p.is_finite() and
                    absf(p.x-stage.track_center_at(p.z)) >= WORLDS.NEAR_SHOULDER-0.01)
                assert(absf(p.x-stage.shortcut_route.point_at(p.z).x) > (
                    BYPASS.WIDTH*0.5+2.0),
                    "Middle-distance structures cannot obstruct the true raised bypass")
            for point in world.glow_positions:
                var p: Vector3 = point
                assert(p.is_finite() and
                    absf(p.x-stage.track_center_at(p.z)) >= WORLDS.GLOW_SHOULDER-0.01)
            for point in world.landmark_positions:
                var p: Vector3 = point
                assert(p.is_finite() and
                    absf(p.x-stage.track_center_at(p.z)) >= 23.99,
                    "Distinctive skyline anchors must remain outside the race road")
                assert(absf(p.x-stage.shortcut_route.point_at(p.z).x) > (
                    BYPASS.WIDTH*0.5+3.0),
                    "Skyline landmarks must never overlap the elevated route")
            var road_material: ShaderMaterial = stage._wood_mat(stage._themed_wood(stage.WOOD_COLORS[0]),true)
            var room_material: ShaderMaterial = stage._wood_mat(Color("#604535"))
            var lacquer: ShaderMaterial = stage._lacquer(Color("#b17a57"))
            assert(int(lacquer.get_shader_parameter("surface_style")) == biome)
            assert(lacquer.get_shader_parameter("micro_texture") != null)
            assert(road_material != room_material)
            assert(int(road_material.get_shader_parameter("surface_finish")) == biome)
            assert(int(room_material.get_shader_parameter("surface_finish")) == 0)
            if biome > 0:
                var tile: Texture2D = road_material.get_shader_parameter("road_surface")
                assert(is_instance_valid(tile) and tile.get_size() == Vector2(256,256))
                assert(tile.resource_path.ends_with(["","glacier_frost.png","forge_brush.png"][biome]))
                assert(room_material.get_shader_parameter("road_surface") == null,
                    "The showroom's real timber must not acquire the road's finish")
            for quality in range(3):
                stage.set_graphics_quality(quality)
                assert(is_equal_approx(float(road_material.get_shader_parameter("visual_quality")),float(quality)))
                assert(is_equal_approx(float(room_material.get_shader_parameter("visual_quality")),float(quality)))
                assert(int(lacquer.get_shader_parameter("surface_style")) == biome)
                assert(is_equal_approx(float(lacquer.get_shader_parameter("visual_quality")),float(quality)))
                assert(stage.primary_light.light_color == [Color("#ffecd5"),Color("#e2f4ff"),Color("#ffe0c5")][biome])
                assert(stage.world_environment.ambient_light_color == [Color("#e0e6d9"),Color("#d7eaff"),Color("#dfdce4")][biome])
                assert(world.near_forms.visible,
                    "Economy mode must preserve the world silhouette")
                assert(world.depth_ridges.visible == (quality >= 1))
                assert(world.signature_landmarks.visible == (quality >= 1))
                assert(world.course_beacons.visible == (quality >= 1),
                    "Speed reference beacons belong to Balanced and Ultra")
                assert(world.accent_lights.visible == (quality >= 2),
                    "Small luminous props belong only in the ultrahigh Android tier")
                assert(stage.racers.size() == stage.MARBLE_COUNT,
                    "Graphical LOD can never change the number of physical racers")
            stage.set_graphics_quality(1)
            stage.return_to_menu()
            checked += 1
    assert(checked == 9)
    stage.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://qa_world_depth.cfg"))
    print("WORLD_DEPTH_PASS: nine 3D biomes/layouts, four depth batches plus speed beacons, eight total GPU batches, zero physics and safe quality LOD")
    quit(0)
