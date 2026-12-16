extends Control
## Two independently tracked multitouch zones; safe when fingers lift out of order.
## INPUT handled in _input rather than _gui_input so other UI controls remain usable.
signal direction_changed(value: float)
signal boost_changed(pressed: bool)
const LEFT_REGION := 0.48
const BOOST_REGION_START := 0.54
const BOOST_REGION_END := 0.94
const DIAL_FONT = preload("res://assets/fonts/Rajdhani-Bold.ttf")
const DIAL_START := -PI*0.5
var joystick_finger := -1
var boost_finger := -1
var joystick_origin := Vector2.ZERO
var joystick_tip := Vector2.ZERO
var steer := 0.0
var boost_pressed := false
var sensitivity := 1.0
var left_handed := false
var enabled := true
var boost_percent := 100
var boost_active := false
var tap_sound: AudioStreamPlayer
var game: Node3D
var boost_pictogram := PackedVector2Array()
var dial_ticks := PackedVector2Array()
var dial_tick_center := Vector2.INF
var dial_tick_radius := -1.0

func configure(parent_game: Node3D) -> void:
    game = parent_game
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process_input(true)

func _controls_allowed() -> bool:
    return enabled and is_visible_in_tree() and is_instance_valid(game) and game.race_state in ["RACING","COUNTDOWN"] and not get_tree().paused

func _joystick_side(x: float) -> bool:
    return x > (1.0 - LEFT_REGION) if left_handed else x < LEFT_REGION

func _boost_side(x: float) -> bool:
    return x < 1.0 - BOOST_REGION_START and x > 1.0 - BOOST_REGION_END if left_handed else x > BOOST_REGION_START and x < BOOST_REGION_END

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        # Always release a captured finger, even if a result screen or
        # Android cancellation arrived before its final touch event.
        if touch.canceled or not touch.pressed:
            _finger_event(touch.index,touch.position,false)
            return
    if not _controls_allowed():
        return
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        _finger_event(touch.index,touch.position,true)
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        _move_finger(drag.index,drag.position)
    elif event is InputEventMouseButton and not OS.has_feature("mobile"):
        var mouse := event as InputEventMouseButton
        if mouse.button_index == MOUSE_BUTTON_LEFT:
            _finger_event(1000,mouse.position,mouse.pressed)
    elif event is InputEventMouseMotion and joystick_finger == 1000:
        _move_finger(1000,(event as InputEventMouseMotion).position)

func _finger_event(id: int, at: Vector2, pressed: bool) -> void:
    if not pressed:
        if id == joystick_finger:
            joystick_finger = -1
            _set_steer(0.0)
        if id == boost_finger:
            boost_finger = -1
            _set_boost(false)
        queue_redraw()
        return
    var viewport_size := get_viewport_rect().size
    if not at.is_finite() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return
    var v := at / viewport_size
    if v.y < 0.55 or v.y > 1.0 or v.x < 0.0 or v.x > 1.0:
        return
    if _joystick_side(v.x) and joystick_finger == -1:
        joystick_finger = id
        joystick_origin = at
        joystick_tip = at
        _set_steer(0.0)
    elif _boost_side(v.x) and v.y >= 0.69 and boost_finger == -1:
        boost_finger = id
        _set_boost(true)
    queue_redraw()

func _move_finger(id: int, at: Vector2) -> void:
    if id == joystick_finger and id >= 0:
        if not at.is_finite():
            _finger_event(id,Vector2.ZERO,false)
            return
        var radius := steering_radius()
        joystick_tip = joystick_origin + Vector2(clampf(at.x-joystick_origin.x,-radius,radius),0)
        var normalized := (joystick_tip.x-joystick_origin.x)/radius
        # Glacier's slippery bridge merge depends on the original fine
        # counter-steering curve. Preserve it until all traffic trials pass.
        var precision_on: bool = not is_instance_valid(game) or (
            game.selected_track != 1 and not game.net.is_active())
        _set_steer(steering_response(normalized,sensitivity,precision_on))
        queue_redraw()

# Smooth onset at the deadzone, then a continuous transition to the
# original full-strength response. No frame-rate-dependent input filter.
static func steering_response(normalized: float, gain: float, precision_on := true) -> float:
    if not is_finite(normalized) or not is_finite(gain):
        return 0.0
    var axis := clampf(normalized,-1.0,1.0)
    var magnitude := clampf((absf(axis)-0.10)/0.90,0.0,1.0)
    var response := pow(magnitude,1.20)
    # A gentle onset avoids tiny jumps as the thumb crosses the deadzone.
    if precision_on:
        response *= lerpf(0.65,1.0,smoothstep(0.0,0.22,magnitude))
    return signf(axis)*clampf(response*clampf(gain,0.0,2.0),0.0,1.0)

func _set_steer(value: float) -> void:
    steer = clampf(value,-1.0,1.0) if is_finite(value) else 0.0
    direction_changed.emit(steer)

func _set_boost(pressed: bool) -> void:
    if boost_pressed == pressed:
        return
    boost_pressed = pressed
    boost_changed.emit(pressed)

