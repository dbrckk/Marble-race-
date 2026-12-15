extends RefCounted
## Offline time target, not a signed record. Never deserialize object data.
const PREFIX := "MR1-"
const PERKS := ["Lead Core","Grip Tape","Bounce Back","Aerodynamic","Sticky Magnet","Head Start"]
const SECTORS := 4
const MAX_MS := 600000
const BODY_LENGTH := 27 # track, layout, perk, four six-digit cumulative times
const CODE_LENGTH := 37

static func make(track: int, layout: int, perk: String, splits: Array, finish: float) -> String:
    var perk_id := PERKS.find(perk)
    if track < 0 or track > 2 or layout < 0 or layout > 2 or perk_id < 0 or splits.size() != 3:
        return ""
    var body := "%d%d%d" % [track,layout,perk_id]
    var last := 0
    for value in splits+[finish]:
        if not (value is float or value is int) or not is_finite(float(value)) or float(value) <= 0.0 or float(value) > MAX_MS/1000.0:
            return ""
        var ms := roundi(float(value)*1000.0)
        if ms <= last:
            return ""
        body += "%06d" % ms
        last = ms
    return PREFIX+body+"-"+body.sha256_text().substr(0,5).to_upper()

static func parse(raw: String) -> Dictionary:
    if raw.length() > 96:
        return {}
    var code := raw.strip_edges().to_upper()
    if code.length() != CODE_LENGTH or not code.begins_with(PREFIX):
        return {}
    var body := code.substr(PREFIX.length(),BODY_LENGTH)
    if code != PREFIX+body+"-"+body.sha256_text().substr(0,5).to_upper():
        return {}
    for i in body.length():
        if body.unicode_at(i) < 48 or body.unicode_at(i) > 57:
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
    return {"track":track,"layout":layout,"perk":PERKS[perk],"targets":targets}
