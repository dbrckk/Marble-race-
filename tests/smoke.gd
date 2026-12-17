extends SceneTree
## Deterministic smoke checks run by Godot on CI, no graphics or network required.

func _initialize() -> void:
    call_deferred("_run_checks")

func _run_checks() -> void:
    var scene = load("res://scenes/main.tscn")
    assert(scene != null, "Main scene not importable")
    var race = scene.instantiate()
    root.add_child(race)
    await process_frame
    assert(is_instance_valid(race.camera), "Missing camera")
    assert(is_instance_valid(race.board), "Missing 3D track")
    assert(race.moving_obstacles.size() >= 10, "Expected animated paddles and hammers")
    var spinning := 0
    var swinging := 0
    var clockwork = preload("res://scripts/mechanism_art.gd")
    for motor in race.moving_obstacles:
        var kind: String = str(motor.get_meta("motion_kind",""))
        if kind in ["spinner","hammer"]:
            for golden in [true,false]:
                var label := "ClockworkBrassBatch" if golden else "ClockworkGraphiteBatch"
                var art := motor.get_node_or_null(label) as MeshInstance3D
                assert(art != null and art.mesh is ArrayMesh)
                assert(art.mesh == clockwork.clockwork_mesh(kind,golden))
                assert(art.mesh.get_surface_count() == 1 and
                    art.mesh.get_aabb().size.length() > 0.1)
                assert(art.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
                assert(art.get_child_count() == 0,
                    "Baked metalwork cannot introduce a physical collider")
        if kind == "spinner":
            spinning += 1
            var section: Node3D = motor.get_parent()
            var baked: MeshInstance3D = section.get_node_or_null("OpeningObstacleArt") as MeshInstance3D
            if baked == null:
                baked = section.get_node_or_null("FinalObstacleArt") as MeshInstance3D
            if baked != null:
                assert(baked.spinner_radius > 3.5 and baked.mesh is ArrayMesh,
                    "Baked opening/final artwork must include the actual spinner sweep")
            else:
                var ring := section.get_node_or_null("SpinnerSweepGuide_Batch") as MeshInstance3D
                assert(ring != null and ring.mesh is ArrayMesh and ring.visible,
                    "Every ordinary spinner must have a terrain-conforming warning ring")
            var stripe_batches := 0
            for child in motor.get_children():
                var marks := child.get_node_or_null("InlaidHazardStripeBatch") as MultiMeshInstance3D
                if marks != null:
                    stripe_batches += 1
                    assert(marks.multimesh.instance_count == 6 and
                        marks.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
            assert(stripe_batches == 2, "Both rotating spokes need their six batched inlays")
        elif motor.get_meta("motion_kind","") == "hammer":
            swinging += 1
    assert(spinning >= 5 and swinging >= 5, "Five matching paddles and hammers needed")
    # Ground telegraphs must be visible but must never add collision bodies.
    # Guides may be nested under course sections; inspect the scene tree
    # recursively rather than assuming the course builder's parent layout.
    var spinner_guides := 0
    var hammer_guides := 0
    var pending: Array[Node] = [race.board]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        if node.name.begins_with("SpinnerSweepGuide_"):
            spinner_guides += 1
            assert(node is MeshInstance3D, "Spinner guide cannot collide")
            var guide_mesh := node as MeshInstance3D
            assert(guide_mesh != null and guide_mesh.mesh is ArrayMesh and
                guide_mesh.mesh.get_surface_count() == 1,
                "Spinner warning must use one baked surface")
            assert(guide_mesh != null and guide_mesh.visible,
                "Spinner warning hidden")
        elif node.name == "HammerSweepWarning":
            hammer_guides += 1
            assert(node is MeshInstance3D, "Hammer guide cannot collide")
            var hammer_mesh := node as MeshInstance3D
            assert(hammer_mesh != null and hammer_mesh.mesh is ArrayMesh and
                hammer_mesh.mesh.get_surface_count() == 1,
                "Hammer warning must use one terrain-conforming painted surface")
            assert(hammer_mesh != null and hammer_mesh.visible,
                "Hammer warning hidden")
        for child in node.get_children():
            pending.append(child)
    assert(spinner_guides >= spinning-2 and spinner_guides <= spinning,
        "One warning batch per ordinary spinner; opening/final sweeps are already baked")
    assert(hammer_guides >= swinging, "Missing hammer sweep warnings")
    var course_fx = race.board.get_node_or_null("PolishedToyDetails")
    assert(course_fx != null, "Missing checkpoint effects")
    course_fx.pulse_checkpoint(0)
    assert(course_fx.checkpoint_flashes[0] > 1.0, "Checkpoint flash not triggered")
    assert(ResourceLoader.exists("res://assets/audio/sfx/metal_hit_1.ogg"), "Metal impact sound missing")
    var props: Node = race.board.get_node_or_null("ModularBrassAndSilkDressing")
    assert(props != null, "Missing v0.7 scenery")
    var flag_count := 0
    var side_labels := 0
    for child in props.get_children():
        if child.name.begins_with("AnimatedSilkPennant"):
            flag_count += 1
        if child.name.begins_with("SectionMarker"):
            side_labels += 1
        assert(not child is CollisionObject3D, "Decorative art cannot change collisions")
    assert(flag_count == 6 and side_labels == 6, "Expected six flags and six section indicators")
    assert(ResourceLoader.exists("res://shaders/race_flag.gdshader"), "Missing animated-flag shader")
    var track_surface: Node3D = race.board.get_node_or_null("InstancedTrackSurface")
    assert(is_instance_valid(track_surface), "Missing v0.10 instanced track")
    assert(track_surface.original_mesh_count == 646, "180 planks + 106 rails (two shortcut portals) + 360 inlays")
    assert(track_surface.get_batch_count() <= 10, "Track surface must retain the instancing budget")
    for batch in track_surface.get_children():
        assert(batch is MultiMeshInstance3D, "Track decoration must be drawn with GPU instancing")
        assert(not batch is CollisionObject3D, "Track rendering must not introduce new colliders")
    var fx_lines := 0
    for decoration in course_fx.get_children():
        if decoration.name.begins_with("LanePaintInstanced_"):
            fx_lines += 1
    assert(fx_lines == 2, "Road markings should use two GPU batches")
    for name in ["oak_albedo","oak_normal","lacquer_micro"]:
        var texture := load("res://assets/textures/%s.png" % name) as Texture2D
        assert(texture != null and texture.get_image().has_mipmaps(),
            "Track texture requires imported mip levels: %s" % name)

    var finish: Node3D = race.board.get_node_or_null("PremiumObstacleFinishes")
    assert(finish != null, "Missing v0.8 obstacle detailing")
    var opening: MeshInstance3D = race.board.get_node("Course_01/OpeningObstacleArt")
    var final_art: MeshInstance3D = race.final_obstacle_art
    var batched_pegs: int = opening.peg_count+final_art.peg_count
    assert(finish.post_count+batched_pegs >= 85, "Pegs must have batched art")
    assert(finish.block_count+opening.obstacle_count+final_art.obstacle_count-batched_pegs >= 20,
        "Box obstacles must have batched art")
    for detail in finish.get_children():
        assert(detail is MultiMeshInstance3D, "Obstacle details must remain GPU-instanced")
        assert(not detail is CollisionObject3D, "Obstacle art must not affect collisions")
    assert(finish.get_child_count() == 4, "Exactly four artwork batches expected")
    assert(ResourceLoader.exists("res://assets/audio/sfx/bumper_soft.ogg"), "Missing original bump audio")
    assert(ResourceLoader.exists("res://assets/audio/sfx/bumper_hard.ogg"), "Missing stronger bump audio")
    assert(race.ui.fps_label != null and race.ui.quality_button != null, "Graphics controls absent")
    race.set_graphics_quality(0)
    assert(not race.primary_light.shadow_enabled, "Economy should disable primary shadows")
    assert(not track_surface.get_node("GrooveInlays").visible, "Economy must disable tiny engraving details")
    assert(race.camera.far <= 90.0, "Economy should cull remote geometry")
    assert(not finish.visible, "Economy should hide decorative batches")
    race.set_graphics_quality(2)
    assert(race.primary_light.shadow_enabled and finish.visible, "Ultra graphics preset did not apply")
    assert(race.get_viewport().msaa_3d == Viewport.MSAA_2X, "Ultra MSAA visual smoothing must be active")
    assert(track_surface.get_node("GrooveInlays").visible, "Ultra should keep detail")
    assert(race.camera.far > 140.0, "Ultra should provide a deep sight line")
    race.set_graphics_quality(1)
    var sound_on_start: bool = race.audio.enabled
    race.audio.toggle_sound()
    var settings := ConfigFile.new()
    assert(settings.load("user://marble_settings.cfg") == OK, "Missing persisted user preferences")
    assert(int(settings.get_value("video","quality",-1)) == 1, "Audio toggle must retain graphics settings")
    assert(bool(settings.get_value("audio","enabled",sound_on_start)) != sound_on_start,
        "Sound setting not stored")
    race.audio.toggle_sound()
    var previously_visible: bool = race.show_fps
    assert(race.toggle_fps_overlay() != previously_visible, "FPS monitor toggle failed")
    race.toggle_fps_overlay()

    assert(race.race_state == "MENU", "Should start on title screen")
    assert(race.workshop_lamps.size() >= 8, "Workshop lights missing")
    assert(race.audio.spatial_channels.size() == 7, "Impact audio channels missing")
    assert(is_instance_valid(race.audio.mechanism), "Spatial mechanical sound missing")
    assert(is_instance_valid(race.contact_shadows), "Batch shadows missing")
    race.start_race("Lead Core")
    await process_frame
    assert(race.racers.size() == race.MARBLE_COUNT, "Configured racers must spawn")
    assert(race.racers[0].mesh == null and race.rival_render.pools.size() == 2,
        "Opponents must use the two instanced glass meshes instead of individual draw objects")
    assert(race.rival_render.pools[0].visible_instance_count > 0,"Glass must appear on the grid")
    assert(race.racers[0].physics_material_override == race.racers[1].physics_material_override,
        "Regular racers should share the same immutable physics material")
    assert(is_instance_valid(race.player), "Missing controlled racer")
    assert(race.player.is_player, "Wrong player identity")
    var hero: ShaderMaterial = race.player.glass_material
    assert(hero.get_shader_parameter("race_hero") and hero.get_shader_parameter("has_inclusion_atlas"))
    var glass_atlas: Texture2D = hero.get_shader_parameter("inclusion_atlas")
    var inclusion_map := glass_atlas.get_image()
    assert(inclusion_map.get_size() == Vector2i(256,128) and inclusion_map.has_mipmaps())
    for y in range(inclusion_map.get_height()):
        assert(inclusion_map.get_pixel(0,y) == inclusion_map.get_pixel(255,y))
    var old_style: int = race.career.selected_style
    var shell: CollisionShape3D = race.player.collision
    var material := race.player.physics_material_override as PhysicsMaterial
    for style in range(5):
        race.player.apply_player_style(style)
        assert(hero.get_shader_parameter("inclusion_atlas") == glass_atlas)
        assert(hero.get_shader_parameter("earned_finish") == style)
        assert(hero.get_shader_parameter("base_color") == race.player.PLAYER_STYLE_BASE[style])
        assert(race.player.collision == shell and race.player.physics_material_override == material)
    race.player.apply_player_style(old_style)
    race.player.set_render_quality(0)
    assert(not hero.get_shader_parameter("has_inclusion_atlas"))
    assert(hero.get_shader_parameter("inclusion_atlas") == null)
    race.player.set_render_quality(1)
    assert(hero.get_shader_parameter("has_inclusion_atlas"))
    hero.set_shader_parameter("skin_radiance",1.0)
    race.player.refresh_inclusions()
    assert(not hero.get_shader_parameter("has_inclusion_atlas"))
    hero.set_shader_parameter("skin_radiance",0.0)
    race.player.refresh_inclusions()
    assert(hero.get_shader_parameter("has_inclusion_atlas"))
    for batch: MultiMeshInstance3D in race.rival_render.get_children():
        var rival_material := batch.material_override as ShaderMaterial
        assert(rival_material.get_shader_parameter("instanced_rivals"))
        assert(not rival_material.get_shader_parameter("has_inclusion_atlas"))
    print("MARBLE_INCLUSIONS_PASS: one mipmapped hero atlas, five original palettes, no rival atlas or physics change")
    assert(race.contact_shadows.pool.visible_instance_count == race.MARBLE_COUNT, "One ground shadow per racer required")
    var first: RigidBody3D = race.racers[0]
    var original_pose := first.global_position
    first.global_position += Vector3.UP*5.0
    race.contact_shadows.update_shadows()
    assert(race.contact_shadows.pool.visible_instance_count == race.MARBLE_COUNT-1,
        "An entirely faded shadow must not occupy a render slot")
    var deck: Node3D = race.shortcut_route.decks[14]
    first.global_position = deck.global_position+deck.global_basis.y*0.67
    race.contact_shadows.update_shadows()
    assert(race.contact_shadows.pool.visible_instance_count == race.MARBLE_COUNT)
    var shadow_pose: Transform3D = race.contact_shadows.shadow_pose(
        race,race.shortcut_route,first.global_position)
    var expected_top: float = deck.global_position.y+(
        0.28-deck.global_basis.y.x*(first.global_position.x-deck.global_position.x)-
        deck.global_basis.y.z*(first.global_position.z-deck.global_position.z))/deck.global_basis.y.y
    assert(absf(shadow_pose.origin.y-expected_top-0.065) < 0.001 and
        shadow_pose.basis.z.normalized().dot(deck.global_basis.y) > 0.999,
        "A bridge shadow must follow the actual raised deck, not the main track below")
    first.global_position = original_pose
    race.contact_shadows.update_shadows()
    assert(is_instance_valid(race.ui.course_progress), "Race progress bar missing")
    assert(race.ui.touch_controls.boost_percent == 100, "Fresh race must show full boost")
    assert(race.player.mass > 1.0, "Lead Core perk did not affect real physics")
    assert(race.player_rank() >= 1 and race.player_rank() <= race.MARBLE_COUNT, "Invalid leaderboard")
    var seen = {}
    for marble in race.racers:
        var p = str(marble.position)
        assert(not seen.has(p), "Overlapping starting marbles")
        seen[p] = true
        assert(marble.position.y > race.height_at(marble.position.z), "Marble below track")
    race.countdown = 0.01
    for frame in range(40):
        await physics_frame
        await process_frame
    assert(race.race_state == "RACING", "Countdown never finished")
    var active = 0
    for marble in race.racers:
        if marble.linear_velocity.length() > 0.01:
            active += 1
    assert(active > 0, "Rigidbodies did not start moving")
    assert(race.kinetic_time > 0.0, "Moving obstacle animation not advanced")
    var previous_mode = race.cam_mode
    race.cycle_camera()
    assert(race.cam_mode != previous_mode, "Camera change not registered")
    race.change_boost(true)
    await process_frame
    assert(race.boosting, "Boost controls do not work")
    assert(race.audio.spatial_channels[0] is AudioStreamPlayer3D, "Impacts must be positional")
    var locator: Control = race.ui.player_locator
    locator.refresh(0.2)
    assert(locator.is_visible_in_tree() and locator.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "The fixed-size locator must follow the local driver without capturing touch")
    assert(locator.screen_center.is_equal_approx(race.camera.unproject_position(race.player.global_position)),
        "The cue must land on the projected marble even after changing camera")
    race.change_boost(false)
    race.return_to_menu()
    assert(race.race_state == "MENU", "Menu return failed")
    assert(race.contact_shadows.pool.visible_instance_count == 0, "Menu should release race shadows")
    assert(not locator.is_visible_in_tree(),"The player locator must be hidden outside the race")
    print("SMOKE_PASS: 30 racers, 646 GPU-instanced track parts, AA/LOD profiles, cached geometry, audio, controls")
    race.queue_free()
    for i in range(4):
        await process_frame
    quit(0)
