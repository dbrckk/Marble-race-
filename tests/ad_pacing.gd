extends SceneTree
## Interstitial pacing regression: pure arithmetic policy plus the fail-closed
## bridge seam. Without native SDK, consent and unit id no interstitial may
## show; leaving a completed solo race results screen only advances the
## counter (app relaunch cannot farm breaks, session counters reset).
const AdPacing = preload("res://scripts/ad_pacing.gd")
const Bridge = preload("res://scripts/monetization_bridge.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var pace = AdPacing.new()
    assert(not pace.eligible(),"A fresh session has no interstitial eligible")
    pace.note_finished_solo_race()
    pace.note_finished_solo_race()
    assert(not pace.eligible(),"Two finished solo races are not a break yet")
    pace.note_finished_solo_race()
    assert(pace.eligible(),"The third finished solo race makes the break eligible")
    pace.note_elapsed(120.0)
    assert(pace.eligible(),"Time before the first break does not block it")
    pace.note_shown()
    assert(pace.shown_this_session == 1 and pace.completed_since_eligible == 0)
    assert(not pace.eligible(),"Showing resets the race counter and the gap timer")
    # Non-finite or negative deltas never advance the gap timer.
    var guard = AdPacing.new()
    guard.note_elapsed(NAN)
    guard.note_elapsed(-50.0)
    guard.note_elapsed(INF)
    assert(guard.seconds_since_shown == 9999.0)
    for i in range(3):
        pace.note_finished_solo_race()
    pace.note_elapsed(179.0)
    assert(not pace.eligible(),"The three-minute gap still blocks a second interstitial")
    pace.note_elapsed(1.0)
    assert(pace.eligible(),"Once the gap has elapsed the next completed break is eligible")
    # Hard per-session cap: relaunching resets it, a single launch cannot.
    pace = AdPacing.new()
    for slot in range(AdPacing.MAX_PER_SESSION):
        for i in range(AdPacing.EVERY_COMPLETED):
            pace.note_finished_solo_race()
        pace.note_elapsed(AdPacing.MIN_GAP_SECONDS)
        assert(pace.eligible(),"Each capped slot must be reachable")
        pace.note_shown()
    for i in range(AdPacing.EVERY_COMPLETED):
        pace.note_finished_solo_race()
    pace.note_elapsed(999.0)
    assert(not pace.eligible(),"The session cap stops any further interstitial")
    var relaunched = AdPacing.new()
    for i in range(AdPacing.EVERY_COMPLETED):
        relaunched.note_finished_solo_race()
    assert(relaunched.eligible(),"Session counters are not persisted: a relaunch starts fresh")
    assert(relaunched.shown_this_session == 0)

    # Bridge seam with the real scene: everything fails closed by default.
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    var bridge = game.monetization
    assert(bridge != null and bridge.pacing != null)
    assert(bridge.interstitial_unit == "","No ad unit id is ever committed in source")
    assert(not bridge.can_show_interstitial(),"No SDK or consent means no interstitial")
    assert(not bridge.maybe_show_interstitial(true),
        "An unconfigured build shows nothing when a race break occurs")
    assert(bridge.pacing.completed_since_eligible == 1,
        "The finished-race counter still advances without an SDK")
    # The readiness seam mirrors the tested rewarded contract.
    bridge.interstitial_ad = RefCounted.new()
    bridge.ump_consent_ready = false
    assert(not bridge.can_show_interstitial(),"UMP privacy consent gates interstitials")
    bridge.ump_consent_ready = true
    assert(bridge.can_show_interstitial(),"A loaded ad with consent is ready")
    bridge.interstitial_loading = true
    assert(not bridge.can_show_interstitial(),"A still-loading interstitial cannot display")
    bridge.interstitial_loading = false
    bridge.interstitial_visible = true
    assert(not bridge.can_show_interstitial(),"An on-screen interstitial cannot restack")
    bridge.interstitial_visible = false
    bridge.watching = true
    assert(not bridge.can_show_interstitial(),"A rewarded video on screen blocks interstitials")
    bridge.watching = false
    bridge.interstitial_ad = null
    bridge.ump_consent_ready = false

    # Leaving the results screen of a completed solo race only counts once,
    # and never from a plain menu return or without a finished player.
    bridge.pacing = AdPacing.new()
    game.set_process(true)
    game.set_physics_process(true)
    game.return_to_menu()
    assert(bridge.pacing.completed_since_eligible == 0,
        "A plain menu visit is not an ad break")
    game.career.save_path = "user://qa_ad_pacing_career.cfg"
    game.start_race("Grip Tape")
    game.race_state = "RACING"
    game.player.freeze = false
    game.player.finished = true
    game.player.finish_time = 9.5
    game._end_race()
    assert(game.race_state == "RESULTS")
    game.return_to_menu()
    assert(bridge.pacing.completed_since_eligible == 1,
        "Leaving a completed solo result counts the race for pacing")
    game.return_to_menu()
    assert(bridge.pacing.completed_since_eligible == 1,
        "A repeated menu return never double-counts the same race")
    game.set_process(false)
    game.set_physics_process(false)

    print("AD_PACING_PASS: pure interstitial pacing, session cap, consent, SDK fail-closed seam and results-only counting")
    game.queue_free()
    await process_frame
    quit(0)
