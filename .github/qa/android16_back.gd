extends Node
## CI-only; the export script temporarily installs it as an autoload.
var phase := 0
var race_player := 0
var layout := -1
var track := -1
var lost_activity := false
var paused_at := -1.0
var paused_since := 0
var ready_frames := 0

func _input(event: InputEvent) -> void:
    if phase == 1 and event is InputEventScreenTouch:
        print("MR36_INPUT ",event.position," pressed=",event.pressed)

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED and phase in [2,3]:
        lost_activity = true

func _safe_rect() -> Rect2:
    return Rect2(DisplayServer.get_display_safe_area())

func _coordinates(marker: String, button: Button) -> bool:
    if not button.is_visible_in_tree() or button.disabled:
        return false
    var bounds := get_window().get_final_transform()*button.get_global_rect()
    if not _safe_rect().grow(1.0).encloses(bounds):
        push_error("%s outside real safe area: %s versus %s" % [marker,bounds,_safe_rect()])
        phase = -1
        return false
    print("MR36_LAYOUT ",marker," screen=",bounds," safe=",_safe_rect(),
        " window=",get_window().size)
    var at := Vector2i((button.get_screen_transform()*(button.size*0.5)).round())
    print("%s %d %d" % [marker,at.x,at.y])
    return true

func _process(_delta: float) -> void:
    var game = get_tree().current_scene
    if phase < 0 or not is_instance_valid(game) or not is_instance_valid(game.get("ui")):
        return
    var hud = game.ui
    if phase == 0 and Time.get_ticks_msec() >= 1800 and _safe_rect().has_area():
        ready_frames += 1
        if ready_frames == 1:
            game.set_graphics_quality(0)
            hud.menu_quick_race.pressed.connect(func(): print("MR36_START_PRESSED"),CONNECT_ONE_SHOT)
        if ready_frames >= 5 and _coordinates("MR36_START",hud.menu_quick_race):
            phase = 1
    elif phase == 1 and game.race_state == "RACING" and game.race_time >= 0.25:
        if not _safe_rect().grow(1.0).encloses(get_window().get_final_transform()*
                hud.pause_button_ref.get_global_rect()):
            push_error("MR36: Pause is outside the actual safe area")
            phase = -1
            return
        race_player = game.player.get_instance_id()
        layout = game.built_variation
        track = game.selected_track
        phase = 2
        print("MR36_RACING")
    elif phase == 2:
        if lost_activity:
            push_error("MR36: Activity backgrounded instead of handling Back")
            phase = -1
        elif get_tree().paused and hud.pause_layer.visible:
            if paused_since == 0:
                paused_since = Time.get_ticks_msec()
                paused_at = game.race_time
            elif Time.get_ticks_msec()-paused_since >= 350 and game.race_time == paused_at:
                if _coordinates("MR36_RESUME",hud.pause_resume_button):
                    phase = 3
        else:
            paused_since = 0
    elif phase == 3 and not get_tree().paused and game.race_state == "RACING":
        if lost_activity or game.player.get_instance_id() != race_player or (
                game.built_variation != layout or game.selected_track != track or game.race_time < paused_at):
            push_error("MR36: Resume did not return to the same race")
            phase = -1
            return
        phase = 4
        print("ANDROID36_BACK_PASS: real Back held Pause in the foreground and Resume kept the same race")
