extends SceneTree
## Ads privacy compliance: fail-closed without native UMP/AdMob, units are
## recognized for rewarded OR interstitial configs, and the skin shop exposes
## a Privacy Options entry only when UMP says privacy choices are required.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    game.career.save_path = "user://qa_ads_privacy_career.cfg"
    var bridge = game.monetization
    var ui = game.ui
    assert(not bridge.ads_units_configured(),
        "Empty monetization_config must report no ad units")
    assert(not bridge.can_manage_privacy(),
        "Privacy options must fail closed without native UMP")
    assert(not bridge.show_privacy_options(),
        "Opening privacy options must fail closed without native UMP")

    bridge.rewarded_unit = ""
    bridge.interstitial_unit = "ca-app-pub-1234567890123456/9876543210"
    assert(bridge.ads_units_configured(),
        "An interstitial-only configuration must still initialize UMP/ads")
    bridge.rewarded_unit = ""
    bridge.interstitial_unit = ""
    assert(not bridge.ads_units_configured(), "Clearing both units disables ads")
    assert(bridge._consent_status_allows_ads(1) and
        bridge._consent_status_allows_ads(3),
        "NOT_REQUIRED and OBTAINED consent allow ads")
    assert(not bridge._consent_status_allows_ads(0) and
        not bridge._consent_status_allows_ads(2),
        "UNKNOWN and REQUIRED consent never allow ads")

    ui.show_skin_shop()
    assert(is_instance_valid(ui.privacy_options_button),
        "Skin shop must expose a Privacy Options entry point")
    assert(not ui.privacy_options_button.visible,
        "Privacy Options stays hidden when UMP does not require it")

    bridge.privacy_sdk_available = true
    bridge.privacy_options_required = true
    bridge.ump_consent_ready = true
    assert(bridge.can_manage_privacy(),
        "Required privacy options must be manageable when UMP is available")
    ui.refresh_skin_shop()
    assert(ui.privacy_options_button.visible,
        "Required privacy options must reveal the PRIVACY OPTIONS button")
    bridge.privacy_form_visible = true
    assert(not bridge.can_manage_privacy(),
        "A second privacy form cannot be opened while one is visible")
    bridge.privacy_form_visible = false
    bridge.privacy_options_required = false
    ui.refresh_skin_shop()
    assert(not ui.privacy_options_button.visible,
        "Privacy Options must hide again when no longer required")
    bridge.privacy_sdk_available = false
    bridge.ump_consent_ready = false
    ui.show_menu()
    game.queue_free()
    for i in range(3):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_ads_privacy_career.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("ADS_PRIVACY_PASS: units configured for rewarded or interstitial, consent statuses fail closed, Privacy Options entry follows UMP requirement")
