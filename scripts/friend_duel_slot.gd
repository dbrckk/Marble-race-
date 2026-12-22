extends RefCounted
## Recent offline duels, isolated from career, ghost and settings saves.
const CHALLENGE = preload("res://scripts/race_challenge.gd")
const SAVE_LIMIT := 1536
const RECENT_LIMIT := 8
var path := "user://marble_friend_duel.cfg"
var code := ""
var best_ms := 0
var _archive: Array[Dictionary] = []

func load_slot() -> void:
    code = ""
    best_ms = 0
    _archive.clear()
    var file := FileAccess.open(path,FileAccess.READ)
    if file == null:
        return
    var length := file.get_length()
    if length <= 0 or length > SAVE_LIMIT:
        file.close()
        return
    var raw := file.get_as_text()
    file.close()
    var cfg := ConfigFile.new()
    if cfg.parse(raw) != OK:
        return
    var saved_code: Variant = cfg.get_value("duel","code","")
    if not saved_code is String or CHALLENGE.parse(saved_code).is_empty():
        return
    # Keep the original section readable, and import old saves unchanged.
    code = saved_code.to_upper().strip_edges()
    best_ms = _valid_best(cfg.get_value("duel","best_ms",0))
    var archived_codes: Variant = cfg.get_value("recent","codes",PackedStringArray())
    var archived_bests: Variant = cfg.get_value("recent","bests",PackedInt32Array())
    if not archived_codes is PackedStringArray or not archived_bests is PackedInt32Array or (
        archived_codes.size() != archived_bests.size()):
        return
    var seen: Dictionary = {}
    seen[code] = true
    for i in mini(archived_codes.size(),RECENT_LIMIT-1):
        var previous: String = archived_codes[i]
        if CHALLENGE.parse(previous).is_empty():
            continue
        previous = previous.to_upper().strip_edges()
        if seen.has(previous):
            continue
        seen[previous] = true
        _archive.append({"code":previous,"best_ms":_valid_best(archived_bests[i])})

func recent_codes() -> PackedStringArray:
    var codes := PackedStringArray()
    if not code.is_empty():
        codes.append(code)
    for entry in _archive:
        codes.append(entry["code"])
    return codes

func remembered_best(canonical: String) -> int:
    if canonical == code:
        return best_ms
    for entry in _archive:
        if entry["code"] == canonical:
            return entry["best_ms"]
    return 0

func accept(new_code: String) -> bool:
    if CHALLENGE.parse(new_code).get("compatibility","") != "current":
        return false
    var canonical := new_code.to_upper().strip_edges()
    if canonical == code:
        return true
    return _commit(canonical,remembered_best(canonical),_archive_after_selection(canonical))

func _archive_after_selection(canonical: String) -> Array[Dictionary]:
    if canonical == code:
        return _archive
    var archive: Array[Dictionary] = []
    if not code.is_empty():
        archive.append({"code":code,"best_ms":best_ms})
    for entry in _archive:
        if entry["code"] != canonical and archive.size() < RECENT_LIMIT-1:
            archive.append(entry)
    return archive

func record_for(invitation: String, elapsed_ms: int) -> Dictionary:
    # Acceptance can fail on a full disk without invalidating the race.
    # Retry selection and settlement as a single atomic write, scoped to
    # the exact incoming code; never record against some other active duel.
    var canonical := invitation.to_upper().strip_edges()
    if CHALLENGE.parse(canonical).get("compatibility","") != "current" or (
        elapsed_ms <= 0 or elapsed_ms > CHALLENGE.MAX_MS):
        return {"saved":false,"new_best":false,"best_ms":0,"before_ms":0}
    var before := remembered_best(canonical)
    var improved := before == 0 or elapsed_ms < before
    var best := elapsed_ms if improved else before
    var saved := (canonical == code and not improved) or (
        _commit(canonical,best,_archive_after_selection(canonical)))
    return {"saved":saved,"new_best":saved and improved,
        "best_ms":best if saved else before,"before_ms":before}

func record(elapsed_ms: int) -> bool:
    return bool(record_for(code,elapsed_ms)["new_best"])

func forget(remembered: String = "") -> bool:
    if not remembered.is_empty() and remembered != code:
        var remaining: Array[Dictionary] = []
        for entry in _archive:
            if entry["code"] != remembered:
                remaining.append(entry)
        return remaining.size() != _archive.size() and _commit(code,best_ms,remaining)
    if not _archive.is_empty():
        var archive := _archive.duplicate()
        var next: Dictionary = archive.pop_front()
        return _commit(next["code"],next["best_ms"],archive)
    if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
        return false
    code = ""
    best_ms = 0
    return true

static func _valid_best(value: Variant) -> int:
    return value if value is int and value > 0 and value <= CHALLENGE.MAX_MS else 0

func _commit(next_code: String, next_best: int, archive: Array[Dictionary]) -> bool:
    var cfg := ConfigFile.new()
    cfg.set_value("duel","code",next_code)
    cfg.set_value("duel","best_ms",next_best)
    if not archive.is_empty():
        var codes := PackedStringArray()
        var bests := PackedInt32Array()
        for entry in archive:
            codes.append(entry["code"])
            bests.append(entry["best_ms"])
        cfg.set_value("recent","codes",codes)
        cfg.set_value("recent","bests",bests)
    var tmp := ProjectSettings.globalize_path(path+".new")
    if cfg.save(tmp) != OK or DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path(path)) != OK:
        if FileAccess.file_exists(tmp):
            DirAccess.remove_absolute(tmp)
        push_warning("Could not save local friend duel")
        return false
    # Keep the old selection and in-memory record if the replacement failed.
    code = next_code
    best_ms = next_best
    _archive = archive
    return true
