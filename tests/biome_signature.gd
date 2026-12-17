extends SceneTree
## Verify genuinely distinct landscapes, cheap GPU batching and mobile tiers.
const SIGNATURE = preload("res://scripts/biome_signature.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_biome_visuals.cfg"
    game.career.unlocked = 3
    for track in range(3):
        assert(game.set_track(track),"All three test circuits should be unlocked")
        var art: Node3D = game.board.get_node("TrackSignatureLandmarks")
        assert(art.biome == track)
        assert(art.hero is MultiMeshInstance3D)
        assert(art.details is MultiMeshInstance3D)
        assert(art.motes is MultiMeshInstance3D)
        assert(art.hero.name == SIGNATURE.CORE_NAMES[track])
        assert(art.details.name == SIGNATURE.DETAIL_NAMES[track])
        assert(art.hero.multimesh.instance_count == 12,
            "Each biome gets 12 readable hero landmarks")
        var landmark: ArrayMesh = art.hero.multimesh.mesh
        assert(landmark == SIGNATURE.hero_mesh(track) and landmark.get_surface_count() == 1)
        var arrays: Array = landmark.surface_get_arrays(0)
        var paints: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        assert(paints.size() == arrays[Mesh.ARRAY_VERTEX].size() and paints.size() > 0)
        var palette: Dictionary = {}
        for paint in paints:
            palette[paint] = true
        assert(palette.size() >= 4,"Each landmark needs distinct authored material tones")
        assert(landmark.get_aabb().size.x < 5.4 and landmark.get_aabb().size.z < 5.4)
        assert(arrays[Mesh.ARRAY_VERTEX].size() < 5000,
            "Cached landmarks must remain within the low-poly mobile budget")
        assert(art.hero.material_override.vertex_color_use_as_albedo)
        assert(art.featured is MultiMeshInstance3D)
        assert(art.featured.multimesh.instance_count == SIGNATURE.FEATURED_COUNT)
        assert(art.featured.multimesh.use_colors)
        assert(art.featured.material_override.shader == SIGNATURE.SCULPT_PAINT)
        assert(art.featured.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        var sculpt: ArrayMesh = SIGNATURE.featured_mesh(track)
        assert(sculpt == art.featured.multimesh.mesh and sculpt.get_surface_count() == 1)
        var sculpture: Array = sculpt.surface_get_arrays(0)
        assert(sculpture[Mesh.ARRAY_INDEX].size() in range(3,3601))
        assert(sculpture[Mesh.ARRAY_COLOR].size() == sculpture[Mesh.ARRAY_VERTEX].size())
        assert(sculpture[Mesh.ARRAY_NORMAL].size() == sculpture[Mesh.ARRAY_VERTEX].size())
        for vertex: Vector3 in sculpture[Mesh.ARRAY_VERTEX]:
            # The existing safety envelope reserves 2.7m for the swept rotor;
            # keep the new static shells comfortably within that footprint.
            assert(vertex.is_finite() and Vector2(vertex.x,vertex.z).length() < 1.83)
            assert(vertex.y >= -6.50 and vertex.y <= 3.16)
        if track == 0:
            assert(art.details.multimesh.mesh == SIGNATURE.windmill_blade())
            assert(art.details.multimesh.mesh.get_surface_count() == 1)
        assert(art.details.multimesh.instance_count == (36 if track == 1 else 24),
            "Each track's secondary geometry must be distinct")
        assert(art.motes.multimesh.instance_count == 72,
            "Ambient movement must be one shared GPU-instanced draw")
        assert(art.signs.size() == 6)
        assert(art.motes.material_override is ShaderMaterial)
        assert(art.motes.material_override.shader == SIGNATURE.MOTE_SHADER)
        # Headless Godot rendering does not reliably round-trip GPU
        # instance transforms (it can return identity for every instance).
        # Validate the exact CPU poses used to fill those MultiMesh batches.
        assert(art.landmark_positions.size() == 12)
        assert(art.hero.multimesh.use_colors and art.landmark_tints.size() == 12)
        assert(art.landmark_tints[0] != art.landmark_tints[1],
            "Neighboring hero landmarks retain authored patina variation")
        assert(art.mote_positions.size() == 72)
        for pos in art.landmark_positions:
            assert(pos.is_finite())
            assert(absf(pos.x-game.track_center_at(pos.z)) > 13.0,
                "Landmarks may not block the track or its physical side route")
        for pos in art.mote_positions:
            assert(absf(pos.x-game.track_center_at(pos.z)) > 13.3,
                "Atmosphere must not obscure the competitive center lane")
            var margin := Vector3.ONE*(SIGNATURE.MOTE_MOTION_MARGIN-0.01)
            assert(art.motes.custom_aabb.has_point(pos-margin))
            assert(art.motes.custom_aabb.has_point(pos+margin),
                "Culling bounds must contain the entire shader-driven motion")
        assert(art.motes.material_override.get_shader_parameter("motion_style") == track)
        for level in range(3):
            game.set_graphics_quality(level)
            assert(art.hero.visible, "Strong biome silhouettes survive economy mode")
            assert(art.featured.visible == (level >= 1))
            var old_count: int = art.hero.multimesh.visible_instance_count
            assert(old_count + (SIGNATURE.FEATURED_COUNT if art.featured.visible else 0) == 12,
                "Quality never drops or duplicates the nearest pair")
            assert(art.details.visible == (level >= 1))
            assert(art.motes.visible == (level >= 1),
                "Budget-friendly quality tiers should hide glowing motes")
            assert(art.signs[0].visible == (level >= 1))
            assert(is_equal_approx(float(art.motes.material_override.get_shader_parameter(
                "visual_quality")),1.0 if level == 2 else 0.0))
        game.set_graphics_quality(1)
        assert(art.detail_origins.size() == art.details.multimesh.instance_count)
        assert(art.detail_bases.size() == art.detail_origins.size())
        for origin in art.detail_origins:
            assert(art.details.custom_aabb.has_point(origin+Vector3.ONE*0.17) and
                art.details.custom_aabb.has_point(origin-Vector3.ONE*0.17),
                "Animated silhouette bounds retain movement margin")
            assert(origin.is_finite() and absf(origin.x-game.track_center_at(origin.z)) > 12.5,
                "Animated landmarks must stay beyond shortcut physics")
        art.motion_accumulator = 0.0
        var frame_before: int = art.motion_frame_count
        art._process(0.01)
        assert(art.motion_frame_count == frame_before,
            "Animation updates must be throttled below 20Hz")
        art._process(0.05)
        assert(art.motion_frame_count == frame_before+1,
            "Each biome must animate secondary geometry on its own clock")
        assert(art.motion_clock > 0.0 and art.detail_material.emission_energy_multiplier > 0.0)
        game.set_graphics_quality(0)
        art.motion_accumulator = 0.0
        frame_before = art.motion_frame_count
        art._process(0.20)
        assert(art.motion_frame_count == frame_before,
            "Economy mode must skip animated GPU transform updates")
        game.set_graphics_quality(1)
        game.start_race("Grip Tape")
        assert(game.racers.size() == game.MARBLE_COUNT)
        assert(game.board.get_node("TrackSignatureLandmarks").hero.visible)
        game.return_to_menu()
        for variation in range(3):
            game.race_variation = variation
            game.start_race("Grip Tape")
            assert(game.built_variation == variation and game.racers.size() == 30)
            var landmarks: Node3D = game.board.get_node("TrackSignatureLandmarks")
            assert(landmarks.featured.multimesh.mesh == sculpt)
            for i in SIGNATURE.FEATURED_COUNT:
                var origin: Vector3 = landmarks.landmark_positions[i]
                assert(origin.is_finite() and absf(origin.x-game.track_center_at(origin.z)) > 13.0)
                assert(not (landmarks.featured is CollisionObject3D))
            game.return_to_menu()
    print("BIOME_SIGNATURE_PASS: 9 layouts, 12 visible landmarks per world, authored pairs and unchanged Economy budget")
    game.queue_free()
    await process_frame
    quit(0)
