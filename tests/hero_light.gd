extends SceneTree
## Hero spotlight regression: one shadowless, biome-tinted SpotLight3D pools a
## soft disc of light on the deck around the live player marble. Off in
## Economy and outside an active race, snapped on activation, eased while
## racing, retinted per biome; never allocates a shadow map.

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_hero_light_career.cfg"
    stage.career.unlocked = 3
    stage.set_process(false)
    stage.set_physics_process(false)
    var light: SpotLight3D = stage.hero_light
    assert(is_instance_valid(light) and light.name == "PlayerHeroSpot")
    assert(light.get_parent() == stage and light.top_level == false)
    assert(not light.shadow_enabled,"The hero spot must never allocate a shadow map")
    assert(not light.visible and light.light_energy == 0.0,"The hero spot stays hidden in the menu")

    # Economy: no hero light even while racing.
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    assert(stage.hero_light_energy == 0.0)
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage._update_hero_light(0.1)
    assert(not light.visible and light.light_energy == 0.0,"Economy skips the hero spot")

    # Balanced during a race: snaps to the marble, then follows smoothly.
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    var player: RigidBody3D = stage.player
    var anchor := Vector3(stage.track_center_at(-20.0),stage.height_at(-20.0)+0.48,-20.0)
    player.global_position = anchor
    stage._update_hero_light(0.05)
    assert(light.visible,"Balanced racing shows the hero spot")
    assert(is_equal_approx(light.light_energy,stage.hero_light_energy),
        "The active spot uses the tiered hero energy")
    assert(light.light_energy > 0.5)
    assert(light.global_position.distance_to(anchor + stage.HERO_LIGHT_OFFSET) < 0.01,
        "Activation snaps so the pool never sweeps in from the menu")
    var snapped: Vector3 = light.global_position
    # It looks down and slightly ahead of the marble (forward is -Z).
    var forward: Vector3 = -light.global_transform.basis.z
    assert(forward.y < -0.5,"The spot must aim down at the deck")
    assert(forward.z < 0.0,"The spot aims ahead of the marble along the track")
    player.global_position = anchor + Vector3(0.0,0.0,-3.0)
    stage._update_hero_light(0.12)
    var moved: Vector3 = light.global_position
    assert(moved.z < snapped.z - 0.1,"The spot starts following the marble")
    assert(moved.distance_to(snapped) < 2.0,"The follow is eased, not a teleport")
    # Choosing a locked or live-state track is not needed: assert the retint
    # directly through the quality path after returning to results.
    stage.player.finished = true
    stage._update_hero_light(0.1)
    assert(not light.visible and light.light_energy == 0.0,
        "A finished racer releases the hero spot")
    stage.player.finished = false
    stage.player.eliminated = true
    stage._update_hero_light(0.1)
    assert(not light.visible,"An eliminated racer releases the hero spot")
    stage.player.eliminated = false
    stage.race_state = "MENU"
    stage._update_hero_light(0.1)
    assert(not light.visible,"The showroom keeps the hero spot hidden")

    # Biome retint + Ultra boost through the existing quality path.
    stage.race_state = "RESULTS"
    assert(stage.set_track(1))
    assert(light.light_color == Color("#cfefff"))
    assert(is_equal_approx(stage.hero_light_energy,0.85))
    assert(stage.set_track(2))
    assert(light.light_color == Color("#ffd8b0"))
    assert(is_equal_approx(stage.hero_light_energy,1.15))
    stage.graphics_setting = 2
    stage.graphics_quality = 2
    stage._apply_graphics_quality()
    assert(is_equal_approx(stage.hero_light_energy,1.15 * 1.08))
    # Countdown is an active state too: the pool is already on the grid.
    stage.start_race("Grip Tape")
    stage.race_state = "COUNTDOWN"
    stage._update_hero_light(0.05)
    assert(light.visible and is_equal_approx(light.light_energy,1.15 * 1.08))

    print("HERO_LIGHT_PASS: shadowless hero spot, Economy/menu/finish guards, snap then ease, biome retint, Ultra boost")
    stage.queue_free()
    await process_frame
    quit(0)
