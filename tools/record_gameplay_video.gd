extends SceneTree
## Records a complete solo race (countdown -> finish -> results screen) with
## a simple autopilot steering the local marble toward the lane centre and
## using boost on clean straights. Intended to run under Godot Movie Maker
## with a real renderer so every frame and the live audio mix are captured:
##
##   godot --rendering-driver opengl3 --resolution 1280x720 \
##       --write-movie <dir>/frame.png --fixed-fps 24 --disable-vsync \
##       --path . --script res://tools/record_gameplay_video.gd
##
## Movie Maker then writes frame00000000.png... plus frame.wav in <dir>; encode
## with ffmpeg (libx264 + aac) and mux the wav with -shortest.
const TRACK := 0
const PERK := "Grip Tape"
const RESULTS_HOLD_FRAMES := 108

var game
var _frames := 0

func _initialize() -> void:
    call_deferred("_run")

func _autopilot() -> void:
    if not is_instance_valid(game.player):
        return
    var p: Vector3 = game.player.global_position
    var ahead_z: float = p.z - 7.0
    var target_x: float = game.track_center_at(ahead_z)
    var err: float = target_x - p.x
    game.change_steer(clampf(err * 0.55, -1.0, 1.0))
    var use_boost: bool = game.race_state == "RACING" and absf(err) < 1.2 and (
        game.boost_energy > 0.35) and not game.player.finished
    game.change_boost(use_boost)

func _run() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    for i in range(6):
        await process_frame
    game.career.save_path = "user://qa_record_video.cfg"
    game.career.unlocked = 3
    game.set_track(TRACK)
    game.set_graphics_quality(1)
    game.start_race(PERK)
    var physics := 0
    var guard := 60 * 200
    while guard > 0 and game.race_state != "RESULTS":
        _autopilot()
        await physics_frame
        physics += 1
        guard -= 1
        if physics % 300 == 0:
            print("REC_PROGRESS state=", game.race_state, " t=", "%.1f" % game.race_time,
                " z=", "%.1f" % game.player.global_position.z,
                " rank=", game.get_rankings().find(game.player) + 1)
    game.change_boost(false)
    game.change_steer(0.0)
    print("REC_RACE_END state=", game.race_state, " race_time=", "%.2f" % game.race_time,
        " finished=", game.player.finished, " finish_time=", "%.2f" % game.player.finish_time,
        " place=", game.get_rankings().find(game.player) + 1)
    for i in range(RESULTS_HOLD_FRAMES):
        await process_frame
    print("REC_DONE physics_steps=", physics)
    quit(0)
