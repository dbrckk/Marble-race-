extends SceneTree
## Boost ignition VFX regression: a fresh boost press on the ground emits one
## pooled cyan ripple at the real floor contact (shared three-instance batch,
## one floor probe), never restacks while held, and is skipped while airborne
## or in Economy without touching the boost state or physics.
const AIR = preload("res://scripts/airtime_director.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_boost_vfx_career.cfg"
    # The persisted video preference can come from another process sharing the
    # user directory (Economy=0): pin a known profile without saving it.
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()
    assert(stage.graphics_quality == 1,"Boost VFX test needs the Balanced profile first")
    stage.set_process(false)
    stage.set_physics_process(false)
    stage.return_to_menu()
    assert(stage.set_track(0))
    stage.start_race("Grip Tape")
    stage.race_state = "RACING"
    stage.player.freeze = false
    var flight = stage.airtime
    var player: RigidBody3D = stage.player
    for frame in range(4):
        await physics_frame
    assert(flight.ripple.multimesh.instance_count == 3,
        "Boost ignition must reuse the pooled ripple batch without a new draw call")
    var z := -15.0
    var ground_point := Vector3(stage.track_center_at(z),stage.height_at(z)+0.48,z)
    player.linear_velocity = Vector3.ZERO
    player.global_position = ground_point
    flight.reset_round()

    # A fresh press on a confirmed floor contact: one probe, one pooled ring.
    var probes_before: int = flight.physics_probes
    stage.change_boost(true)
    assert(stage.boosting,"Boost must still ignite when charge is available")
    assert(flight.physics_probes == probes_before+1,
        "Ignition probes the real floor exactly once")
    assert(flight.ripple_transition[0] == AIR.BOOST_IGNITION,
        "Ground ignition emits the pooled cyan ring")
    assert(is_equal_approx(flight.ripple_lifetime[0],AIR.BOOST_PULSE_LIFETIME))
    assert(flight.ripple_age[0] > 0.0 and flight.ripple_age[0] <= AIR.BOOST_PULSE_LIFETIME)
    var age_before: float = flight.ripple_age[0]
    flight.advance_visuals(0.10)
    assert(flight.ripple_age[0] < age_before,"The ignition ring expands and fades on the shared clock")
    # Keeping boost held never restacks rings or re-probes the floor.
    var head: int = flight.ripple_head
    var probes_held: int = flight.physics_probes
    stage.change_boost(true)
    assert(flight.ripple_head == head and flight.physics_probes == probes_held,
        "Only a fresh press ignites a new ring")

    # Economy keeps the boost but skips the decorative ring.
    stage.change_boost(false)
    stage.graphics_setting = 0
    stage.graphics_quality = 0
    stage._apply_graphics_quality()
    flight.reset_round()
    head = flight.ripple_head
    stage.change_boost(true)
    assert(stage.boosting and flight.ripple_head == head,
        "Economy keeps boost while skipping the ripple")
    stage.change_boost(false)
    stage.graphics_setting = 1
    stage.graphics_quality = 1
    stage._apply_graphics_quality()

    # A real airborne marble (no floor inside the probe ray) receives no ring.
    flight.reset_round()
    player.linear_velocity = Vector3.ZERO
    player.global_position = Vector3(stage.track_center_at(z),stage.height_at(z)+4.5,z)
    head = flight.ripple_head
    flight.boost_ignite(player)
    assert(flight.ripple_head == head,
        "Airborne ignition cannot paint a ring on an invented floor")

    # The ring expires and hides itself after its lifetime.
    player.global_position = ground_point
    flight.reset_round()
    stage.change_boost(true)
    assert(flight.ripple_age[0] > 0.0)
    for step in range(12):
        flight.advance_visuals(0.05)
    assert(is_zero_approx(flight.ripple_age[0]),"The ignition ring must expire")

    print("BOOST_VFX_PASS: pooled ground-only boost ignition ripple, economy and airborne guards")
    stage.queue_free()
    await process_frame
    quit(0)
