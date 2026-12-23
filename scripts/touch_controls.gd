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
const CONTROL_ACCENT := [Color("#f5bf7d"),Color("#8de6ed"),Color("#f9a478")]
const CONTROL_TEXT := [Color("#fff1d2"),Color("#dbfbff"),Color("#ffe6d7")]
const CONTROL_WELL := [Color("#211b21"),Color("#142630"),Color("#291d22")]
const CHARGE_SECTORS := 10
enum CoachCue { NONE, STEER, BOOST }
enum BoostState { READY, ACTIVE, RECHARGE, RELEASE, WAITING }
const COACH_RING := Color("#fff1c8")
var coach_cue := CoachCue.NONE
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
var boost_state := BoostState.READY
var tap_sound: AudioStreamPlayer
var game: Node3D
var _camera_action: Control
var _pause_action: Control
var boost_pictogram := PackedVector2Array()
var dial_ticks := PackedVector2Array()
var dial_tick_center := Vector2.INF
var dial_tick_radius := -1.0
var _french_dial := false
var _dial_text_widths: Dictionary[int,Dictionary] = {}
var visual_theme := 0
var visual_quality := 1

func configure(parent_game: Node3D) -> void:
    game = parent_game
    _french_dial = TranslationServer.get_locale().begins_with("fr")
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process_input(true)

func protect_hud_actions(camera: Control, pause: Control) -> void:
    _camera_action = camera
    _pause_action = pause

func _over_hud_action(at: Vector2, action: Control) -> bool:
    if not is_instance_valid(action) or not action.is_visible_in_tree():
        return false
    var local := action.get_global_transform_with_canvas().affine_inverse()*at
    return Rect2(Vector2.ZERO,action.size).has_point(local)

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
    if not at.is_finite() or size.x <= 0.0 or size.y <= 0.0:
        return
    var local := get_global_transform_with_canvas().affine_inverse()*at
    var v := local / size
    if v.y < 0.55 or v.y > 1.0 or v.x < 0.0 or v.x > 1.0:
        return
    # Input arrives before the GUI. A mirrored joystick would otherwise take
    # a finger starting on Camera/Pause, and a subsequent drag would steer.
    # Do not handle the event here: the actual buttons must still receive it.
    if _over_hud_action(at,_camera_action) or _over_hud_action(at,_pause_action):
        return
    if _joystick_side(v.x) and joystick_finger == -1:
        joystick_finger = id
        joystick_origin = local
        joystick_tip = local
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
        var local := get_global_transform_with_canvas().affine_inverse()*at
        joystick_tip = joystick_origin + Vector2(clampf(local.x-joystick_origin.x,-radius,radius),0)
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

func set_boost_state(charge: float, active: bool, start_available: bool,
        held: bool, awaiting_sync := false) -> void:
    # Rounded charge is display-only, not the threshold for activation.
    var known := not awaiting_sync and is_finite(charge)
    var percent := roundi(clampf(charge,0.0,1.0)*100.0) if known else 0
    var state := BoostState.WAITING if not known else (BoostState.ACTIVE if active else (
        BoostState.RECHARGE if not start_available else (
        BoostState.RELEASE if held else BoostState.READY)))
    if percent == boost_percent and state == boost_state:
        return
    boost_percent = percent
    boost_state = state
    boost_active = state == BoostState.ACTIVE
    queue_redraw()

func set_coach_cue(cue: CoachCue) -> void:
    if cue != coach_cue:
        coach_cue = cue
        queue_redraw()

func set_visual_theme(biome: int, quality: int) -> void:
    var theme := clampi(biome,0,CONTROL_ACCENT.size()-1)
    var level := clampi(quality,0,2)
    if theme == visual_theme and level == visual_quality:
        return
    visual_theme = theme
    visual_quality = level
    queue_redraw()

func _draw() -> void:
    if not _controls_allowed():
        return
    var scale := maxf(0.7,minf(size.x/1280.0,size.y/720.0))
    var has_steering_finger := joystick_finger >= 0
    var idle_center := Vector2(size.x*(0.79 if left_handed else 0.19),size.y*0.81)
    var base := joystick_origin if has_steering_finger else idle_center
    var radius := steering_radius()
    if visual_quality > 0:
        _draw_precision_thumb(base,radius,scale,has_steering_finger)
        _draw_precision_boost(Vector2(size.x*boost_center_fraction(),size.y*0.81),scale)
        return
    draw_circle(base,radius,Color(0.06,0.10,0.15,0.30))
    var steer_coached := coach_cue == CoachCue.STEER
    draw_arc(base,radius,0,TAU,52,COACH_RING if steer_coached else Color(0.73,0.86,0.96,0.63),
        (4.0 if steer_coached else 2.5)*scale,true)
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

