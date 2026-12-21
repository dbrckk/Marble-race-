extends SceneTree
## Safe-area insets: pure conversion from device safe area to logical HUD
## margins, clamping against bogus coordinates, and root offset application
## on desktop/headless (where real mobile insets are zero).
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.set_process(false)
    stage.set_physics_process(false)
    var hud = stage.ui
    var zero: Vector4 = hud.safe_area_insets(Rect2i(0,0,2400,1080),
        Vector2i(2400,1080),Vector2(1280,720))
    assert(zero.is_equal_approx(Vector4.ZERO),
        "A full-display safe area must produce zero insets")

    var notch: Vector4 = hud.safe_area_insets(Rect2i(100,45,2220,1035),
        Vector2i(2400,1080),Vector2(1280,720))
    assert(is_equal_approx(notch.x,100.0*1280.0/2400.0),
        "Left notch inset must scale to logical viewport width")
    assert(is_equal_approx(notch.y,45.0*720.0/1080.0),
        "Top cutout inset must scale to logical viewport height")
    assert(is_equal_approx(notch.z,80.0*1280.0/2400.0),
        "Right inset must use window width minus safe right edge")
    assert(is_equal_approx(notch.w,0.0),
        "A full-height safe area must have no bottom inset")

    var bogus: Vector4 = hud.safe_area_insets(Rect2i(1000,0,1400,1080),
        Vector2i(2400,1080),Vector2(1280,720))
    assert(is_equal_approx(bogus.x,1280.0*0.08),
        "Bogus safe-area coordinates must clamp to 8% of viewport width")
    assert(hud.safe_area_insets(Rect2i(0,0,0,0),Vector2i(2400,1080),
        Vector2(1280,720)).is_equal_approx(Vector4.ZERO),
        "Empty safe rect must fall back to zero insets")
    assert(hud.safe_area_insets(Rect2i(10,10,100,100),Vector2i.ZERO,
        Vector2(1280,720)).is_equal_approx(Vector4.ZERO),
        "Zero window size must fall back to zero insets")

    hud._apply_safe_area_insets()
    assert(is_zero_approx(hud.root.offset_left) and is_zero_approx(hud.root.offset_top) and
        is_zero_approx(hud.root.offset_right) and is_zero_approx(hud.root.offset_bottom),
        "Desktop/headless HUD root must keep full-rect offsets")
    hud._set_safe_area_insets(Vector4(12,6,9,3))
    assert(is_equal_approx(hud.root.offset_left,12.0) and
        is_equal_approx(hud.root.offset_top,6.0) and
        is_equal_approx(hud.root.offset_right,-9.0) and
        is_equal_approx(hud.root.offset_bottom,-3.0),
        "Insets must map to root offsets with negative right/bottom margins")
    hud._apply_safe_area_insets()
    assert(is_zero_approx(hud.root.offset_left) and is_zero_approx(hud.root.offset_right),
        "Reapplying on desktop/headless must reset insets to zero")

    stage.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("SAFE_AREA_PASS: scaled notch/cutout insets, clamped bogus coordinates, zero fallback on desktop/headless")
