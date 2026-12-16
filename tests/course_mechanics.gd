extends SceneTree
## Regression: each biome has a different gameplay loop and authoritative effects.
const MECHANICS = preload("res://scripts/course_mechanics.gd")
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://test_course_mechanics_career.cfg"
    game.career.unlocked = 3
    # This test drives the zones explicitly; no free-running physics simulation.
    game.set_physics_process(false)
    game.set_process(false)
    var counts: Array[PackedInt32Array] = []
    for track in range(3):
        assert(game.set_track(track),"All three courses must be selectable")
        var mechanic: Node3D = game.course_mechanics
        assert(is_instance_valid(mechanic))
        assert(mechanic.track_id == track)
        assert(mechanic.zones.size() == 5,"Each course needs five intentional zone decisions")
        # Changes must be gameplay geometry, not a painted rematch theme.
        # Every layout shares the same lane bounds and terrain but takes
        # distinct risk/reward decisions at multiple physical stations.
        var unique_patterns: Array[String] = []
        for layout in range(3):
            var pattern := ""
            for index in range(MECHANICS.ZONE_Z.size()):
                var offset: float = MECHANICS.lane_offset(index,track,layout)
                var spot: Vector3 = MECHANICS.placement_at(index,track,layout)
                pattern += "L" if offset < 0.0 else "R"
                assert(is_equal_approx(absf(offset),3.3),
                    "Every biome effect must remain in a reachable guarded lane")
                assert(absf(spot.x-game.track_center_at(spot.z)) < 3.5)
                assert(absf(spot.y-game.height_at(spot.z)-0.035) < 0.001,
                    "Risk and reward have to follow real physical road height")
                if layout == 0:
                    assert(mechanic.zones[index].global_position.distance_to(
                        spot) < 0.001,"Original layout must preserve real zone positions")
            assert(not unique_patterns.has(pattern),
                "Three rematches must have genuinely different lane sequences")
            unique_patterns.append(pattern)
        assert(MECHANICS.lane_offset(-1,track,0) == 0.0 and
            MECHANICS.lane_offset(99,track,0) == 0.0,
            "Invalid zone indexes must never generate playable lane coordinates")
        var distribution := PackedInt32Array([0,0,0])
        for section in range(1,15):
            distribution[game._obstacle_layout(section)] += 1
        counts.append(distribution)
        assert(distribution[0] > 0 and distribution[1] > 0 and distribution[2] > 0,
            "Every course must mix navigable obstacles")
        game.start_race("Grip Tape")
        game.race_state = "RACING"
        mechanic = game.course_mechanics
        var visuals: Node3D = game.board.get_node("PolishedToyDetails")
        var zone_name: String = ["","GlacierIceSurface","VentFootprint"][track]
        var tested_zone: Node3D = mechanic.zones[0]
        var art: MeshInstance3D = tested_zone.get_child(0) if track == 0 else tested_zone.get_node(zone_name)
        visuals._apply_zone_quality(0)
        var legacy: Mesh = art.mesh
        var pose := art.transform
        visuals._apply_zone_quality(2)
        assert(visuals.hardware_finishes.size() == 5)
        assert(art.mesh != legacy and art.mesh is ArrayMesh and art.mesh.get_surface_count() == 1)
        assert(legacy.get_aabb().grow(0.001).encloses(art.mesh.get_aabb()))
        assert(art.transform == pose and art.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        var authored_finish := art.material_override as ShaderMaterial
        assert(authored_finish == visuals.hardware_finishes[0])
        visuals._apply_zone_quality(0)
        assert(art.mesh == legacy and art.transform == pose)
        visuals._apply_zone_quality(1)
        var player: RigidBody3D = game.player
        var player_key := "0:%d" % player.racer_id
        var ai: RigidBody3D = game.racers[0]
        player.freeze = false
        ai.freeze = false
        var zone: Node3D = mechanic.zones[0]
        player.global_position = zone.global_position + Vector3(0,0.75,0)
        ai.global_position = zone.global_position + Vector3(0.15,0.75,0)
        if track == 0:
            assert(mechanic._kind() == "speed")
            var paint := zone.get_node("SpeedLaneChevrons") as MultiMeshInstance3D
            assert(paint.multimesh.instance_count == 12 and
                paint.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                "All speed lane arrows share a single mobile render batch")
            mechanic.tick(0.016,game.racers,game.net)
            assert(mechanic.collected.has(player_key) and mechanic.collected.has("0:0"),
                "Speed lines apply to both human and AI racers")
            assert(game.ui.toast_remaining > 0.0,
                "The local player must receive a speed-line notification")
            assert(mechanic.speed_pulses[0] > 0.6)
            visuals._sync_hardware(game,0.12)
            var remaining: float = mechanic.speed_pulses[0]
            assert(remaining > 0.4 and remaining < 0.6)
            assert(float(authored_finish.get_shader_parameter("surface_event")) > 0.70)
            var previous: int = int(mechanic.collected.size())
            mechanic.tick(0.016,game.racers,game.net)
            assert(mechanic.collected.size() == previous,
                "A speed line may not be farmed by standing on it")
            assert(is_equal_approx(mechanic.speed_pulses[0],remaining))
            visuals._sync_hardware(game,0.8)
            assert(is_zero_approx(float(authored_finish.get_shader_parameter("surface_event"))))
        elif track == 1:
            assert(mechanic._kind() == "ice")
            var ice := zone.get_node_or_null("LowFrictionIce") as StaticBody3D
            assert(ice != null and ice.physics_material_override.friction < 0.1,
                "Glacier course needs physical low-friction ice")
            mechanic.tick(0.016,game.racers,game.net)
            assert(mechanic.collected.has(player_key) and mechanic.collected.has("0:0"),
                "Both human and AI can enter an ice drift")
        else:
            assert(mechanic._kind() == "vent")
            assert(mechanic.active_marks.size() == 5)
            assert(mechanic.vent_active(0,0.1) and not mechanic.vent_active(0,2.0))
            var depth: float = sqrt(MECHANICS.VENT_RADIUS_SQUARED)
            # At the midpoint the vent is cool, but it ignites before exit.
            var contact: float = mechanic.vent_contact_eta(0,4.15,10.0,6.0,depth)
            assert(is_finite(contact) and contact > 0.60 and contact < 0.76,
                "The full crossing must detect eruptions before the racer clears the vent")
            assert(not is_finite(mechanic.vent_contact_eta(0,2.0,10.0,6.0,depth)))
            assert(not is_finite(mechanic.vent_contact_eta(0,2.0,0.0,6.0,depth)))
            assert(is_equal_approx(mechanic.vent_line_contact_eta(0,4.15,10.0,6.0,0.0,0.0),contact),
                "Straight lines retain the exact physical ignition time")
            # At t=0.25 the diagonal reaches (1.35,0.5), inside the
            # physical circle. At t=0.3 its lateral coordinate is 1.6,
            # outside the radius sqrt(2.45), so a center-only chord misses.
            assert(Vector2(1.35,0.5).length_squared() < MECHANICS.VENT_RADIUS_SQUARED)
            assert(1.6*1.6 > MECHANICS.VENT_RADIUS_SQUARED)
            assert(is_finite(mechanic.vent_line_contact_eta(0,0.1,10.0,3.0,0.10,5.0)),
                "A real diagonal edge crossing cannot be missed at the center")
            assert(not is_finite(mechanic.vent_line_contact_eta(0,0.1,10.0,3.0,3.0,5.0)),
                "An outward line outside the true radius must remain safe")
            assert(not is_finite(mechanic.vent_line_contact_eta(0,0.1,10.0,3.0,NAN,0.0)))
            mechanic.tick(0.016,game.racers,game.net)
            assert(mechanic.last_burst.has(player_key) and mechanic.last_burst.has("0:0"),
                "Timed eruption must affect real physical marbles")
            var previous_time: float = float(mechanic.last_burst[player_key])
            mechanic.tick(0.016,game.racers,game.net)
            assert(is_equal_approx(float(mechanic.last_burst[player_key]),previous_time),
                "Vent effect requires anti-spam cooldown")
            mechanic.race_clock = 4.8
            mechanic.tick(0.016,game.racers,game.net)
            assert(float(mechanic.last_burst[player_key]) > previous_time,
                "Vents must be repeatable on later eruption cycles")
            assert(is_equal_approx(mechanic.vent_charge(0,0.1),1.0),
                "An active Forge eruption must have a full-strength visual")
            assert(mechanic.vent_charge(0,3.0) == 0.0 and
                mechanic.vent_charge(0,-1.0) == 0.0,
                "Idle vents must not send misleading eruption warnings")
            var windup: float = mechanic.vent_charge(0,4.35)
            assert(windup > 0.0 and windup < 1.0,
                "An upcoming eruption must visibly wind up before the next hit")
            mechanic.race_clock = 4.35
            mechanic._process(0.016)
            visuals._sync_hardware(game,0.016)
            assert(not authored_finish.get_shader_parameter("vent_is_hot"))
            assert(float(authored_finish.get_shader_parameter("surface_event")) > 0.0)
            assert(mechanic.active_marks[0].visible and
                mechanic.active_marks[0].scale.y < 0.75,
                "Forge must warn with a small growing ember before physics activate")
            mechanic.race_clock = 3.0
            mechanic._process(0.016)
            visuals._sync_hardware(game,0.016)
            assert(is_zero_approx(float(authored_finish.get_shader_parameter("surface_event"))))
            assert(not mechanic.active_marks[0].visible,
                "Safe cooling periods must not resemble a live eruption")
            mechanic.race_clock = 0.1
            mechanic._process(0.016)
            visuals._sync_hardware(game,0.016)
            assert(authored_finish.get_shader_parameter("vent_is_hot"))
            assert(is_equal_approx(float(authored_finish.get_shader_parameter("surface_event")),1.0))
            assert(mechanic.active_marks[0].visible and
                mechanic.active_marks[0].scale.y > 0.5,
                "Active authoritative physics and visible lava must agree")
            # The course event RPC is display-only: no client-authoritative physics.
            game.net.role = "client"
            game.net.match_running = true
            game.net._course_event_notice("vent")
            assert(game.ui.toast_remaining > 0.0,
                "Client must receive its reliable course event feedback")
            game.net.role = "offline"
            game.net.match_running = false
        game.return_to_menu()
    assert(counts[0] != counts[1] and counts[1] != counts[2],
        "The three circuits must use different obstacle distributions")
    print("ZONE_HARDWARE_PASS: original bounds/transforms, valid boost sweep, real vent warning phases, Economy fallback")
    print("COURSE_MECHANICS_PASS:",counts)
    game.queue_free()
    await process_frame
    quit()