func release_all() -> void:
    joystick_finger = -1
    boost_finger = -1
    _set_steer(0.0)
    _set_boost(false)
    queue_redraw()

func steering_radius() -> float:
    return clampf(size.y*0.14,66.0,120.0)

func boost_center_fraction() -> float:
    return 0.20 if left_handed else 0.79

func set_boost_state(charge: float, active: bool) -> void:
    var percent := roundi(clampf(charge,0.0,1.0)*100.0)
    if percent == boost_percent and active == boost_active:
        return
    boost_percent = percent
    boost_active = active
    queue_redraw()

func _draw() -> void:
    if not _controls_allowed():
        return
    var scale := maxf(0.7,minf(size.x/1280.0,size.y/720.0))
    var has_steering_finger := joystick_finger >= 0
    var idle_center := Vector2(size.x*(0.79 if left_handed else 0.19),size.y*0.81)
    var base := joystick_origin if has_steering_finger else idle_center
    var radius := steering_radius()
    draw_circle(base,radius,Color(0.06,0.10,0.15,0.30))
    draw_arc(base,radius,0,TAU,52,Color(0.73,0.86,0.96,0.63),2.5*scale,true)
    var rail := Vector2(radius*0.78,0)
    draw_line(base-rail,base+rail,Color(0.75,0.88,0.95,0.42),2.0*scale,true)
    var knob := joystick_tip if has_steering_finger else base
    if has_steering_finger:
        draw_line(base,knob,Color("#a3e7ef"),3.0*scale,true)
        # Show actual requested steering, not just thumb travel: soft
        # sensitivity and the deadzone remain visible at racing speed.
        var demand := absf(steer)
        if demand > 0.005:
            var direction := signf(steer)
            var angle := 0.0 if direction > 0.0 else PI
            var sweep := demand*PI*0.40
            draw_arc(base,radius-6.0*scale,angle-sweep,angle+sweep,24,
                Color("#90ecdc"),4.0*scale,true)
    var knob_radius := 28.0*scale
    draw_circle(knob,knob_radius,Color(0.82,0.94,0.99,0.56 if has_steering_finger else 0.24))
    draw_arc(knob,knob_radius,0,TAU,36,Color("#e3f7ff"),2.0*scale,true)
    _draw_boost(Vector2(size.x*boost_center_fraction(),size.y*0.81),scale)

func _draw_boost(center: Vector2, scale: float) -> void:
    var radius := clampf(size.y*0.11,56.0,89.0)*scale
    var reserve := Color("#ffc276") if boost_percent > 12 else Color("#ffaaa0")
    var ready := boost_percent > 3
    var tint := Color("#fff0bf") if boost_active else reserve
    var fill := Color("#182230",0.86)
    if boost_active:
        fill = Color("#583019",0.94)
    # This is the existing touch widget, not a second boost button.
    # Cache the ten dial ticks; their geometry only changes on resize/handedness.
    if dial_tick_center != center or not is_equal_approx(dial_tick_radius,radius):
        dial_ticks.clear()
        for i in range(10):
            var radial := Vector2.from_angle(DIAL_START+TAU*float(i)*0.1)
            dial_ticks.append(center+radial*(radius-10.0*scale))
            dial_ticks.append(center+radial*(radius-15.0*scale))
        boost_pictogram = PackedVector2Array([
            Vector2(4,-11),Vector2(-7,1),Vector2(-1,1),Vector2(-4,11),
            Vector2(8,-2),Vector2(2,-2)])
        for i in boost_pictogram.size():
            boost_pictogram[i] = center+Vector2(0,-24.0*scale)+boost_pictogram[i]*scale
        dial_tick_center = center
        dial_tick_radius = radius
    draw_circle(center,radius,fill,true,-1.0,true)
    draw_arc(center,radius-3.0*scale,DIAL_START,DIAL_START+TAU,48,
        Color("#777d87",0.65),3.0*scale,true)
    draw_multiline(dial_ticks,Color(tint,0.50 if boost_active else 0.38),1.2*scale,true)
    if boost_percent > 0:
        draw_arc(center,radius-3.0*scale,DIAL_START,DIAL_START+TAU*boost_percent/100.0,
            maxi(4,ceili(48.0*boost_percent/100.0)),tint,5.0*scale,true)
    if boost_active:
        draw_arc(center,radius+4.0*scale,DIAL_START-0.31,DIAL_START+0.31,9,
            Color(tint,0.82),2.0*scale,true)
    draw_colored_polygon(boost_pictogram,Color(tint,0.94 if boost_active else 0.70))
    var title := "TURBO" if boost_active else ("BOOST" if ready else "RECHARGE")
    _draw_centered_text(center,title,3.0*scale,roundi(20.0*scale),Color("#fcf8ec"))
    _draw_centered_text(center,"%d%%" % boost_percent,23.0*scale,roundi(18.0*scale),tint)

func _draw_centered_text(center: Vector2, value: String, baseline: float,
        font_size: int, tint: Color) -> void:
    var font := DIAL_FONT
    var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
    draw_string(font,center+Vector2(-width*0.5,baseline),value,
        HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)
