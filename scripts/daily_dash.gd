extends RefCounted
## Deterministic local Daily Dash: every player receives the same circuit,
## layout and perk on a given calendar day, computed from the device date with
## no server, account or network requirement. The mode is presentation and
## progression-neutral: it never writes career bests, unlocks, mastery or
## league points, so a daily race cannot bypass the solo championship.

const TRACK_COUNT := 3
const LAYOUT_COUNT := 3
const PERK_NAMES := ["Lead Core", "Grip Tape", "Bounce Back", "Aerodynamic", "Sticky Magnet", "Head Start"]
const WEEKDAYS := ["THU", "FRI", "SAT", "SUN", "MON", "TUE", "WED"]
const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
const STREAK_MILESTONES := [3, 7, 14, 30, 60, 100]
const STORE_URL := "https://play.google.com/store/apps/details?id=com.dbrckk.marble_race"

## Stable 31-bit mixer. Kept local and mask-based so results are identical on
## every platform and GDScript version (no signed overflow).
static func _mix(value: int) -> int:
    var x: int = (value ^ (value >> 16)) & 0x7fffffff
    x = (x * 0x45d9f3b) & 0x7fffffff
    x = (x ^ (x >> 16)) & 0x7fffffff
    x = (x * 0x45d9f3b) & 0x7fffffff
    return (x ^ (x >> 16)) & 0x7fffffff

## Days since 1970-01-01 for a proleptic Gregorian date. Arithmetic rather than
## OS time zones keeps the day index stable across DST, regions and devices.
static func day_number(year: int, month: int, day: int) -> int:
    var y: int = year
    var m: int = month
    if m <= 2:
        y -= 1
        m += 12
    var era: int = y / 400
    var yoe: int = y - era * 400
    var doy: int = (153 * (m - 3) + 2) / 5 + day - 1
    var doe: int = yoe * 365 + yoe / 4 - yoe / 100 + doy
    return era * 146097 + doe - 719468

static func info_from_day(day: int) -> Dictionary:
    var track: int = _mix(day * 7919 + 17) % TRACK_COUNT
    var layout: int = _mix(day * 104729 + 43) % LAYOUT_COUNT
    var perk_index: int = _mix(day * 1299709 + 89) % PERK_NAMES.size()
    var weekday: String = WEEKDAYS[((day % 7) + 7) % 7]
    return {
        "day": day,
        "track": track,
        "layout": layout,
        "perk": PERK_NAMES[perk_index],
        "weekday": weekday,
        "label": short_label(day)
    }

static func info_for_date(year: int, month: int, day: int) -> Dictionary:
    var result: Dictionary = info_from_day(day_number(year, month, day))
    result["key"] = "%04d-%02d-%02d" % [year, month, day]
    return result

static func today() -> Dictionary:
    var date: Dictionary = Time.get_date_dict_from_system()
    return info_for_date(int(date["year"]), int(date["month"]), int(date["day"]))

## Converts an explicit date key ("YYYY-MM-DD") back to its day number.
## Returns -1 for malformed keys so callers never trust a corrupt save.
static func day_from_key(key: String) -> int:
    var parts := key.split("-")
    if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
        return -1
    var year: int = int(parts[0])
    var month: int = int(parts[1])
    var day: int = int(parts[2])
    # Reject impossible dates instead of silently normalizing them into a
    # different challenge day (e.g. February 31 or February 29 in 2025).
    # Require the canonical save format so malformed keys cannot alias a day.
    if key.length() != 10 or parts[0].length() != 4 or parts[1].length() != 2 or parts[2].length() != 2:
        return -1
    if year < 1970 or year > 9999 or month < 1 or month > 12 or day < 1:
        return -1
    var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
    var days_in_month := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    if day > days_in_month[month - 1]:
        return -1
    return day_number(year, month, day)

static func month_day_label(day: int) -> String:
    # Civil date from days since epoch, matching the day-number formula.
    var z: int = day + 719468
    var era: int = z / 146097
    var doe: int = z - era * 146097
    var yoe: int = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
    var y: int = yoe + era * 400
    var doy: int = doe - (365 * yoe + yoe / 4 - yoe / 100)
    var mp: int = (5 * doy + 2) / 153
    var d: int = doy - (153 * mp + 2) / 5 + 1
    var m: int = mp + (3 if mp < 10 else -9)
    y += 1 if m <= 2 else 0
    return "%s %d" % [MONTHS[clampi(m - 1, 0, 11)], d]

static func short_label(day: int) -> String:
    return month_day_label(day)

static func next_streak_milestone(streak: int) -> int:
    for milestone in STREAK_MILESTONES:
        if streak < milestone:
            return milestone
    return 0

static func is_streak_milestone(streak: int) -> bool:
    return streak in STREAK_MILESTONES

static func goal_text(streak: int) -> String:
    if streak <= 0:
        return "STREAK GOAL %d" % STREAK_MILESTONES[0]
    if is_streak_milestone(streak):
        return "MILESTONE %d" % streak
    var next := next_streak_milestone(streak)
    return "STREAK MASTER" if next <= 0 else "GOAL %d" % next

static func milestone_note(streak: int) -> String:
    if streak <= 0:
        return ""
    if is_streak_milestone(streak):
        return "%d-DAY MILESTONE!" % streak
    var next := next_streak_milestone(streak)
    if next <= 0:
        return "STREAK MASTER"
    var remaining := next - streak
    return "NEXT MILESTONE %d DAY%s" % [remaining, "" if remaining == 1 else "S"]

## Shareable, spoiler-light summary. Kept ASCII-safe for clipboard targets;
## the store URL is plain static text (no network request, no tracking).
static func share_text(info: Dictionary, time_seconds: float, place: int, finished: bool, streak: int, track_name: String, perk: String) -> String:
    var headline := "MARBLE RACE: LOST TRACKS - DAILY DASH %s" % short_label(int(info.get("day", 0)))
    var run := "%s | LAYOUT %d | %s" % [
        track_name.to_upper(), int(info.get("layout", 0)) + 1, perk.to_upper()]
    var score := "DNF - run it yourself!" if not finished else (
        "%.2fs | #%d/30" % [time_seconds, place])
    var fire := ""
    if streak > 0:
        fire = " | %d-day streak" % streak
        if is_streak_milestone(streak):
            fire += " | %d-DAY MILESTONE!" % streak
        else:
            var next := next_streak_milestone(streak)
            if next > 0:
                fire += " | NEXT %d-DAY GOAL" % next
    return "%s\n%s\n%s%s\nCan you beat my time?\n%s" % [headline, run, score, fire, STORE_URL]
