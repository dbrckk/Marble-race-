extends RefCounted
## A single offline rematch slot, isolated from career, ghost and settings saves.
const CHALLENGE = preload("res://scripts/race_challenge.gd")
const SAVE_LIMIT := 1536
var path := "user://marble_friend_duel.cfg"
var code := ""
var best_ms := 0

func load_slot() -> void:
    code = ""
    best_ms = 0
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
    var saved_best: Variant = cfg.get_value("duel","best_ms",0)
    if not saved_code is String or CHALLENGE.parse(saved_code).is_empty():
        return
    code = saved_code.to_upper().strip_edges()
    if saved_best is int and saved_best > 0 and saved_best <= CHALLENGE.MAX_MS:
        best_ms = saved_best

func accept(new_code: String) -> void:
    if new_code == code or CHALLENGE.parse(new_code).is_empty():
        return
    code = new_code.to_upper().strip_edges()
    best_ms = 0
    _save()

func record(elapsed_ms: int) -> bool:
    if code.is_empty() or elapsed_ms <= 0 or elapsed_ms > CHALLENGE.MAX_MS or (
        best_ms > 0 and elapsed_ms >= best_ms):
        return false
    best_ms = elapsed_ms
    _save()
    return true

func forget() -> bool:
    if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
        return false
    code = ""
    best_ms = 0
    return true

func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("duel","code",code)
    cfg.set_value("duel","best_ms",best_ms)
    var tmp := path+".new"
    if cfg.save(tmp) != OK:
        push_warning("Could not save local friend duel")
        return
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path)) != OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
        push_warning("Could not replace local friend duel")
