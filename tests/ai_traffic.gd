extends SceneTree
## Purely tactical lane planning: actual physics, stable personalities,
## collision-safe corridor choices, no speed/position cheats or extra nodes.
const Strategy = preload("res://scripts/ai_race_strategy.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    assert(Strategy.TRAFFIC_SCAN_PERIOD >= 0.30,
        "AI must not scan 29 rivals every physics frame")
    for racer_id in range(29):
        var defensive := Strategy.traffic_response(racer_id,0)
        var balanced := Strategy.traffic_response(racer_id,1)
        var opportunist := Strategy.traffic_response(racer_id,2)
        assert(defensive.x > balanced.x and balanced.x > opportunist.x)
        assert(defensive.y < balanced.y and balanced.y < opportunist.y)
        assert(opportunist.x >= 0.30 and defensive.x <= 0.55,
            "Distinct reactions must preserve the bounded AI scan budget")
    for id in range(29):
        for track in range(3):
            for variation in range(3):
                var temperament: int = Strategy.temperament(id,track,variation)
                assert(temperament >= 0 and temperament <= 2)
                assert(Strategy.temperament(id,track,variation) == temperament,
                    "Driving personality cannot depend on client RNG")
            assert(Strategy.temperament(id,track,0) !=
                Strategy.temperament(id,track,1) and
                Strategy.temperament(id,track,1) !=
                Strategy.temperament(id,track,2),
                "Every rematch layout must reshuffle the same AI's temperament")
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    game.start_race("Grip Tape")
    var follower: RigidBody3D = game.racers[1]
    var leader: RigidBody3D = game.racers[2]
    var blocker: RigidBody3D = game.racers[3]
    var human: RigidBody3D = game.player
    for racer in game.racers:
        racer.global_position = Vector3(25,0,12)
    var base_z := 5.0 # Clear start straight: safe for the tactical sampling check.
    var center: float = game.track_center_at(base_z)
    var y: float = game.height_at(base_z)+0.8
    follower.global_position = Vector3(center,y,base_z)
    follower.linear_velocity = Vector3(0,0,-13)
    leader.global_position = Vector3(center,y,base_z-4.0)
    leader.linear_velocity = Vector3(0,0,-6)
    var open_choice: float = Strategy.traffic_lane(
        follower,game.racers,center,0.0,1)
    assert(absf(open_choice) >= 1.3 and absf(open_choice) <= 3.15,
        "A slower rival ahead should make the bot search a safe passing lane")
    assert(Strategy.traffic_lane(
        follower,game.racers,center,0.0,1) == open_choice,
        "The same snapshot must always produce the same steering choice")
    # A competitor already occupying the right passing lane forces the
    # overtaker to use the free left corridor instead of a three-marble pile.
    blocker.global_position = Vector3(center+1.55,y,base_z-3.0)
    blocker.linear_velocity = Vector3(0,0,-10)
    var free_left: float = Strategy.traffic_lane(
        follower,game.racers,center,0.0,1)
    assert(free_left < -1.3,
        "Tactical planning must avoid an occupied right corridor")
    # A lateral mover can enter a passing corridor before the bot gets
    # there. Predict the occupied lane without granting AI a speed cheat.
    blocker.global_position = Vector3(center+2.85,y,base_z-3.0)
    blocker.linear_velocity = Vector3(-3.5,0,-10)
    var merging_left: float = Strategy.traffic_lane(
        follower,game.racers,center,0.0,1)
    assert(merging_left < -1.3,
        "A rival moving laterally into the right lane must block that overtake")
    blocker.linear_velocity = Vector3.ZERO
    # A fast rival approaching from behind should not be cut off by
    # a new overtaking move into its corridor. It is a real marble
    # with a measured closing velocity, not a scripted obstacle.
    blocker.global_position = Vector3(center+1.55,y,base_z+3.0)
    blocker.linear_velocity = Vector3(0,0,-24)
    follower.linear_velocity = Vector3(0,0,-12)
    var protected_rear: float = Strategy.traffic_lane(
        follower,game.racers,center,0.0,1)
    assert(protected_rear < -1.3,
        "AI must avoid the right lane when a faster marble approaches behind")
    # The same approaching rival is still dangerous just outside the
    # legacy proximity radius; it can close before the lane change settles.
    blocker.global_position.z = base_z+7.0
    assert(Strategy.traffic_lane(follower,game.racers,center,0.0,1,1.55) < -1.3,
        "An imminent rear pass must override a cached occupied corridor")
    blocker.global_position.z = base_z+3.0
    # Both passing corridors are occupied at the same time. The bot
    # must not force a lane change just because one is marginally cheaper.
    var second_blocker: RigidBody3D = game.racers[5]
    var second_saved := second_blocker.global_position
    var second_speed := second_blocker.linear_velocity
    second_blocker.global_position = follower.global_position+Vector3(-1.55,0,-0.5)
    second_blocker.linear_velocity = follower.linear_velocity
    blocker.global_position = follower.global_position+Vector3(1.55,0,-0.5)
    blocker.linear_velocity = follower.linear_velocity
    assert(is_zero_approx(Strategy.traffic_lane(follower,game.racers,center,0.0,1,1.55)),
        "Two occupied corridors must delay a pass, even with cached right intent")
    # Once the right competitor moves away, immediately reconsider.
    blocker.global_position.x = center+15.0
    assert(Strategy.traffic_lane(follower,game.racers,center,0.0,1) > 1.3,
        "An opened corridor must restore the opportunity to overtake")
    second_blocker.global_position = second_saved
    second_blocker.linear_velocity = second_speed
    blocker.global_position = Vector3(center+1.55,y,base_z+3.0)
    blocker.linear_velocity = Vector3(0,0,-24)
    # A multi-level intersection is not same-lane traffic.
    blocker.global_position.y += 5.0
    leader.global_position.y += 5.0
    var bridge: float = Strategy.traffic_lane(
        follower,game.racers,center,0.2,1)
    assert(is_equal_approx(bridge,0.2),
        "Traffic on a separate elevation must not change AI intent")
    leader.global_position.y = y
    blocker.global_position.x = center+15.0
    follower.linear_velocity = Vector3(0,0,-4)
    leader.linear_velocity = Vector3(0,0,-12)
    leader.global_position.z = base_z-7.0
    assert(is_equal_approx(Strategy.traffic_lane(
        follower,game.racers,center,0.3,1),0.3),
        "A leader moving faster than the bot is not an urgent obstacle")
    # No wall clipping, even when the preferred sinusoidal lane is too wide.
    leader.linear_velocity = Vector3(0,0,-2)
    for preferred in [-30.0,-3.6,0.0,3.6,30.0]:
        var target: float = Strategy.traffic_lane(
            follower,game.racers,center,preferred,2)
        assert(absf(target) <= Strategy.TRAFFIC_SAFE_LANE+0.001,
            "Passing intent must remain in the existing physical guardrails")
    # Do not destabilize the crowded start or either shortcut portal.
    # Full 3D traffic decisions begin only after the last fork merges.
    follower.ai_traffic_timer = 0.0
    follower.ai_lane_timer = 2.0
    follower.ai_lane_goal = 0.0
    var human_timer: float = human.ai_traffic_timer
    follower.drive(0.016,5.0,0.0,false)
    assert(follower.ai_traffic_timer == 0.0,
        "Opening pack must preserve the physically tested racing line")
    # Test the true clear final section. The AI reserves up to 15 metres
    # before hazards at race speed, rather than the historical 3.5 metres.
    var final_z := -165.0
    var final_center: float = game.track_center_at(final_z)
    var final_hazard: Dictionary = game.upcoming_hazard(final_z)
    assert(final_hazard.is_empty() or (
        float(final_hazard["distance"]) >= 15.0),
        "Later overtaking test requires enough clearance for a full-speed pass")
    follower.global_position = Vector3(final_center,
        game.height_at(final_z)+0.8,final_z)
    follower.ai_traffic_timer = 0.0
    follower.ai_lane_timer = 2.0
    follower.ai_lane_goal = 0.0
    var before: Vector3 = follower.position
    follower.drive(0.016,5.0,0.0,false)
    assert(follower.position.is_equal_approx(before),
        "AI planner must not teleport racers across the course")
    assert(follower.ai_traffic_timer > 0.25,
        "Final-half passing decisions must cache the lane between physics frames")
    assert(human.ai_traffic_timer == human_timer,
        "A remote or local human must retain direct steering")
    # A real rival moves left into the bot from its right during a late
    # wheel-to-wheel contest. The bot must open space with limited forces.
    # A harmless parallel duel or bridge-level opponent must NOT cause
    # needless weaving, and existing human controls remain untouched.
    blocker.freeze = false
    blocker.global_position = Vector3(final_center+1.5,
        game.height_at(final_z)+0.8,final_z-0.3)
    blocker.linear_velocity = Vector3(-3.2,0.0,-13.0)
    follower.linear_velocity = Vector3(0.0,0.0,-13.0)
    var yielding: float = Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center)
    assert(yielding < -1.0 and yielding >= -Strategy.TRAFFIC_SAFE_LANE,
        "AI must open physical space when an adjacent rival cuts into its lane")
    assert(Strategy.traffic_lane(
        follower,game.racers,final_center,0.0,1) == yielding,
        "Risk of side contact must affect normal cached traffic planning")
    var reverse_roster: Array[RigidBody3D] = []
    reverse_roster.assign(game.racers)
    reverse_roster.reverse()
    assert(Strategy.side_duel_safe_lane(follower,reverse_roster,0.0,final_center) == yielding,
        "A defensive maneuver must not depend on the order of the race roster")
    # The escape is occupied by a third same-level rival. Staying on the
    # existing line must take precedence over a more dangerous correction.
    var escape_blocker: RigidBody3D = game.racers[4]
    var saved_position := escape_blocker.global_position
    var saved_velocity := escape_blocker.linear_velocity
    var saved_freeze := escape_blocker.freeze
    escape_blocker.freeze = false
    escape_blocker.global_position = follower.global_position+Vector3(-1.35,0,0)
    escape_blocker.linear_velocity = follower.linear_velocity
    assert(is_zero_approx(Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center)),
        "An occupied escape lane must not create a second avoidable collision")
    # Same threat, but a fast rear rival is still approaching the escape
    # corridor from beyond the old 5.5m scan radius.
    escape_blocker.global_position = follower.global_position+Vector3(-1.35,0,7.0)
    escape_blocker.linear_velocity = Vector3(0,0,-26.0)
    assert(is_zero_approx(Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center)),
        "A fast rear rival must prevent a cut into its passing corridor")
    escape_blocker.freeze = saved_freeze
    escape_blocker.global_position = saved_position
    escape_blocker.linear_velocity = saved_velocity
    # A fast lateral cut crosses the bot's centerline before the
    # prediction horizon. Opposite endpoint signs do not imply safety.
    blocker.linear_velocity.x = -6.0
    assert(Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center) < -1.0,
        "An imminent crossing must trigger yielding even after the projected rival passes the centerline")
    blocker.linear_velocity.x = 1.0
    assert(is_zero_approx(Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center)),
        "A parallel rival moving away does not require defensive weaving")
    blocker.linear_velocity.x = -3.2
    blocker.global_position.y += 5.0
    assert(is_zero_approx(Strategy.side_duel_safe_lane(
        follower,game.racers,0.0,final_center)),
        "A rival on an elevated bridge is not a same-level collision threat")
    blocker.global_position.y -= 5.0
    # start_race starts with every marble frozen for its countdown. The
    # fixture manually enters RACING, so unfreeze this bot before claiming
    # that the actual physics tick should move it.
    follower.freeze = false
    follower.sleeping = false
    follower.ai_traffic_timer = 0.0
    follower.ai_lane_goal = 0.0
    follower.ai_lane_timer = 2.0
    var defender_before: Vector3 = follower.global_position
    var player_before: Vector3 = human.global_position
    follower.drive(1.0/60.0,5.0,0.0,false)
    assert(follower.global_position.is_equal_approx(defender_before) and
        human.global_position.is_equal_approx(player_before),
        "Defensive AI maneuvers cannot teleport any racer")
    await physics_frame
    await physics_frame
    await physics_frame
    # On a winding hill the world-X velocity may initially point right
    # while the centreline itself bends right. The important physical
    # invariant is that the cached steering target yields LEFT *relative
    # to that centreline*. A three-frame absolute-X sign check is false.
    assert(follower.ai_traffic_goal < -1.0 and
        follower.ai_traffic_offset < 0.0,
        "The final-half bot must commit to an inward defensive line")
    assert(follower.linear_velocity.is_finite() and
        follower.global_position.distance_to(defender_before) > 0.001,
        "The new maneuver must use real Godot force integration, not a teleport")
    blocker.global_position.x = final_center+15.0
    # Near a physical guard the new planner must deliberately fall back
    # to the old, already validated obstacle-navigation behavior.
    var gate_z := -30.0
    var gate_center: float = game.track_center_at(gate_z)
    var gate_hint: Dictionary = game.upcoming_hazard(gate_z)
    assert(not gate_hint.is_empty() and float(gate_hint["distance"]) < 3.5,
        "Regression needs a real guard close ahead")
    follower.global_position = Vector3(gate_center,
        game.height_at(gate_z)+0.8,gate_z)
    follower.ai_traffic_timer = 0.0
    follower.ai_lane_timer = 2.0
    follower.ai_lane_goal = 0.0
    follower.drive(0.016,5.0,0.0,false)
    assert(follower.ai_traffic_timer == 0.0,
        "AI must abandon new passing plans beside a real hazard")
    follower.teleport_to_start(Vector3(center,y,0))
    assert(follower.ai_traffic_timer == 0.0 and
        follower.ai_traffic_goal == 0.0 and
        follower.ai_traffic_offset == 0.0,
        "Rematches and recoveries must clear old tactical decisions")
    game.return_to_menu()
    game.queue_free()
    await process_frame
    print("AI_TRAFFIC_PASS: physical overtakes, lateral duel yielding, bridge safety, no teleports, human authority, cached scans")
    quit(0)
