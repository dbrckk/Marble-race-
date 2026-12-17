extends RefCounted
## Offline time target, not a signed record. Never deserialize object data.
const RULES = preload("res://scripts/course_rules.gd")
const PREFIX := "MR2-"
const LEGACY_PREFIX := "MR1-"
const COMPAT_CURRENT := "current"
const COMPAT_LEGACY := "legacy"
const COMPAT_MISMATCH := "mismatch"
const PERKS := ["Lead Core","Grip Tape","Bounce Back","Aerodynamic","Sticky Magnet","Head Start"]
const SECTORS := 4
const MAX_MS := 600000
const BODY_LENGTH := 27 # track, layout, perk, four six-digit cumulative times
const REVISION_LENGTH := 8
const LEGACY_CODE_LENGTH := 37
const CODE_LENGTH := LEGACY_CODE_LENGTH+REVISION_LENGTH

# Server-free comparison and exported codes share the same millisecond
# contract: four positive, strictly increasing samples on one full route.
static func completed_times(splits: Array, finish: float) -> PackedInt32Array:
    var times := PackedInt32Array()
    if splits.size() != SECTORS-1:
        return times
    var last := 0
    for value in splits+[finish]:
        if not (value is float or value is int) or not is_finite(float(value)) or float(value) <= 0.0 or float(value) > MAX_MS/1000.0:
            return PackedInt32Array()
        var ms := roundi(float(value)*1000.0)
        if ms <= last:
            return PackedInt32Array()
        times.append(ms)
        last = ms
    return times

static func _time_body(track: int, layout: int, perk: String, splits: Array, finish: float) -> String:
    var perk_id := PERKS.find(perk)
    if track < 0 or track > 2 or layout < 0 or layout > 2 or perk_id < 0:
        return ""
    var times := completed_times(splits,finish)
    if times.is_empty():
        return ""
    var body := "%d%d%d" % [track,layout,perk_id]
    for ms in times:
        body += "%06d" % ms
    return body

static func _encode(prefix: String, body: String) -> String:
    # Compact typo detection, not a signature or proof of a real result.
    return prefix+body+"-"+body.sha256_text().substr(0,5).to_upper()

static func make(track: int, layout: int, perk: String, splits: Array, finish: float) -> String:
    var body := _time_body(track,layout,perk,splits,finish)
    return "" if body.is_empty() else _encode(PREFIX,body+RULES.duel_revision_tag())

## Kept for old-format interoperability tests only; new results issue MR2.
static func make_legacy(track: int, layout: int, perk: String, splits: Array, finish: float) -> String:
    var body := _time_body(track,layout,perk,splits,finish)
    return "" if body.is_empty() else _encode(LEGACY_PREFIX,body)

static func parse(raw: String) -> Dictionary:
    if raw.length() > 96:
        return {}
    var code := raw.strip_edges().to_upper()
    var legacy := code.begins_with(LEGACY_PREFIX)
    var prefix := LEGACY_PREFIX if legacy else PREFIX
    if not code.begins_with(prefix) or code.length() != (
            LEGACY_CODE_LENGTH if legacy else CODE_LENGTH):
        return {}
    var body := code.substr(prefix.length(),BODY_LENGTH)
    var revision := "" if legacy else code.substr(prefix.length()+BODY_LENGTH,REVISION_LENGTH)
    if code != _encode(prefix,body+revision):
        return {}
    for i in body.length():
        if body.unicode_at(i) < 48 or body.unicode_at(i) > 57:
            return {}
    for i in revision.length():
        var digit := revision.unicode_at(i)
        if not ((digit >= 48 and digit <= 57) or (digit >= 65 and digit <= 70)):
            return {}
    var track := int(body[0])
    var layout := int(body[1])
    var perk := int(body[2])
    if track > 2 or layout > 2 or perk >= PERKS.size():
        return {}
    var targets := PackedInt32Array()
    var last := 0
    for sector in SECTORS:
        var ms := int(body.substr(3+sector*6,6))
        if ms <= last or ms > MAX_MS:
            return {}
        targets.append(ms)
        last = ms
    var compatibility := COMPAT_LEGACY if legacy else (
        COMPAT_CURRENT if revision == RULES.duel_revision_tag() else COMPAT_MISMATCH)
    return {"track":track,"layout":layout,"perk":PERKS[perk],"targets":targets,
        "revision":revision,"compatibility":compatibility}

# Accept either the bare code or the complete generated invitation. Never
# silently choose between two invitations copied in a conversation.
static func extract_code(raw: String) -> String:
    if raw.length() > 480:
        return ""
    var candidate := ""
    var tokens := raw.replace("\r"," ").replace("\n"," ").replace("\t"," ").split(" ",false)
    for token: String in tokens:
        var canonical := token.to_upper()
        if not (canonical.begins_with(PREFIX) or canonical.begins_with(LEGACY_PREFIX)):
            continue
        if not candidate.is_empty() or parse(canonical).is_empty():
            return ""
        candidate = canonical
    return candidate

static func invitation(code: String, track_name: String, french := false) -> String:
    var target := parse(code)
    if target.get("compatibility","") != COMPAT_CURRENT or track_name.length() > 40:
        return ""
    var times: PackedInt32Array = target["targets"]
    var line := "Beat my time on Marble Race: %.3f s • %s / layout %d." if not french else (
        "Bats mon chrono sur Marble Race : %.3f s • %s / tracé %d.")
    var instructions := "Open Marble Race → Duel code → Paste. Matching course rules required." if not french else (
        "Dans Marble Race : Code duel → Coller. Les règles du tracé doivent correspondre.")
    return (line % [float(times[3])/1000.0,track_name,int(target["layout"])+1]
        +" "+instructions+" "+code.to_upper().strip_edges())
