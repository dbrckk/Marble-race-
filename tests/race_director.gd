extends SceneTree
## v1.20 real moving barriers and earned near-miss rewards.
const Director = preload("res://scripts/race_director.gd")
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://test_race_director_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    for course in range(3):
        assert(game.set_track(course))
        var director: Node3D = game.race_director
        assert(director == game.board.get_node("ReactiveRaceDirector"),
            "Timed course events must be part of the live world")
        assert(director.biome == course)
        # Nine real placements, never a cosmetic shift or an AI-only hazard.
        for layout in range(3):
            director.variation = layout
            for gate in range(3):
                var shifted: float = director.event_z(gate)
                assert(absf(shifted-Director.EVENT_Z[gate]) <= 9.0,
                    "Physical gate must remain in its safe course sector")
                assert(shifted > -185.0 and shifted < -15.0)
                if layout > 0:
                    assert(not is_equal_approx(shifted,
                        Director.EVENT_Z[gate]+Director.BIOME_OFFSETS[course][gate]),
                        "Rematch must change real gate placement")
        director.variation = 0
        assert(director.obstacles.size() == 3 and
            director.warning_rings.size() == 3 and director.signs.size() == 3,
            "Three distinctly timed obstacles and visible telegraphs per race")
        for i in range(3):
            var body: AnimatableBody3D = director.obstacles[i]
            assert(body.sync_to_physics, "Moving walls must use real physics sync")
            var collider := body.get_node_or_null("ActiveObstacleCollider") as CollisionShape3D
            assert(is_instance_valid(collider) and collider.shape is BoxShape3D,
                "Timed obstacles must have nonzero physical collision geometry")
            var shape := collider.shape as BoxShape3D
            assert(shape.size.x > 1.5 and shape.size.x < 2.2)
            var art := body.get_node("TimedObstacleArt") as MeshInstance3D
            var detail_name: String = ["SweepingArmCautionBands","IceShutterFrostInlays","PistonSteelCap"][course]
            var detail := body.get_node(detail_name) as MeshInstance3D
            assert(art.mesh.get_surface_count() == 1 and detail.mesh.get_surface_count() == 1,
                "Each obstacle must stay within two shared render batches")
            assert(art.mesh == director.obstacles[0].get_node("TimedObstacleArt").mesh and
                detail.mesh == director.obstacles[0].get_node(detail_name).mesh)
            assert(art.get_aabb().size.x >= shape.size.x*0.96 and (
                art.get_aabb().size.y >= shape.size.y*0.90),
                "The render silhouette must mark the actual blocking envelope")
            var visual_bounds := art.get_aabb().merge(detail.get_aabb())
            assert(AABB(-shape.size*0.5,shape.size).grow(0.025).encloses(visual_bounds),
                "Baked visuals must remain within the collision body plus trim allowance")
            assert(art.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
                detail.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            assert(absf(body.position.x-game.track_center_at(body.position.z)) <= 5.2,
                "Hazard must remain inside the driveable corridor")
            assert(body.position.z == director.event_z(i),
                "Hazard location must follow deterministic section seam")
            assert(director.signs[i] is Label3D,
                "Obstacles must give enough readable warning on Android")
        var notice: Dictionary = director.event_ahead(director.event_z(0)+18.0)
        assert(not notice.is_empty() and int(notice["distance"]) == 18,
            "Race director should warn in advance of a real hazard")
        assert(game.upcoming_hazard(director.event_z(0)+11.0).has("side"),
            "The existing HUD lookahead must include dynamic gates")
        director.animate(1.2)
        if course < 2:
            # Sample precisely opposite quarters of the biome's period
            # instead of picking arbitrary timestamps whose sine values can
            # coincide at different course variants.
            var first_time: float = director.period()*0.25
            var last_time: float = director.period()*0.75
            var first_position: Vector3 = director.position_at(0,first_time)
            var last_position: Vector3 = director.position_at(0,last_time)
            assert(absf(first_position.x-last_position.x) >= 1.0,
                "The collision body's planned path must sweep a useful lane width")
            director.animate(first_time)
            await physics_frame
            await physics_frame
            var pos_before: Vector3 = director.obstacles[0].position
            director.animate(last_time)
            await physics_frame
            await physics_frame
            var pos_after: Vector3 = director.obstacles[0].position
            # Godot's sync_to_physics blends the current and target body
            # transform over a physics tick. Real movement is observed
            # even when it has not yet reached the target extremum.
            assert(absf(pos_before.x-pos_after.x) >= 0.65,
                "The synchronized collision body must follow its timed lane path")
            assert(absf(pos_before.y-pos_after.y) < 0.01,
                "Sweeping arms should not tunnel vertically through marbles")
        else:
            assert(not director.piston_up(0,0.0),
                "Pistons must start buried to telegraph their movement")
            assert(director.piston_up(0,1.0),
                "Forge piston needs a true active collision phase")
            var low_y: float = director.position_at(0,0.0).y
            var high_y: float = director.position_at(0,1.0).y
            assert(high_y-low_y > 1.1,
                "Forge pistons must rise physically rather than playing a fake animation")
            assert(not director.piston_up(0,3.0),
                "Forge pistons must also retract for safe passage")
        game.start_race("Grip Tape")
        game.race_state = "RACING"
        director = game.race_director
        assert(_check_gate_presentation(game,director,course))
        var player: RigidBody3D = game.player
        var bot: RigidBody3D = game.racers[0]
        player.freeze = false
        bot.freeze = false
        director.animate(1.0)
        var position_now: Vector3 = director.obstacles[0].global_position
        player.global_position = position_now+Vector3(1.75,0.75,-1.0)
        bot.global_position = position_now+Vector3(-1.71,0.65,-1.2)
        player.linear_velocity = Vector3(0,0,-9)
        bot.linear_velocity = Vector3(0,0,-8)
        # Only the offline authority may issue the skill reward.
        game.net.role = "client"
        game.net.match_running = true
        director.tick(game.racers,game.net)
        assert(director.awarded.is_empty(),"Client cannot forge physics rewards")
        game.net.role = "offline"
        game.net.match_running = false
        director.tick(game.racers,game.net)
        assert(director.awarded.has("0:%d" % player.racer_id) and director.awarded.has("0:0"),
            "Human and AI earn a genuine close pass with identical physics")
        assert(game.ui.toast_remaining > 0,
            "Human clean passing requires immediate feedback")
        assert(director.clean_pass_count(player.racer_id) == 1 and
            director.clean_pass_count(0) == 1,
            "Each racer must have an independent true skill event count")
        var count: int = director.awarded.size()
        director.tick(game.racers,game.net)
        assert(director.awarded.size() == count,
            "Remaining beside a moving wall must not farm near misses")
        director.reset_round()
        assert(director.awarded.is_empty(),"Rematches restore earned event eligibility")
        director.animate(1.0)
        player.global_position = director.obstacles[0].global_position+Vector3(0,0.75,-1.0)
        player.linear_velocity = Vector3(0,0,-9)
        director.tick(game.racers,game.net)
        assert(not director.awarded.has("0:%d" % player.racer_id),
            "Direct hit at the middle of an obstacle is not a clean pass")
        player.global_position = director.obstacles[0].global_position+Vector3(1.75,0.75,-1.0)
        player.linear_velocity = Vector3(0,0,1.5)
        director.tick(game.racers,game.net)
        assert(not director.awarded.has("0:%d" % player.racer_id),
            "Backward movement cannot farm the proximity reward")
        # Same notification path for authenticated remote human users.
        game.net.role = "client"
        game.net.match_running = true
        game.net._course_event_notice("near_miss")
        assert(game.ui.toast_remaining > 0.0,
            "Online clean pass must have reliable SFX/HUD")
        game.net.role = "offline"
        game.net.match_running = false
        game.return_to_menu()
    print("REACTIVE_GATE_ART_PASS: two original render slots, true paint anchors, no Economy overlay")
    print("RACE_DIRECTOR_PASS: 3 timed physical obstacles/course, authority, near-miss and telegraph")
    game.queue_free()
    await process_frame
    quit()


func _check_gate_presentation(game: Node3D, director: Node3D, biome: int) -> bool:
    game.set_graphics_quality(1)
    var visuals: RefCounted = director.hazard_art
    var shell := director.obstacles[1].get_node("TimedObstacleArt") as MeshInstance3D
    var shape := director.obstacles[1].get_node("ActiveObstacleCollider") as CollisionShape3D
    var original_shape := shape.shape
    var original_rings: Array = director.warning_rings.duplicate()
    assert(visuals.enabled and shell.mesh != visuals.original[0])
    var parts: Array = visuals.mesh_kit(biome)
    for part in parts:
        var data: Array = part.surface_get_arrays(0)
        assert(data[Mesh.ARRAY_COLOR].size() == data[Mesh.ARRAY_VERTEX].size())
        assert(data[Mesh.ARRAY_INDEX].size() <= 1500)
    var stamp: MeshInstance3D = visuals.stamp
    assert(stamp.get_child_count() == 0 and
        stamp.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
    var gate_z: float = director.event_z(1)
    game.player.position.z = gate_z+10.0
    var first: float = director.period()*(1.2 if biome == 2 else 1.25)-1.71-float(director.variation)*1.29
    var second: float = director.period()*(1.6 if biome == 2 else 1.75)-1.71-float(director.variation)*1.29
    director.animate(first)
    var before := stamp.position
    var active := float(visuals.stamp_paint.get_shader_parameter("engaging"))
    assert(visuals.focus == 1 and stamp.visible)
    assert(director.warning_rings[0].visible and director.warning_rings[2].visible)
    assert(director.warning_rings[1].visible == (biome == 2))
    assert(is_equal_approx(before.x,director.position_at(1,first).x))
    assert(is_equal_approx(before.z,gate_z))
    director.animate(second)
    if biome == 2:
        assert(active == 1.0 and float(visuals.stamp_paint.get_shader_parameter("engaging")) < 0.2)
        assert(stamp.position == before and not director.piston_up(1,second))
    else:
        assert(absf(stamp.position.x-before.x)>1.3 and
            is_equal_approx(stamp.position.x,director.position_at(1,second).x))
    game.set_graphics_quality(0)
    director.animate(first)
    assert(not visuals.enabled and visuals.focus < 0 and not stamp.visible)
    assert(shell.mesh == visuals.original[0] and shape.shape == original_shape)
    assert(director.warning_rings == original_rings)
    for ring in original_rings:
        assert(ring.visible,"Economy keeps every original warning ring")
    game.set_graphics_quality(2)
    game.player.position.z = gate_z+29.0
    director.animate(first)
    assert(visuals.enabled and not stamp.visible and shape.shape == original_shape)
    game.set_graphics_quality(1)
    return true
