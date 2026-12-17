extends SceneTree
const GHOST = preload("res://scripts/best_ghost.gd")
func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var node = GHOST.new()
    root.add_child(node)
    await process_frame
    var perk := "QA_LOCAL_GHOST_marble"
    node.save_path = "user://test_personal_ghost_versioned.cfg"
    node.legacy_save_path = "user://test_personal_ghost_history.cfg"
    var saved_path := ProjectSettings.globalize_path(node.save_path)
    var legacy_path := ProjectSettings.globalize_path(node.legacy_save_path)
    for path in [saved_path,saved_path+".tmp",legacy_path]:
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(path)
    var identifier: String = node.storage_key(2,2,perk)
    var legacy_key: String = node.legacy_storage_key(2,2,perk)
    var earlier_key := identifier.get_slice("_physics_",0)+"_physics_earlier_rules"
    assert(identifier == node.storage_key(2,2,perk))
    assert(identifier != node.storage_key(2,1,perk))
    assert(identifier != node.storage_key(1,2,perk))
    assert(identifier != node.storage_key(2,2,"Other"))
    assert(identifier != legacy_key and legacy_key.ends_with("_late_sector_v2"))
    var positions := PackedVector3Array([Vector3(0,1,2),Vector3(0,1,1),Vector3(0,1,0)])
    var file := ConfigFile.new()
    # A faster old per-perk PB with no authoritative split/physics proof.
    file.set_value(legacy_key,"best_time",6.4)
    file.set_value(legacy_key,"points",positions)
    assert(file.save(legacy_path) == OK)
    var history_hash := FileAccess.get_sha256(legacy_path)
    file.clear()
    file.set_value(earlier_key,"best_time",7.1)
    file.set_value(earlier_key,"points",positions)
    assert(file.save(saved_path) == OK)

    node.begin(2,2,perk,true)
    assert(not node.replay_available and node.best_time == 0.0 and not node.visible)
    assert(is_equal_approx(node.historical_best_time,6.4))
    assert(node.gap_text(Vector3.ZERO).is_empty() and is_nan(node.crossing_delta(3,8.4)))
    for i in range(85):
        node.tick(float(i)*0.1,Vector3(0.0,1.0,-float(i)*1.5),1)
    assert(not node.visible and node.recording.size() >= 80)
    var splits := PackedFloat64Array([1.7,3.8,6.2])
    var staged_seed_hash := FileAccess.get_sha256(saved_path)
    assert(not node.finish(8.4,false,splits),"DNF must never write a ghost")
    assert(not node.finish(8.4,true),"Missing checkpoints must never write a comparable ghost")
    assert(not node.finish(8.4,true,PackedFloat64Array([1.0,3.0,2.0])))
    assert(FileAccess.get_sha256(saved_path) == staged_seed_hash)
    assert(node.finish(8.4,true,splits),"First current ghost may be slower than legacy")
    assert(not node.finish(9.0,true,splits),"Slower same-rules run must not replace the ghost")
    assert(file.load(saved_path) == OK and file.has_section(earlier_key))
    assert(FileAccess.get_sha256(legacy_path) == history_hash)
    assert(not FileAccess.file_exists(saved_path+".tmp"))

    node.begin(2,2,perk,true)
    assert(node.replay_available and is_equal_approx(node.best_time,8.4))
    assert(is_equal_approx(node.crossing_delta(0,1.5),-0.2))
    assert(is_equal_approx(node.crossing_delta(3,8.8),0.4))
    for i in range(79):
        node.tick(float(i)*0.1,Vector3(0.0,1.0,-float(i)*1.5),0)
    assert(node.finish(7.8,true,PackedFloat64Array([1.5,3.5,6.0])))
    node.begin(2,2,perk,true)
    assert(is_equal_approx(node.crossing_delta(0,1.3),-0.2))
    assert(is_zero_approx(node.crossing_delta(1,3.5)))
    assert(is_equal_approx(node.crossing_delta(2,6.8),0.8))
    assert(is_equal_approx(node.crossing_delta(3,7.7),-0.1))
    assert(is_nan(node.crossing_delta(4,7.7)) and is_nan(node.crossing_delta(0,NAN)))
    node.tick(2.0,Vector3(0,1,-31),1)
    assert(node.visible and node.gap_text(Vector3(0,1,-35)).contains("YOU AHEAD"))
    node.tick(3.0,Vector3(0,1,-40),0)
    assert(not node.visible)
    for isolated: Array in [[2,1,perk],[1,2,perk],[2,2,"Other"]]:
        node.begin(isolated[0],isolated[1],isolated[2],true)
        assert(not node.replay_available and node.historical_best_time == 0.0)
    node.begin(2,2,perk,false)
    assert(not node.replay_available and not node.visible and node.historical_best_time == 0.0)
    assert(is_nan(node.crossing_delta(3,7.9)))

    assert(file.load(saved_path) == OK)
    file.set_value(identifier,"checkpoints",PackedFloat64Array([1.5,6.0,4.0]))
    assert(file.save(saved_path) == OK)
    node.begin(2,2,perk,true)
    assert(not node.replay_available and is_nan(node.crossing_delta(0,1.3)))
    var bad := FileAccess.open(saved_path,FileAccess.WRITE)
    bad.store_string("malformed file")
    bad.close()
    var rejected_hash := FileAccess.get_sha256(saved_path)
    for i in range(79):
        node.tick(float(i)*0.1,Vector3(0.0,1.0,-float(i)*1.5),1)
    assert(not node.finish(7.8,true,PackedFloat64Array([1.5,3.5,6.0])))
    assert(FileAccess.get_sha256(saved_path) == rejected_hash)
    assert(FileAccess.get_sha256(legacy_path) == history_hash)
    for path in [saved_path,legacy_path]:
        DirAccess.remove_absolute(path)
    print("GHOST_PHYSICS_REVISION_PASS: legacy bytes intact; history read-only; exact ruleset ghost and checkpoints; corrupt save protected")
    print("PERSONAL_GHOST_PASS: record/save/load, DNF, best-only, perk/layout isolation, mobile quality, online safety")
    node.queue_free()
    for i in range(3):
        await process_frame
    quit(0)
