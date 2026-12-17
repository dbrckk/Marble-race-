extends SceneTree
## End-to-end scene regression for human-only arcade pickups and themed courses.
const Items = preload("res://scripts/race_items.gd")
const Art = preload("res://scripts/rare_item_art.gd")

func _verify_crafted_tokens() -> void:
    for effect in 6:
        var legacy: ArrayMesh = Art.build(effect,Items.COLORS[effect])
        var crafted: ArrayMesh = Art.crafted(effect,Items.COLORS[effect])
        assert(crafted != null and crafted != legacy and crafted.get_surface_count() == 1)
        var old_envelope := legacy.get_aabb().grow(0.001)
        assert(old_envelope.encloses(crafted.get_aabb()))
        assert(crafted.get_faces().size() <= 200*3 and crafted.surface_get_array_len(0) <= 420)
        var data: Array = crafted.surface_get_arrays(0)
        var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
        var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
        var faces := [0,0]
        for i in vertices.size():
            if colors[i].a < 0.1:
                assert(is_equal_approx(absf(vertices[i].z),0.394))
                faces[0 if vertices[i].z < 0.0 else 1] += 1
            else:
                assert(absf(vertices[i].z) <= 0.3881,
                    "The authored shell cannot cross the original glyph planes")
        assert(faces[0] >= 3 and faces[0] == faces[1])

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://test_arcade_items.cfg"
    game.career.unlocked = 3
    _verify_crafted_tokens()
    game.set_graphics_quality(1)
    for track in range(3):
        assert(game.set_track(track),"Course selection must succeed")
        assert(game.race_items.items.size() == 4,"Each race needs exactly four sparse pickups")
        assert(game.board.get_node_or_null("World_"+[
            "WOODLAND_WORKSHOP","GLACIER_PASS","EMBER_FORGE"][track]) != null,
            "A distinct biome must be instanced for every course")
        var crest_count := 0
        for section in game.board.get_children():
            for child in section.get_children():
                if child.name.begins_with("RideableCrest_"):
                    crest_count += 1
        assert(crest_count == (1 if track == 0 else 3),
            "Each track must have a distinct physical relief budget")
        game.start_race("Grip Tape")
        game.race_items.reset_round()
        var pickup: Node3D = game.race_items.items[0]
        var authored_center: Vector3 = pickup.global_position
        var shell := pickup.get_node("EffectCrystal") as MeshInstance3D
        var art: ArrayMesh = shell.mesh
        var item_label: Label3D = pickup.get_node("ImmediateEffectLabel")
        var label_text := item_label.text
        assert(shell.material_override is ShaderMaterial and pickup.get_child_count() == 2)
        assert(shell.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        game.set_graphics_quality(0)
        assert(shell.mesh != art and shell.material_override is StandardMaterial3D)
        game.set_graphics_quality(2)
        assert(shell.mesh == art and item_label.text == label_text and
            pickup.global_position.is_equal_approx(authored_center))
        game.set_graphics_quality(1)

        game.race_items._animate_pickup(pickup,0,0.5)
        assert(pickup.global_position.is_equal_approx(authored_center) and absf(shell.position.y) > 0.05,
            "The moving jewel must not move its physical collection sphere")
        var ai: RigidBody3D = game.racers[0]
        var human: RigidBody3D = game.player
        ai.global_position = pickup.global_position
        human.global_position = Vector3(0.0,game.height_at(10.0)+0.7,10.0)
        var held_shell := shell.transform
        game.race_items.tick(0.016,game.racers,game.net)
        game.race_items.tick(0.016,game.racers,game.net)
        assert(shell.transform == held_shell,
            "Repeated physics ticks no longer push an invisible intermediate pose")
        game.race_state = "RACING"
        game.race_items._process(0.032)
        assert(is_equal_approx(shell.position.y,sin(game.race_items.clock*2.5)*0.16) and
            is_equal_approx(shell.rotation.y,sin(game.race_items.clock*1.65)*0.52) and
            pickup.global_position == authored_center,
            "Render samples the latest completed physics phase at the unchanged pickup location")
        assert(game.race_items.used.is_empty(),"AI may not collect rare items")
        assert(game.race_items.activation_remaining == 0.0 and not game.race_items.pulse_ring.visible)
        human.global_position = pickup.global_position
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.size() == 1,"Local human must instantly collect")
        assert(not pickup.visible,"Collected solo pickup must disappear")
        assert(game.ui.toast_remaining > 0.0,"Local pickup must show clear feedback")
        var local_kind: String = game.race_items.kind_at(0,track)
        if local_kind != "pulse":
            var visual: MeshInstance3D = game.race_items.activation_mesh
            assert(visual.visible and game.race_items.activation_kind == local_kind and (
                visual.mesh.get_surface_count() == 1 and visual.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
            var origin := visual.global_position
            human.global_position += Vector3(0.45,0.0,-4.0)
            game.race_items._process(0.10)
            if local_kind == "turbo":
                assert(visual.global_position.distance_to(human.global_position) < 0.2)
            else:
                assert(visual.global_position.y > origin.y+0.2 and is_equal_approx(visual.global_position.z,origin.z))
            game.set_graphics_quality(0)
            assert(not visual.visible)
            game.set_graphics_quality(1)
            assert(visual.visible)
            game.race_items._process(game.race_items.ACTIVATION_DURATION)
            assert(not visual.visible)
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.size() == 1,"Pickup must be single-use per human")
        # The pickup sphere must be crossed continuously even when both
        # physics endpoints are outside it (a grazing, high-speed line).
        game.race_items.reset_round()
        var center: Vector3 = pickup.global_position
        var was_frozen: bool = human.freeze
        human.freeze = false
        human.linear_velocity = Vector3(0,0,-24.0)
        human.global_position = center+Vector3(1.74,0,0.42)
        game.race_items.tick(0.03,game.racers,game.net)
        assert(game.race_items.used.is_empty())
        human.global_position = center+Vector3(1.74,0,-0.42)
        game.race_items.tick(0.03,game.racers,game.net)
        assert(game.race_items.used.size() == 1,
            "A fast continuous grazing crossing must collect the item")
        if local_kind == "pulse":
            game.ui.show_item_pickup("pulse",1 << ai.racer_id)
            assert(game.ui.checkpoint_label.text.contains("1 HIT"))
        # The solo steady dash restores a bounded, actually missing charge.
        game.race_items.reset_round()
        var dash_index: int = posmod(3-track,4)
        game.boost_energy = 0.20
        human.global_position = game.race_items.items[dash_index].global_position
        game.race_items.tick(0.016,game.racers,game.net)
        assert(is_equal_approx(game.boost_energy,0.52))
        assert(game.ui.checkpoint_label.text.contains("+32% BOOST"))
        game.race_items.tick(0.016,game.racers,game.net)
        assert(is_equal_approx(game.boost_energy,0.52),"A used dash cannot recharge twice")
        game.race_items.reset_round()
        game.boost_energy = 0.95
        human.global_position = game.race_items.items[dash_index].global_position
        game.race_items.tick(0.016,game.racers,game.net)
        assert(is_equal_approx(game.boost_energy,1.0))
        assert(game.ui.checkpoint_label.text.contains("+5% BOOST"))
        human.freeze = was_frozen
        # Emulate the authenticated dedicated-server slot: AI cannot collect,
        # accepted remote-controlled human can. Never trust a client-side flag.
        game.net.role = "server"
        game.net.joined_slots = {2:human.racer_id}
        human.network_controlled = true
        game.race_items.reset_round()
        assert(game.race_items.used.is_empty())
        ai.global_position = game.race_items.items[1].global_position
        human.global_position = Vector3(0,game.height_at(10)+1,10)
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.is_empty(),"Dedicated server must reject AI collection")
        human.global_position = game.race_items.items[1].global_position
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.size() == 1,"Dedicated server must apply human pickup")
        assert(game.race_items.items[1].visible,
            "Online items remain claimable independently by other human peers")
        var online_center: Vector3 = game.race_items.placement_at(1,track,game.built_variation,false)
        assert(game.race_items.items[1].position.is_equal_approx(online_center),
            "Server pickup center must remain at the shared authored coordinates")
        # Two authenticated humans can overlap the same shared collectible
        # on one tick; neither should lose its independently owned claim.
        game.race_items.reset_round()
        game.net.joined_slots = {2:human.racer_id,3:ai.racer_id}
        ai.network_controlled = true
        var shared_pickup: Node3D = game.race_items.items[1]
        human.global_position = shared_pickup.global_position
        ai.global_position = shared_pickup.global_position
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.has("1:%d" % human.racer_id) and
            game.race_items.used.has("1:%d" % ai.racer_id) and
            game.race_items.used.size() == 2,
            "Both authenticated racers must collect a shared item in the same tick")
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.used.size() == 2)
        ai.network_controlled = false
        game.net.joined_slots = {2:human.racer_id}
        # A server-authored notification hides only the client's own pickup
        # and surfaces audio/HUD confirmation without running client physics.
        game.net.role = "client"
        game.net.match_running = true
        game.race_state = "RACING"
        game.race_items.reset_round()
        var effect: String = game.race_items.kind_at(1,track)
        game.net._rare_item_notice(1,"invalid")
        assert(game.race_items.items[1].visible)
        game.net._rare_item_notice(1,"pulse" if effect != "pulse" else "turbo")
        assert(game.race_items.items[1].visible)
        game.net._rare_item_notice(1,effect)
        assert(not game.race_items.items[1].visible,
            "Online recipient must see its already-claimed pickup disappear")
        assert(game.ui.toast_remaining > 0.0,
            "Online recipient must see instant item feedback")
        assert(game.race_items.pulse_remaining > 0.0 if effect == "pulse" else (
            game.race_items.activation_kind == effect and game.race_items.activation_mesh.visible))
        if effect == "stabilizer":
            human.global_position += Vector3(0.8,0.0,-4.0)
            game.set_graphics_quality(0)
            game.race_items._process(0.10)
            assert(game.race_items.active_speed_item() == 3 and not game.race_items.activation_mesh.visible)
            game.set_graphics_quality(1)
            assert(game.race_items.activation_mesh.global_position.distance_to(human.global_position) < 0.2)
        var sound_channel: int = game.audio.current_channel
        var effect_progress: float = game.race_items.pulse_remaining if effect == "pulse" else game.race_items.activation_remaining
        game.net._rare_item_notice(1,effect)
        assert(game.audio.current_channel == sound_channel)
        assert(effect_progress == (game.race_items.pulse_remaining if effect == "pulse" else game.race_items.activation_remaining))
        game.net.match_running = false
        game.net.role = "offline"
        game.net.joined_slots.clear()
        game.return_to_menu()
        assert(not game.race_items.activation_mesh.visible and not game.race_items.pulse_ring.visible)
        assert(game.race_items.active_speed_item() == -1)
    # A third solo layout substitutes one of its existing four items.
    # Check all three biomes without changing their multiplayer identities.
    for track in range(3):
        assert(game.set_track(track))
        game.race_variation = 2
        game.start_race("Grip Tape")
        var index: int = posmod(3-track,4)
        var item: Node3D = game.race_items.items[index]
        assert(game.race_items.items.size() == 4)
        assert(game.race_items.current_effect(index) == 4)
        assert(item.get_node("ImmediateEffectLabel").text == "SLINGSHOT")
        assert(item.get_node("EffectCrystal").mesh.get_surface_count() == 1)
        var human: RigidBody3D = game.player
        var rival: RigidBody3D = game.racers[0]
        human.freeze = false
        rival.freeze = false
        human.global_position = item.global_position
        rival.global_position = item.global_position+Vector3(0,0,-2.0)
        game.race_items.tick(0.016,game.racers,game.net)
        assert(game.race_items.activation_kind == "slingshot")
        assert(game.race_items.active_speed_item() == 4)
        assert(game.ui.checkpoint_label.text.contains("PERFECT DRAFT"))
        assert(is_equal_approx(game.race_items.last_slingshot_strength,1.0))
        assert(game.audio.pickup_cues.has("slingshot"))
        game.net.role = "client"
        game.race_items.reset_round()
        assert(game.race_items.current_effect(index) == 3)
        assert(item.get_node("ImmediateEffectLabel").text == "STEADY DASH")
        game.net.role = "offline"
        game.return_to_menu()
    # Aegis replaces the steady dash only in the second solo variant.
    game.set_track(2)
    game.race_variation = 1
    game.start_race("Grip Tape")
    game.race_state = "RACING"
    var human: RigidBody3D = game.player
    human.freeze = false
    var items: Node3D = game.race_items
    assert(items.current_effect(1) == 5)
    assert(items.items[1].get_node("ImmediateEffectLabel").text == "AEGIS")
    human.global_position = items.items[1].global_position
    items.tick(0.016,game.racers,game.net)
    assert(items.has_aegis() and items.active_speed_item() == 5)
    assert(is_equal_approx(items.aegis_fraction(),1.0))
    items.clock += 2.5
    assert(is_equal_approx(items.aegis_fraction(),0.5))
    game.set_graphics_quality(0)
    assert(not items.aegis_mesh.visible and items.has_aegis())
    assert(is_equal_approx(items.aegis_fraction(),0.5),
        "Economy must preserve the real protection timer")
    game.set_graphics_quality(1)
    assert(items.aegis_mesh.visible)
    assert(not items.consume_aegis(game.racers[0]))
    var mechanic: Node3D = game.course_mechanics
    human.global_position = mechanic.zones[0].global_position+Vector3.UP*0.75
    mechanic.race_clock = 0.1
    mechanic.tick(0.016,game.racers,game.net)
    assert(not items.has_aegis() and not items.aegis_mesh.visible)
    assert(items.aegis_fraction() == 0.0)
    assert(mechanic.last_burst.has("0:%d" % human.racer_id),
        "Absorbing a real eruption must still consume its physical event")
    assert(not items.consume_aegis(human),"Protection cannot be reused")
    items.reset_round()
    human.global_position = items.items[1].global_position
    items.tick(0.016,game.racers,game.net)
    items.clock += 5.01
    items._process(0.016)
    assert(not items.has_aegis() and not items.aegis_mesh.visible)
    game.net.role = "client"
    items.reset_round()
    assert(items.current_effect(1) == 3 and not items.has_aegis())
    game.net.role = "offline"
    game.return_to_menu()
    print("ARCADE_ITEMS_AND_WORLDS_PASS:")
    game.queue_free()
    await process_frame
    quit()