func _draw_precision_thumb(base: Vector2, radius: float, scale: float,
        engaged: bool) -> void:
    var accent: Color = CONTROL_ACCENT[visual_theme]
    var white: Color = CONTROL_TEXT[visual_theme]
    var well: Color = CONTROL_WELL[visual_theme]
    # Quiet idle well. Bold, isolated lateral cues stay visible even when
    # the race beneath the HUD is bright, and light up by actual output.
    draw_circle(base,radius,Color(well,0.46 if engaged else 0.32),true,-1.0,true)
    var steer_coached := coach_cue == CoachCue.STEER
    draw_arc(base,radius-2.0*scale,0.0,TAU,48,
        COACH_RING if steer_coached else Color("#dce8f1",0.26),
        (3.4 if steer_coached else 1.15)*scale,true)
    for side in [-1,1]:
        var angle := 0.0 if side == 1 else PI
        var strength := maxf(0.0,steer*float(side)) if engaged else 0.0
        draw_arc(base,radius-3.0*scale,angle-0.44,angle+0.44,10,
            Color(accent,0.25),3.0*scale,true)
        if strength > 0.005:
            var sweep := 0.07+strength*0.88
            draw_arc(base,radius-3.0*scale,angle-sweep,angle+sweep,16,
                Color(accent,0.55+strength*0.45),4.4*scale,true)
        var x := float(side)*radius*0.62
        var crease := base+Vector2(x,0.0)
        var tail := -float(side)*5.5*scale
        draw_line(crease+Vector2(tail,-4.0*scale),crease,Color(white,0.53),
            1.6*scale,true)
        draw_line(crease,crease+Vector2(tail,4.0*scale),Color(white,0.53),
            1.6*scale,true)
    var rail := Vector2(radius*0.51,0)
    draw_line(base-rail,base+rail,Color(white,0.23),1.25*scale,true)
    if engaged:
        draw_line(base,joystick_tip,Color(accent,0.78),2.75*scale,true)
    var knob := joystick_tip if engaged else base
    var knob_radius := 28.0*scale
    draw_circle(knob,knob_radius,Color(well,0.90 if engaged else 0.66),true,-1.0,true)
    draw_circle(knob,knob_radius-4.0*scale,Color(accent,0.15 if engaged else 0.07),
        true,-1.0,true)
    draw_arc(knob,knob_radius,0.0,TAU,30,Color(accent,0.96 if engaged else 0.54),
        2.0*scale,true)
    draw_arc(knob,knob_radius-5.0*scale,-PI*0.83,-PI*0.35,9,Color(white,0.62),
        1.25*scale,true)
    var grip := Vector2(6.5*scale,0.0)
    draw_line(knob-grip,knob+grip,Color(white,0.92 if engaged else 0.64),1.7*scale,true)

