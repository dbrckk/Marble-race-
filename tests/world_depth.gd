extends SceneTree
## Distinct 3D world depth on nine real playable layouts. All new terrain
## silhouettes and ambient accents stay off the physical road and bypass,
## use bounded, collision-free GPU batches, and obey Android quality modes.
const WORLDS = preload("res://scripts/track_universes.gd")
const STUDIO_WALLS := preload("res://scripts/showroom_wall_batches.gd")
const BYPASS = preload("res://scripts/shortcut_route.gd")
const STUDIO = preload("res://scripts/showroom_art.gd")
const ROOMS = preload("res://scripts/marble_reflections.gd")
const TURBO_ART = preload("res://scripts/boost_halo_art.gd")
const PEG_ART = preload("res://scripts/peg_art.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_world_depth.cfg"
    stage.career.unlocked = 3
    stage.set_graphics_quality(1)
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
            var wall_root: Node3D = stage.board.get_node("ShowroomWallBatches")
            assert(wall_root.get_child_count() == 6)
            assert(wall_root.find_children("*","CollisionObject3D",true,false).is_empty())
            for bucket in range(wall_root.get_child_count()):
                var cluster := wall_root.get_child(bucket) as MultiMeshInstance3D
                assert(cluster != null and cluster.multimesh.instance_count == 6)
                assert(cluster.multimesh.mesh == STUDIO_WALLS.mesh_for(stage.SEGMENT_LENGTH))
                assert(cluster.material_override == stage.showroom_wall_material and
                    cluster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
                if DisplayServer.get_name() != "headless":
                    for slot in range(6):
                        var module: int = bucket*3+slot/2
                        var at := cluster.multimesh.get_instance_transform(slot)
                        var z: float = 8.0-float(module)*stage.SEGMENT_LENGTH
                        var expected := Vector3(-17.0 if slot%2 == 0 else 17.0,
                            stage.height_at(z)+4.5,z)
                        assert(at.origin.is_equal_approx(expected) and at.basis.is_equal_approx(Basis.IDENTITY))

            var arches: MultiMeshInstance3D = route.get_node("BypassPrecisionPortalArches")
            var arch_vertices: PackedVector3Array = arches.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            for z in BYPASS.BRIDGE_POST_Z:
                var gate: Vector3 = route.point_at(z)
                for local in arch_vertices:
                    var p: Vector3 = gate+local
                    assert(absf(p.x-stage.track_center_at(p.z)) >= stage.FINISH_HALF_WIDTH+0.35,
                        "Each portal must stay clear of the main course on all nine layouts")
            for z in [-52.0,-70.0,-86.0,-100.0]:
                var center: Vector3 = route.point_at(z)
                var side: float = route.side
                var offset: float = WORLDS.bridge_safe_prop_x(route,center.x,z,side,0.90)
                for edge_z in [z-0.90,z,z+0.90]:
                    var deck: Vector3 = route.point_at(edge_z)
                    assert((offset-deck.x)*side >= BYPASS.WIDTH*0.5+1.60)
                assert(WORLDS.bridge_safe_prop_x(route,center.x,z,-side,0.90) == center.x)
            assert(world.get_child_count() == 9,
                "The familiar eight batches may add only one sculpted landmark")
            var scenic: MultiMeshInstance3D = world.get_node("SignatureScenery")
            assert(scenic == world.scenic and scenic.multimesh.instance_count == 1)
            assert(scenic.get_child_count() == 0 and world.scenic_cleared.size() == 5)
            assert(world.scenic_side == -float(route.side))
            var sculpt: ArrayMesh = scenic.multimesh.mesh
            assert(sculpt.get_surface_count() == 1)
            var sculpt_data: Array = sculpt.surface_get_arrays(0)
            assert(sculpt_data[Mesh.ARRAY_INDEX].size() <= 1800*3)
            assert(sculpt_data[Mesh.ARRAY_COLOR].size() == sculpt_data[Mesh.ARRAY_VERTEX].size())
            var scenic_origin: Vector3 = world.scenic_pose.origin
            assert(is_equal_approx(scenic_origin.y,stage.height_at(scenic_origin.z)-WORLDS.SCENIC_SEAT))
            for vertex: Vector3 in sculpt_data[Mesh.ARRAY_VERTEX]:
                var spot: Vector3 = world.scenic_pose*vertex
                assert((spot.x-stage.track_center_at(spot.z))*world.scenic_side >
                    stage.FINISH_HALF_WIDTH+0.65,"Featured scene must not narrow the main road")
                assert(absf(spot.x)<16.35 and spot.y<stage.height_at(spot.z)+6.0,
                    "Featured scene must remain inside the showroom")

            var chamber: MeshInstance3D = stage.board.get_node("MidcourseChamber")
            assert(chamber.mesh.get_surface_count() == 1 and chamber.get_child_count() == 0)
            assert(chamber.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            assert(stage.midcourse_reliefs.size() == 4)
            assert(Vector2(chamber.position.x,chamber.position.z) == Vector2(0,-71))
            var room_data: Array = chamber.mesh.surface_get_arrays(0)
            var room_vertices: PackedVector3Array = room_data[Mesh.ARRAY_VERTEX]
            var room_faces: PackedInt32Array = room_data[Mesh.ARRAY_INDEX]
            assert(room_data[Mesh.ARRAY_COLOR].size() == room_vertices.size())
            assert(room_faces.size() >= 3*240 and room_faces.size() <= 3*4800)
            var room_bounds := chamber.mesh.get_aabb()
            assert(room_bounds.size.z > 28.0 and room_bounds.size.x > 25.0)
            for vertex: Vector3 in room_vertices:
                var spot: Vector3 = chamber.position+vertex
                assert(vertex.is_finite() and absf(spot.x) < 16.35 and spot.z >= -91.0 and spot.z <= -51.0)
                assert(spot.y < 13.55,"Architecture must fit beneath the original roof")
                if absf(spot.x-stage.track_center_at(spot.z)) < stage.FINISH_HALF_WIDTH+0.65:
                    assert(spot.y > stage.height_at(spot.z)+5.6,"Keep the full central sightline open")
                if absf(spot.x-route.point_at(spot.z).x) < BYPASS.WIDTH*0.5+0.42:
                    assert(spot.y > route.point_at(spot.z).y+3.1,"Keep the lifted bypass open")
            var shoulder_layers := ["RollingSideTerrain","SignatureWorldSpires",
                "WorldAccentForms","BiomesDepthLandscape_12"]
            var shoulder_counts := [36,36,36,12]
            var shoulder_radii := [1.0,1.0,0.84,1.0]
            var shoulder_height := [1.0,3.8,1.23,1.0]
            var shoulder_vertices := [228,648,180,228]
            for layer in range(4):
                var node: MultiMeshInstance3D = world.get_node(shoulder_layers[layer])
                assert(node.multimesh.instance_count == shoulder_counts[layer])
                var asset: ArrayMesh = node.multimesh.mesh
                assert(asset == WORLDS.shoulder_mesh(biome,layer) and asset.get_surface_count() == 1)
                var material: StandardMaterial3D = asset.surface_get_material(0)
                assert(material.vertex_color_use_as_albedo and material.vertex_color_is_srgb)
                assert(not material.emission_enabled)
                var geometry := asset.surface_get_arrays(0)
                var points: PackedVector3Array = geometry[Mesh.ARRAY_VERTEX]
                var paint: PackedColorArray = geometry[Mesh.ARRAY_COLOR]
                assert(points.size() > 0 and points.size() <= shoulder_vertices[layer])
                assert(points.size() == paint.size())
                for point in points:
                    assert(point.is_finite())
                    assert(Vector2(point.x,point.z).length() <= shoulder_radii[layer]+0.001)
                    assert(absf(point.y) <= shoulder_height[layer]+0.001)
                # Godot headless does not retain instance transforms.
                if DisplayServer.get_name() != "headless":
                    for k in range(node.multimesh.instance_count):
                        var place: Transform3D = node.multimesh.get_instance_transform(k)
                        for point in points:
                            var p: Vector3 = place*point
                            assert(absf(p.x-stage.track_center_at(p.z)) >= stage.FINISH_HALF_WIDTH+0.35,
                                "Roadside meshes may not obscure the race lane")
                            if (p.z > BYPASS.EXIT_Z and p.z < BYPASS.ENTRY_Z and
                                signf(p.x-stage.track_center_at(p.z)) == route.side):
                                assert((p.x-route.point_at(p.z).x)*route.side >= BYPASS.WIDTH*0.5+0.35)
            assert(world.depth_ridges.multimesh.instance_count == 12)
            assert(world.near_forms.multimesh.instance_count == 36)
            var foreground: ArrayMesh = world.near_forms.multimesh.mesh
            assert(foreground == WORLDS.palisade_mesh(biome) and foreground.get_surface_count() == 1)
            assert(foreground != WORLDS.foreground_mesh(biome),
                "Balanced must not silently fall back to the legacy silhouette")
            var painted: Array = foreground.surface_get_arrays(0)
            var vertices: PackedVector3Array = painted[Mesh.ARRAY_VERTEX]
            var colors: PackedColorArray = painted[Mesh.ARRAY_COLOR]
            assert(vertices.size() > 100 and vertices.size() < 1300)
            assert(colors.size() == vertices.size())
            assert(is_equal_approx(foreground.get_aabb().position.y,[-1.90,-2.60,-2.55][biome]),
                "The sculpted feet must sit on the same showroom footing")
            var indice: PackedInt32Array = painted[Mesh.ARRAY_INDEX]
            assert(indice.size()>0 and indice.size()<=2700)
            var placements: Array[Transform3D] = []
            var tints: Array[Color] = []
            var palette: Dictionary = {}
            for tint in colors:
                palette[tint] = true
            assert(palette.size() >= 5)
            for vertex in vertices:
                assert(vertex.is_finite() and Vector2(vertex.x,vertex.z).length() <= [1.15,0.87,0.92][biome]+0.001)
                assert(absf(vertex.y) <= [1.90,2.60,2.55][biome]+0.001)
            if DisplayServer.get_name() != "headless":
                for slot in world.near_forms.multimesh.instance_count:
                    var pose: Transform3D = world.near_forms.multimesh.get_instance_transform(slot)
                    placements.append(pose)
                    tints.append(world.near_forms.multimesh.get_instance_color(slot))
                    for vertex in vertices:
                        var p: Vector3 = pose*vertex
                        assert(absf(p.x-stage.track_center_at(p.z)) >= stage.FINISH_HALF_WIDTH+0.35)
                        if (p.z > BYPASS.EXIT_Z and p.z < BYPASS.ENTRY_Z and
                                signf(p.x-stage.track_center_at(p.z)) == route.side):
                            assert((p.x-route.point_at(p.z).x)*route.side >= BYPASS.WIDTH*0.5+0.35)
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
            var ceiling: ShaderMaterial = stage.showroom_roof.material_override
            assert(ceiling.shader.resource_path.ends_with("showroom_ceiling.gdshader"),
                "Ceiling details must use the existing roof surface")
            assert(ceiling.get_shader_parameter("main_color") ==
                [Color("#3b3830"),Color("#304761"),Color("#352b32")][biome])
            if biome > 0:
                var tile: Texture2D = road_material.get_shader_parameter("road_surface")
                assert(is_instance_valid(tile) and tile.get_size() == Vector2(256,256))
                assert(tile.resource_path.ends_with(["","glacier_frost.png","forge_brush.png"][biome]))
                assert(room_material.get_shader_parameter("road_surface") == null,
                    "The showroom's real timber must not acquire the road's finish")
            assert(stage.workshop_lamps.size() == stage.SHOWROOM_PENDANT_COUNT)
            assert(stage.hanging_fixtures.get_child_count() == stage.SHOWROOM_PENDANT_COUNT)
            var roof_stations: Vector3 = ceiling.get_shader_parameter("fixture_layout")
            assert(roof_stations == Vector3(
                stage.SHOWROOM_PENDANT_FIRST-stage.SHOWROOM_ROOF_CENTER_Z,
                stage.SHOWROOM_PENDANT_STEP,stage.SHOWROOM_PENDANT_COUNT-1))
            var old_fixture: Mesh = STUDIO.kit(biome)["lamp"]
            var authored_fixture: Mesh = STUDIO.detailed_lamp(biome)
            assert(authored_fixture != old_fixture and authored_fixture.get_surface_count() == 1)
            assert(is_equal_approx(authored_fixture.get_aabb().size.x,33.0))
            for i in stage.workshop_lamps.size():
                var site: OmniLight3D = stage.workshop_lamps[i]
                assert(is_equal_approx(site.position.z,stage.SHOWROOM_PENDANT_FIRST-
                    float(i)*stage.SHOWROOM_PENDANT_STEP))
                assert(is_equal_approx(site.position.y,stage.height_at(site.position.z)+10.5))
                assert(is_zero_approx(site.position.x) and not site.shadow_enabled)
            var haze: MultiMeshInstance3D = stage.pendant_atmosphere
            assert(haze == stage.board.get_node("PendantAtmosphere"))
            assert(haze.multimesh.mesh is QuadMesh and haze.multimesh.instance_count == 8)
            assert(haze.get_child_count() == 0 and haze.cast_shadow ==
                GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            var haze_mask: Texture2D = haze.paint.get_shader_parameter("beam_mask")
            var mist := haze_mask.get_image()
            assert(mist.get_size() == Vector2i(256,256) and mist.has_mipmaps())
            assert(is_zero_approx(mist.get_pixel(0,0).r) and is_zero_approx(mist.get_pixel(255,255).r))
            for i in haze.origins.size():
                var position: Vector3 = haze.origins[i]
                var lamp: OmniLight3D = stage.workshop_lamps[i]
                assert(position.is_equal_approx(lamp.position-Vector3.UP*(haze.LENS_DROP+haze.SPAN.y*0.5)))
                assert(position.y-haze.SPAN.y*0.5 > stage.height_at(position.z)+5.0)
                assert(haze.custom_aabb.has_point(position+Vector3(4.39,2.59,4.39)))
                assert(haze.custom_aabb.has_point(position-Vector3(4.39,2.59,4.39)))
            var post_art := stage.obstacle_finish.get_node("PostTooling") as MultiMeshInstance3D
            var cap_art := stage.obstacle_finish.get_node("PostCrownInlays") as MultiMeshInstance3D
            var opening: MeshInstance3D = stage.opening_obstacle_art
            var finale: MeshInstance3D = stage.final_obstacle_art
            var finish := stage.board.get_node("FinishLine") as MeshInstance3D
            var premium_finish: Mesh = finish.mesh
            var backdrop := stage.board.get_node("FinishBackdrop") as MeshInstance3D
            var backdrop_finish := backdrop.material_override as ShaderMaterial
            var signs: Array[Vector3] = []
            for label: Label3D in finish.get_children():
                signs.append(label.position)
            assert(premium_finish.resource_name.begins_with("FinishShowcase"))
            assert(signs.size() == 2 and premium_finish.get_surface_count() == 1)
            var opening_gaps: Array = opening.entry_gaps.duplicate()
            var opening_footprints: Array = opening.danger_footprints.duplicate()
            var end_guides: Array = finale.passing_marks.duplicate() if is_instance_valid(finale) else []
            var post_poses: Array[Transform3D] = []
            var post_tints: Array[Color] = []
            if DisplayServer.get_name() != "headless":
                for slot in post_art.multimesh.instance_count:
                    post_poses.append(post_art.multimesh.get_instance_transform(slot))
                    post_tints.append(post_art.multimesh.get_instance_color(slot))
            for quality in range(3):
                stage.set_graphics_quality(quality)
                assert(scenic.visible == (quality > 0))
                for batch: MultiMeshInstance3D in world.scenic_cleared:
                    var count := batch.multimesh.instance_count
                    var preserved: int = world.scenic_cleared[batch]
                    assert(preserved < count and preserved >= count-3)
                    assert(batch.multimesh.visible_instance_count == (preserved if quality > 0 else count))
                var previous_eye: Vector3 = stage.camera.global_position
                stage.camera.global_position = Vector3(0,stage.height_at(8.0)+11.0,8.0)
                stage._update_roof_visibility()
                assert(not haze.visible and not stage.hanging_fixtures.visible)
                assert(not chamber.visible,"Cut away architecture with the elevated camera")
                for relief in stage.midcourse_reliefs:
                    assert(relief.visible == (quality == 0))
                stage.camera.global_position = Vector3(0,stage.height_at(8.0)+5.0,8.0)
                stage._update_roof_visibility()
                assert(haze.visible == (quality > 0) and stage.hanging_fixtures.visible)
                assert(chamber.visible == (quality > 0))
                assert(stage.showroom_wall_material.get_shader_parameter("chamber_frame").x == -91.0)
                if quality > 0:
                    assert(float(haze.paint.get_shader_parameter("range_far")) <= 85.0)
                stage.camera.global_position = previous_eye
                stage._update_roof_visibility()
                assert(opening.entry_gaps == opening_gaps and opening.danger_footprints == opening_footprints)
                if is_instance_valid(finale):
                    assert(finale.passing_marks == end_guides)
                if opening.peg_count > 0:
                    assert(opening.mesh.resource_name.begins_with("AuthoredPegModule") == (quality > 0))
                assert(post_art.multimesh.instance_count == cap_art.multimesh.instance_count)
                assert(stage.obstacle_finish.visible == (quality > 0))
                assert(backdrop_finish.get_shader_parameter("gallery_detail") == (quality > 0))
                assert(finish.mesh == premium_finish if quality > 0 else finish.mesh != premium_finish)
                assert(finish.mesh.get_surface_count() == 1 and
                    finish.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
                assert(finish.find_children("*","CollisionObject3D",true,false).is_empty())
                assert(is_equal_approx(finish.position.z,stage.FINISH_Z) and
                    finish.position.is_equal_approx(stage.finish_origin))
                assert(_valid_timing_apron(finish.mesh.get_faces(),biome,quality > 0),
                    "Timing paint must preserve the flush checker seam, lane width and triangle budget")
                for i in signs.size():
                    assert((finish.get_child(i) as Label3D).position == signs[i])
                if quality > 0:
                    assert(post_art.multimesh.mesh == PEG_ART.piece(biome,0))
                    assert(cap_art.multimesh.mesh == PEG_ART.piece(biome,1))
                for slot in post_poses.size():
                    assert(post_art.multimesh.get_instance_transform(slot).is_equal_approx(post_poses[slot]))
                    assert(post_art.multimesh.get_instance_color(slot).is_equal_approx(post_tints[slot]))
                assert(not room_material.get_shader_parameter("has_race_edge"))
                assert(road_material.get_shader_parameter("has_race_edge") == (quality > 0),
                    "The authored keyline never runs on Economy or showroom wood")
                if quality > 0:
                    var inlay: Texture2D = road_material.get_shader_parameter("race_edge_map")
                    assert(inlay.resource_path == stage.ROAD_EDGE_MAPS[biome])
                    var filtered := inlay.get_image()
                    assert(filtered.has_mipmaps() and filtered.get_size() == Vector2i(256,64))
                    for px in range(64):
                        assert(filtered.get_pixel(0,px) == filtered.get_pixel(255,px),
                            "The Cycles tile must close at every road-edge row")
                    assert(filtered.get_pixel(96,40).g > 0.53 and
                        filtered.get_pixel(96,0).g < 0.01 and filtered.get_pixel(96,63).g < 0.01)
                    var centers: PackedFloat32Array = road_material.get_shader_parameter("race_edge_centers")
                    var protection: Vector4 = road_material.get_shader_parameter("race_edge_protection")
                    assert(centers.size() == stage.SEGMENTS)
                    assert(protection == Vector4(float(route.side),route.ENTRY_PORTAL_Z,route.EXIT_Z,stage.FINISH_Z))
                    for module in range(centers.size()):
                        assert(is_equal_approx(centers[module],stage.track_center_at(8.0-module*12.0)))
                        if module > 0:
                            var drift := absf(centers[module]-centers[module-1])
                            assert(drift*0.5+5.764 < stage.FINISH_HALF_WIDTH,
                                "The broad keyline center spans real track seams without drawing outside the deck")
                assert(not room_material.get_shader_parameter("has_pendant_projection"))
                assert(road_material.get_shader_parameter("has_pendant_projection") == (quality > 0))
                var halo: MeshInstance3D = stage.player.boost_ring
                assert(not halo.visible and halo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
                assert(halo.get_child_count() == 0)
                if quality == 0:
                    assert(halo.mesh is TorusMesh and halo.material_override is StandardMaterial3D)
                else:
                    assert(halo.mesh == TURBO_ART.sculpt(biome) and halo.mesh.get_surface_count() == 1)
                    assert(halo.material_override.shader == TURBO_ART.PAINT)
                var glass: ShaderMaterial = stage.player.glass_material
                assert(glass.get_shader_parameter("has_room_reflection") == (quality > 0))
                if quality > 0:
                    var room: Texture2D = glass.get_shader_parameter("room_reflection")
                    assert(room.resource_path == ROOMS.ROOM_PATHS[biome])
                var expected_fixture := old_fixture if quality == 0 else authored_fixture
                for i in stage.workshop_lamps.size():
                    var fixture: MeshInstance3D = stage.hanging_fixtures.get_child(i)
                    var source: OmniLight3D = stage.workshop_lamps[i]
                    assert(fixture.mesh == expected_fixture and fixture.position == source.position)
                    assert(fixture.material_override == STUDIO.kit(biome)["paint"])
                    var off = quality == 1 and biome != 1
                    assert(fixture.cast_shadow == (GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if off else (
                        GeometryInstance3D.SHADOW_CASTING_SETTING_ON)))
                if quality > 0:
                    var diffuser: Texture2D = road_material.get_shader_parameter("pendant_projection")
                    assert(diffuser.resource_path == stage.SHOWROOM_PROJECTION_PATHS[biome])
                    assert(road_material.get_shader_parameter("pendant_stations") == Vector3(
                        stage.SHOWROOM_PENDANT_FIRST,stage.SHOWROOM_PENDANT_STEP,
                        stage.SHOWROOM_PENDANT_COUNT-1))
                    var projection := diffuser.get_image()
                    assert(projection.has_mipmaps() and projection.get_size() == Vector2i(192,192))
                    assert(is_zero_approx(projection.get_pixel(0,0).r))
                    assert(is_zero_approx(projection.get_pixel(191,191).r))
                assert(is_equal_approx(float(road_material.get_shader_parameter("visual_quality")),float(quality)))
                assert(is_equal_approx(float(room_material.get_shader_parameter("visual_quality")),float(quality)))
                assert(int(lacquer.get_shader_parameter("surface_style")) == biome)
                assert(is_equal_approx(float(lacquer.get_shader_parameter("visual_quality")),float(quality)))
                assert(stage.primary_light.light_color == [Color("#ffdfb4"),Color("#ebf7ff"),Color("#ffcca4")][biome])
                assert(stage.world_environment.ambient_light_color == [Color("#dadccc"),Color("#d6e5f4"),Color("#d5d9eb")][biome])
                var lamp: OmniLight3D = stage.workshop_lamps[0]
                var view_z := lamp.global_position.z
                stage._update_showroom_lamps(view_z)
                assert(lamp.visible == (quality > 0) and not lamp.shadow_enabled)
                if quality > 0:
                    var full := lamp.light_energy
                    stage._update_showroom_lamps(view_z+[0.0,24.0,37.0][quality])
                    assert(lamp.visible and lamp.light_energy > 0.0 and lamp.light_energy < full,
                        "The existing pendant should dim before the culling edge")
                    stage._update_showroom_lamps(view_z+45.0)
                    assert(not lamp.visible)
                assert(world.near_forms.visible,
                    "Economy mode must preserve the world silhouette")
                var expected: ArrayMesh = WORLDS.foreground_mesh(biome) if quality == 0 else foreground
                assert(world.near_forms.multimesh.mesh == expected)
                assert(world.near_forms.multimesh.instance_count == 36)
                for slot in placements.size():
                    assert(world.near_forms.multimesh.get_instance_transform(slot).is_equal_approx(placements[slot]))
                    assert(world.near_forms.multimesh.get_instance_color(slot).is_equal_approx(tints[slot]))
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
    print("PENDANT_ATMOSPHERE_PASS: 72 anchored beams, same eight lights, cutaway, zero Economy beams")
    print("MIDCOURSE_CHAMBER_PASS: nine layouts, one static colored mesh, safe vertical and quality cutaways")
    print("SCENIC_VIGNETTE_PASS: 9 safe placements, clear side frame with exact Economy counts")
    print("ROAD_EDGE_INLAY_PASS: nine layouts, seamless atlases, real deck and protected fork and merge")
    print("SHOWROOM_WALL_BATCH_PASS: 36 original pieces in six shadowed batches, no bodies")
    print("WORLD_DEPTH_PASS: nine 3D layouts, nine world batches at most, zero physics and safe quality LOD")
    quit(0)


func _valid_timing_apron(faces: PackedVector3Array, biome: int, detailed: bool) -> bool:
    # Validate both tiers against independent bounds, not against one another.
    # The patterned rows meet at the same local timing plane; only their
    # outer depth, the backing and the outboard inlays are allowed to differ.
    const QUADS := 31
    if faces.size() < QUADS*6:
        return false
    var depth := 0.74 if detailed else (0.52 if biome == 0 else 0.38)
    var backing := 0.98 if detailed else depth+0.144
    if not _apron_quad(faces,0,-6.37,6.37,-backing,backing,0.050):
        return false
    for row in range(2):
        var near := float(row-1)*depth
        for tile in range(12):
            var x := float(tile-6)*1.06
            if not _apron_quad(faces,1+row*12+tile,x,x+1.06,near,near+depth,0.058):
                return false
    var lip := 0.86 if detailed else depth+0.076
    var half_width := 0.055 if detailed else 0.024
    for side in range(2):
        var center := lip*float(side*2-1)
        for block in range(3):
            var x := float(block-1)*4.12
            if not _apron_quad(faces,25+side*3+block,x-1.94,x+1.94,
                    center-half_width,center+half_width,0.057):
                return false
    return true

func _apron_quad(faces: PackedVector3Array, quad: int, left: float, right: float,
        near: float, far: float, height: float) -> bool:
    var corners := [Vector3(left,height,near),Vector3(right,height,near),
        Vector3(right,height,far),Vector3(left,height,far)]
    var order := [0,1,2,0,2,3]
    for slot in order.size():
        if not faces[quad*6+slot].is_equal_approx(corners[order[slot]]):
            return false
    return true
