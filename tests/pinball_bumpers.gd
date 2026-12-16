extends SceneTree
## Nine layouts, six real bumper colliders, real physics queries and
## GPU-batched mobile art. No fake finish, no scripted position changes.
const KICKERS = preload("res://scripts/arcade_bumpers.gd")
const FEEDBACK = preload("res://scripts/race_feedback.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_spring_post_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    for biome in range(3):
        game.return_to_menu()
        assert(game.set_track(biome))
        for layout in range(3):
            game.race_variation = layout
            game.start_race("Grip Tape")
            assert(game.built_variation == layout)
            var kickers: Node3D = game.arcade_bumpers
            assert(is_instance_valid(kickers) and kickers.get_parent() == game.board)
            assert(kickers.bodies.size() == 6,
                "Every course variant requires six genuine bumpers")
            assert(kickers.get_child_count() == 10 and
                kickers.cylinders.multimesh.instance_count == 6 and
                kickers.waistbands.multimesh.instance_count == 12 and
                kickers.approach_markers.multimesh.instance_count == 6 and
                kickers.glow_rings.multimesh.instance_count == 12,
                "Six physical posts and four instanced art batches are required")
            for art in [kickers.cylinders,kickers.waistbands,
                    kickers.approach_markers,kickers.glow_rings]:
                assert(art.cast_shadow ==
                    GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                    "Extra bumper art must not create shadow passes")
            game.set_graphics_quality(2)
            var authored: Mesh = kickers.cylinders.multimesh.mesh
            assert(authored is ArrayMesh and authored.get_surface_count() == 1 and
                authored.get_faces().size() <= 500*3 and
                kickers.cylinders.material_override is ShaderMaterial and
                kickers.cylinders.multimesh.use_custom_data,
                "Premium shells reuse the opaque spring batch and its instance payload")
            var envelope := authored.get_aabb()
            assert(is_equal_approx(envelope.position.y,-KICKERS.HEIGHT*0.5) and
                is_equal_approx(envelope.end.y,KICKERS.HEIGHT*0.5))
            for vertex: Vector3 in authored.get_faces():
                assert(Vector2(vertex.x,vertex.z).length() <= KICKERS.RADIUS+0.0001)
            game.set_graphics_quality(1)
            assert(kickers.cylinders.multimesh.mesh == authored)
            assert(kickers.cylinders.cast_shadow ==
                GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                "Never create individual shadow passes for spring posts")
            assert(game.racers.size() == game.MARBLE_COUNT,
                "Keep all 29 physical opponents and the human racer")
            await physics_frame
            for body in kickers.bodies:
                assert(body is StaticBody3D and
                    body.physics_material_override is PhysicsMaterial,
                    "Spring rebounds require real physical collision material")
                var station: int = int(body.get_meta("station"))
                var side: int = int(body.get_meta("side"))
                var spring_phase: int = posmod(station+layout+int(side > 0),3)
                var expected_bounce: float = clampf(
                    KICKERS.BOUNCE[biome]*[0.86,0.94,1.0][spring_phase],
                    0.0,0.98)
                assert(is_equal_approx(body.physics_material_override.bounce,
                    expected_bounce) and is_equal_approx(
                    float(body.get_meta("spring_bounce")),expected_bounce),
                    "Each real spring tier and biome needs its own rebound feel")
                var collider: CollisionShape3D = body.get_node("RealSpringCollider")
                assert(collider.shape is CylinderShape3D)
                assert(is_equal_approx(collider.shape.radius,KICKERS.RADIUS))
                assert(side == -1 or side == 1)
                assert(body.position.distance_to(kickers.location_at(station,side)) < 0.001)
                var z: float = body.position.z
                var x: float = body.position.x-game.track_center_at(z)
                assert(absf(x) >= 4.25 and absf(x) < 5.1,
                    "Bumpers must reward edge-line risk but keep the middle open")
                assert(absf(body.position.y-KICKERS.HEIGHT*0.5-
                    game.height_at(z)) < 0.001,
                    "Each collider must sit on the real 3D road, not below it")
                assert(body.position.z < 0.0 and body.position.z > game.FINISH_Z,
                    "Bumpers belong between the countdown and finish")
                assert(FEEDBACK.collision_kind(body) == "bumper",
                    "Spring-post hits need the existing impact sounds and camera")
                # An actual Godot physics ray must strike the intended post.
                # Pure scene-name checks cannot distinguish gameplay geometry
                # from a decorative cylinder lacking collision.
                var center: float = game.track_center_at(z)
                var origin := Vector3(center+float(side)*3.2,body.position.y,z)
                var target := Vector3(center+float(side)*6.0,body.position.y,z)
                var query := PhysicsRayQueryParameters3D.create(origin,target)
                var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
                assert(not hit.is_empty() and hit["collider"] == body,
                    "Every spring post must be the first real obstacle on its edge line")
            # One actual RigidBody3D collision callback must light only
            # the struck spring-post pair. Neither unrelated gameplay nor
            # a second consecutive contact may spam the mobile GPU.
            assert(kickers.pulse_strength.size() == 6 and
                kickers.ring_origins.size() == 12)
            assert(kickers.pulse_events == 0)
            assert(not kickers.notify_contact(game.racers[0],0.8),
                "Rival marbles must never masquerade as registered spring posts")
            assert(not kickers.notify_contact(kickers.bodies[0],0.1),
                "Inaudible grazing contact cannot trigger a bright pulse")
            game.race_state = "RACING"
            game.player.linear_velocity = Vector3(0.0,0.0,-13.0)
            game.feedback_cooldown = 0.0
            game._camera_bump(kickers.bodies[0])
            assert(kickers.pulse_events == 1 and kickers.pulse_strength[0] > 0.55,
                "A real hard contact must illuminate its specific spring post")
            for index in range(1,6):
                assert(kickers.pulse_strength[index] == 0.0,
                    "One collision cannot light unrelated posts")
            game._camera_bump(kickers.bodies[0])
            assert(kickers.pulse_events == 1,
                "Contact cooldown must protect mobile rendering from repeat spam")
            # The visible collars compress toward the centre while the
            # actual rigid collider remains at its authored world position.
            assert(kickers.collar_origins.size() == 12)
            var post_position: Vector3 = kickers.bodies[0].position
            var rest_lower: Transform3D = kickers.spring_collar_pose(0,0.0)
            var rest_upper: Transform3D = kickers.spring_collar_pose(1,0.0)
            var full_lower: Transform3D = kickers.spring_collar_pose(0,1.0)
            var full_upper: Transform3D = kickers.spring_collar_pose(1,1.0)
            assert(is_equal_approx(full_lower.origin.y-rest_lower.origin.y,0.14))
            assert(is_equal_approx(rest_upper.origin.y-full_upper.origin.y,0.14))
            assert(kickers.spring_collar_pose(0,0.5).origin.y > rest_lower.origin.y and
                kickers.spring_collar_pose(0,0.5).origin.y < full_lower.origin.y)
            var flash_before: float = kickers.pulse_strength[0]
            kickers.advance_visuals(0.10)
            assert(kickers.bodies[0].position == post_position)
            assert(kickers.pulse_strength[0] < flash_before and
                kickers.pulse_strength[0] > 0.0,
                "Impact light must decay smoothly without changing the collider")
            game.set_graphics_quality(0)
            assert(kickers.cylinders.multimesh.mesh is CylinderMesh and
                kickers.cylinders.material_override is StandardMaterial3D,
                "Economy must restore the unchanged cylinder and finish")
            assert(not kickers.glow_rings.visible and
                not kickers.waistbands.visible and
                kickers.approach_markers.visible and kickers.bodies.size() == 6,
                "ECONOMY keeps warning marks and collisions but hides decorative trim")
            flash_before = kickers.pulse_strength[0]
            kickers.advance_visuals(0.10)
            assert(kickers.pulse_strength[0] < flash_before,
                "ECONOMY still retires old flashes without GPU ring writes")
            game.set_graphics_quality(1)
            assert(kickers.glow_rings.visible and
                kickers.waistbands.visible and
                kickers.approach_markers.visible)
            assert(kickers.pulse_events == 1 and kickers.cylinders.multimesh.mesh == authored,
                "Quality switching restores the authored mesh without extra contact events")
            assert(kickers.notify_contact(kickers.bodies[1],0.7),
                "Distinct genuine post contact must activate its own light")
            assert(kickers.pulse_events == 2)
            # Visual decay deliberately limits a single long resume frame
            # to 100 ms; exercise the full two seconds of ordinary frames.
            for tick in range(20):
                kickers.advance_visuals(0.10)
            for strength in kickers.pulse_strength:
                assert(is_zero_approx(strength),
                    "Expired contact pulses must not linger after a finish")
            kickers.reset_pulses()
            assert(kickers.spring_collar_pose(0,kickers.pulse_strength[0]) == rest_lower)
            assert(kickers.bodies[0].position == post_position)
            assert(kickers.pulse_events == 0 and
                kickers.pulse_cooldowns[0] == 0.0,
                "Every race and replay must start with clean pulse state")
            game.return_to_menu()
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://qa_spring_post_career.cfg"))
    print("PINBALL_BUMPERS_PASS: 9 layouts, 54 physical posts checks, 4 GPU batches, authenticated contacts, pulse cooldowns, authored shells, mobile tiers")
    quit(0)