func _draw_precision_boost(center: Vector2, scale: float) -> void:
    var radius := clampf(size.y*0.11,56.0,89.0)*scale
    var accent: Color = CONTROL_ACCENT[visual_theme]
    var white: Color = CONTROL_TEXT[visual_theme]
    var well: Color = CONTROL_WELL[visual_theme]
    var tint := white if boost_active else (accent if boost_percent > 12 else Color("#ffb7ab"))
    if boost_state == BoostState.WAITING:
        tint = Color("#a5bacd")
    var engaged := boost_active
    # Fill progress within ten physical sectors. Keep the highest contrast
    # on the integer charge, state below it, and lightning as a small cue.
    draw_circle(center,radius,Color(well.lerp(accent,0.25 if boost_active else 0.08),0.92),
        true,-1.0,true)
    draw_circle(center,radius-6.0*scale,Color(well,0.93),true,-1.0,true)
    var boost_coached := boost_state == BoostState.READY and coach_cue == CoachCue.BOOST
    draw_arc(center,radius-9.0*scale,0.0,TAU,40,
        COACH_RING if boost_coached else Color(white,0.23),
        (3.2 if boost_coached else 1.0)*scale,true)
    var section := TAU/float(CHARGE_SECTORS)
    var progress := float(boost_percent)/100.0*float(CHARGE_SECTORS)
    for index in range(CHARGE_SECTORS):
        var from := DIAL_START+float(index)*section+0.045
        var to := from+section-0.09
        var segment_radius := radius-3.0*scale
        draw_arc(center,segment_radius,from,to,5,Color(accent,0.23),3.3*scale,true)
        var portion := clampf(progress-float(index),0.0,1.0)
        if portion > 0.0:
            draw_arc(center,segment_radius,from,lerpf(from,to,portion),5,tint,
                4.0*scale if engaged else 3.6*scale,true)
    var bolt_center := center+Vector2(0,-25.0*scale)
    var bolt := PackedVector2Array([
        Vector2(3.1,-7.0),Vector2(-5.3,1),Vector2(-.8,1),
        Vector2(-2.8,7.0),Vector2(5.5,-1.4),Vector2(1.0,-1.4)])
    for i in bolt.size():
        bolt[i] = bolt_center+bolt[i]*scale
    draw_colored_polygon(bolt,Color(tint,1.0 if engaged else 0.82))
    _draw_centered_text(center,_boost_charge_text(),10.0*scale,roundi(34.0*scale),white)
    var title := _boost_title()
    _draw_centered_text(center,title,29.0*scale,roundi(14.0*scale),tint)

func _draw_boost(center: Vector2, scale: float) -> void:
    var radius := clampf(size.y*0.11,56.0,89.0)*scale
    var reserve := Color("#ffc276") if boost_percent > 12 else Color("#ffaaa0")
    var tint := Color("#fff0bf") if boost_active else reserve
    if boost_state == BoostState.WAITING:
        tint = Color("#a5bacd")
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
    var boost_coached := boost_state == BoostState.READY and coach_cue == CoachCue.BOOST
    draw_arc(center,radius-3.0*scale,DIAL_START,DIAL_START+TAU,48,
        Color("#777d87",0.65),3.0*scale,true)
    draw_multiline(dial_ticks,Color(tint,0.50 if boost_active else 0.38),1.2*scale,true)
    if boost_percent > 0:
        draw_arc(center,radius-3.0*scale,DIAL_START,DIAL_START+TAU*boost_percent/100.0,
            maxi(4,ceili(48.0*boost_percent/100.0)),COACH_RING if boost_coached else tint,
            (6.2 if boost_coached else 5.0)*scale,true)
    if boost_active:
        draw_arc(center,radius+4.0*scale,DIAL_START-0.31,DIAL_START+0.31,9,
            Color(tint,0.82),2.0*scale,true)
    draw_colored_polygon(boost_pictogram,Color(tint,0.94 if boost_active else 0.70))
    var title := _boost_title()
    _draw_centered_text(center,title,3.0*scale,roundi(20.0*scale),Color("#fcf8ec"))
    _draw_centered_text(center,_boost_charge_text(),23.0*scale,roundi(18.0*scale),tint)

func _boost_charge_text() -> String:
    return "--" if boost_state == BoostState.WAITING else "%d%%" % boost_percent

func _boost_title() -> String:
    match boost_state:
        BoostState.WAITING:
            return "SYNCHRO" if _french_dial else "SYNC"
        BoostState.ACTIVE:
            return "TURBO"
        BoostState.RECHARGE:
            return "RECHARGE"
        BoostState.RELEASE:
            # Release every held input before pressing again. Restored
            # charge never automatically triggers another boost.
            return "RELÂCHE" if _french_dial else "RELEASE"
    return "TURBO" if _french_dial else "BOOST"

func _draw_centered_text(center: Vector2, value: String, baseline: float,
        font_size: int, tint: Color) -> void:
    var font := DIAL_FONT
    if not _dial_text_widths.has(font_size):
        # The charge has only 101 values, but freely resized windows can
        # create new font sizes. Bound the shaping cache across resizes.
        if _dial_text_widths.size() >= 8:
            _dial_text_widths.clear()
        _dial_text_widths[font_size] = {}
    var widths: Dictionary = _dial_text_widths[font_size]
    var width := float(widths.get(value,-1.0))
    if width < 0.0:
        width = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
        widths[value] = width
    draw_string(font,center+Vector2(-width*0.5,baseline),value,
        HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)
