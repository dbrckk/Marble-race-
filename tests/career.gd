extends SceneTree
const Career = preload("res://scripts/career.gd")
func _initialize() -> void:
    call_deferred("_verify")
func _verify() -> void:
    var c = Career.new()
    c.save_path="user://test_marble_career.cfg"
    c.starts=1
    assert(c.unlocked == 1)
    assert(not c.is_unlocked(1))
    var r: Dictionary = c.complete(0,9,90.0,true)
    assert(r["unlocked"] and c.unlocked == 2,"Bronze should unlock track 2")
    c.starts += 1
    r=c.complete(1,7,104.0,true)
    assert(r["unlocked"] and c.unlocked == 3,"Silver should unlock track 3")
    c.starts+=1
    r=c.complete(2,1,110.0,true)
    assert(c.stars[2] == 3 and c.victories == 1,"Gold not recorded")
    var restored=Career.new()
    restored.save_path = "user://test_marble_career.cfg"
    restored.load_save()
    assert(restored.unlocked == 3 and restored.track_best[0] == 9 and restored.track_best[1] == 7)
    assert(restored.victories == 1)
    var before := FileAccess.get_file_as_bytes(c.save_path)
    assert(not before.is_empty())
    var blocked: String = ProjectSettings.globalize_path(c.save_path + (".saving-%d" % OS.get_process_id()))
    assert(DirAccess.make_dir_absolute(blocked) == OK)
    c.starts += 1
    assert(c.save() != OK and FileAccess.get_file_as_bytes(c.save_path) == before)
    assert(DirAccess.remove_absolute(blocked) == OK)
    assert(c.save() == OK and not FileAccess.file_exists(blocked))
    restored.load_save()
    assert(restored.starts == c.starts and restored.victories == 1)
    assert(restored.layouts_completed() == 0,
        "Existing career records must not be assigned to an unknown layout")
    restored.starts += 4
    var first: Dictionary = restored.complete(0,8,90.0,true,0)
    assert(first["layout_first"] and first["layout_record"])
    var second: Dictionary = restored.complete(0,6,95.0,true,1)
    assert(second["layout_first"] and second["layout_record"])
    var faster: Dictionary = restored.complete(0,9,86.0,true,0)
    assert(faster["layout_record"] and not faster["layout_first"] and
        faster["layout_previous"] == 90.0)
    restored.complete(0,1,1.0,false,2)
    assert(restored.layouts_completed() == 2 and restored.layouts_completed(0) == 2)
    var reloaded = Career.new()
    reloaded.save_path = restored.save_path
    reloaded.load_save()
    assert(reloaded.layout_best_time(0,0) == 86.0 and
        reloaded.layout_best_time(0,1) == 95.0 and reloaded.layout_best_time(0,2) == 0.0)
    assert(reloaded.layout_places[0] == 8 and reloaded.layout_places[1] == 6)
    assert(reloaded.layout_goal(0,2) == "FINISH THIS LAYOUT")
    assert(reloaded.layout_goal(0,0) == "EARN A PODIUM")
    assert(reloaded.layout_achievement_count(10) == 2 and reloaded.layout_achievement_count(3) == 0)
    reloaded.starts += 4
    var podium: Dictionary = reloaded.complete(0,3,95.0,true,0)
    assert(podium["layout_first_podium"] and not podium["layout_record"] and podium["layout_goal"] == "WIN THIS LAYOUT",
        "A podium is a new achievement even when the time record remains faster")
    var victory: Dictionary = reloaded.complete(0,1,96.0,true,0)
    assert(victory["layout_first_win"] and not victory["layout_first_podium"])
    assert(victory["layout_goal"] == "BEAT YOUR PERSONAL BEST")
    assert(not reloaded.complete(0,1,97.0,true,0)["layout_first_win"],
        "A repeat win must not announce the same milestone again")
    var finishes_before: int = reloaded.finishes
    assert(not reloaded.complete(0,1,NAN,true,2)["finished"])
    assert(reloaded.finishes == finishes_before and reloaded.layout_best_place(0,2) == 0,
        "Invalid finish time cannot fabricate a layout win")
    restored.load_save()
    assert(restored.layout_achievement_count(1) == 1 and restored.layout_achievement_count(3,0) == 1)
    print("CAREER_PASS: persisted medals, completion gate, unlocks, best positions")
    var root_dir=DirAccess.open("user://")
    if root_dir: root_dir.remove("test_marble_career.cfg")
    quit(0)
