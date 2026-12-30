extends RefCounted
## Validated offline championship progress, kept separately from controls/graphics.
var save_path := "user://marble_career.cfg"
const MAX_RACE_RANK := 30
const TRACKS := ["WOODWORKS", "SWITCHBACK", "GAUNTLET"]
const TARGETS := [10, 8, 1]
## Nine permanently earned solo mastery stamps: per circuit, complete a
## valid race / earn a physical clean pass / succeed on the side shortcut.
## Unlocks are cumulative and cosmetic only: no gameplay/stat paywall.
const MASTERY_GOALS := ["FINISH RACE","CLEAN PASS","SHORTCUT"]
const STYLE_NAMES := ["COPPER","AZURE","SOLAR","AMETHYST","PRISM"]
const STYLE_THRESHOLDS := [0,2,4,6,9]
const ALL_MASTERY_BITS := 7
## Additional long-term solo career progression that keeps working after
## every one-off mastery stamp has been earned. Completely stat-neutral.
const LEAGUE_TIERS := ["ROOKIE","CHALLENGER","CONTENDER","ELITE","LEGEND"]
const LEAGUE_LIMITS := [0,120,320,700,1300]
const LEAGUE_SCORE_CAP := 2000000
# Three real moving-gate precision passes per finished solo race. These
# permanent badges reward skill, not ads, purchases or online snapshots.
const PRECISION_MEDALS := ["UNRANKED","BRONZE","SILVER","GOLD"]
const PRECISION_REP_PER_GATE := 6

var starts := 0
var finishes := 0
var victories := 0
var podiums := 0
var track_best: Array[int] = [0, 0, 0]
var track_time: Array[float] = [0.0, 0.0, 0.0]
const LAYOUTS_PER_TRACK := 3
# Records for actual geometry variants, independent of the legacy overall PB.
var layout_times: Array[float] = [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var layout_places: Array[int] = [0,0,0,0,0,0,0,0,0]
var unlocked := 1
var stars: Array[int] = [0,0,0]
var mastery_flags: Array[int] = [0,0,0]
var selected_style := 0
var league_points := 0
var precision_best: Array[int] = [0,0,0]
var precision_total := 0
var precision_perfect_runs := 0
var league_runs: Array[int] = [0,0,0]
var league_clean_passes: Array[int] = [0,0,0]
var league_shortcuts: Array[int] = [0,0,0]
## Four split records per circuit: 3 checkpoints plus the finish line.
## Flat typed array avoids nested Godot array serialization pitfalls.
const SECTORS_PER_TRACK := 4
var sector_best: Array[float] = [0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0]
## Daily Dash is a local, progression-neutral streak record keyed by calendar
## day number (UTC-naive civil day). It never feeds unlocks or league points.
var daily_day := 0
var daily_key := ""
var daily_time := 0.0
var daily_place := 0
var daily_streak := 0
var daily_last_day := 0
var daily_total := 0

func load_save() -> void:
    var file := ConfigFile.new()
    if file.load(save_path) != OK:
        return
    starts = maxi(0,int(file.get_value("career","starts",0)))
    finishes = clampi(int(file.get_value("career","finishes",0)),0,starts)
    victories = clampi(int(file.get_value("career","victories",0)),0,finishes)
    podiums = clampi(int(file.get_value("career","podiums",0)),0,finishes)
    for index in range(3):
        track_best[index] = clampi(int(file.get_value("career","best_%d" % index,0)),0,MAX_RACE_RANK)
        track_time[index] = maxf(0.0,float(file.get_value("career","time_%d" % index,0.0)))
        stars[index] = clampi(int(file.get_value("career","stars_%d" % index,0)),0,3)
        for layout in range(LAYOUTS_PER_TRACK):
            var slot: int = index*LAYOUTS_PER_TRACK+layout
            var saved_time := float(file.get_value("layouts","time_%d" % slot,0.0))
            var saved_place := int(file.get_value("layouts","place_%d" % slot,0))
            layout_times[slot] = saved_time if is_finite(saved_time) and saved_time > 0.0 and saved_time <= 600.0 and saved_place >= 1 and saved_place <= MAX_RACE_RANK else 0.0
            layout_places[slot] = saved_place if layout_times[slot] > 0.0 else 0
        # Old pre-mastery saves contain no [mastery] section and remain valid.
        mastery_flags[index] = clampi(
            int(file.get_value("mastery","flags_%d" % index,0)),0,ALL_MASTERY_BITS)
        for sector in range(SECTORS_PER_TRACK):
            var saved := float(file.get_value("sectors","best_%d_%d" % [index,sector],0.0))
            sector_best[index*SECTORS_PER_TRACK+sector] = saved if is_finite(saved) and saved > 0.0 and saved < 600.0 else 0.0
    league_points = clampi(int(file.get_value("league","score",0)),0,LEAGUE_SCORE_CAP)
    precision_total = clampi(int(file.get_value("precision","total",0)),
        0,mini(1000000,finishes*3))
    precision_perfect_runs = clampi(int(file.get_value("precision","perfect",0)),
        0,finishes)
    for index in range(TRACKS.size()):
        precision_best[index] = clampi(int(file.get_value(
            "precision","best_%d" % index,0)),0,3)
    for index in range(TRACKS.size()):
        league_runs[index] = clampi(int(file.get_value("league","runs_%d" % index,0)),0,1000000)
        league_clean_passes[index] = clampi(
            int(file.get_value("league","passes_%d" % index,0)),0,1000000)
        league_shortcuts[index] = clampi(
            int(file.get_value("league","shortcuts_%d" % index,0)),0,1000000)
    selected_style = clampi(int(file.get_value("mastery","style",0)),
        0,STYLE_NAMES.size()-1)
    if not is_style_unlocked(selected_style):
        selected_style = 0
    # Daily Dash fields are optional: older saves simply load zeros.
    daily_day = maxi(0,int(file.get_value("daily","day",0)))
    daily_key = str(file.get_value("daily","key",""))
    var saved_daily := float(file.get_value("daily","time",0.0))
    var saved_daily_place := clampi(int(file.get_value("daily","place",0)),0,MAX_RACE_RANK)
    if daily_key.is_empty() or daily_day <= 0 or not is_finite(saved_daily) or saved_daily <= 0.0 or saved_daily > 600.0 or saved_daily_place <= 0:
        daily_day = 0
        daily_key = ""
        daily_time = 0.0
        daily_place = 0
    else:
        daily_time = saved_daily
        daily_place = saved_daily_place
    daily_streak = clampi(int(file.get_value("daily","streak",0)),0,1000000)
    daily_last_day = maxi(0,int(file.get_value("daily","last_day",0)))
    daily_total = clampi(int(file.get_value("daily","total",0)),0,1000000)
    if daily_last_day <= 0:
        daily_streak = 0
    # Derive unlocks from completed results: saved data cannot lock a won track.
    unlocked = 1
    if track_best[0] > 0 and track_best[0] <= TARGETS[0]:
        unlocked = 2
    if unlocked == 2 and track_best[1] > 0 and track_best[1] <= TARGETS[1]:
        unlocked = 3

func save() -> int:
    var file := ConfigFile.new()
    file.set_value("career","starts",starts)
    file.set_value("career","finishes",finishes)
    file.set_value("career","victories",victories)
    file.set_value("career","podiums",podiums)
    for index in range(3):
        file.set_value("career","best_%d" % index,track_best[index])
        file.set_value("career","time_%d" % index,track_time[index])
        file.set_value("career","stars_%d" % index,stars[index])
        file.set_value("mastery","flags_%d" % index,
            clampi(mastery_flags[index],0,ALL_MASTERY_BITS))
        for sector in range(SECTORS_PER_TRACK):
            file.set_value("sectors","best_%d_%d" % [index,sector],sector_best[index*SECTORS_PER_TRACK+sector])
    for slot in range(layout_times.size()):
        file.set_value("layouts","time_%d" % slot,layout_times[slot])
        file.set_value("layouts","place_%d" % slot,layout_places[slot])
    file.set_value("mastery","style",selected_style)
    file.set_value("league","score",league_points)
    file.set_value("precision","total",precision_total)
    file.set_value("precision","perfect",precision_perfect_runs)
    for index in range(TRACKS.size()):
        file.set_value("precision","best_%d" % index,precision_best[index])
    for index in range(TRACKS.size()):
        file.set_value("league","runs_%d" % index,league_runs[index])
        file.set_value("league","passes_%d" % index,league_clean_passes[index])
        file.set_value("league","shortcuts_%d" % index,league_shortcuts[index])
    file.set_value("daily","day",daily_day)
    file.set_value("daily","key",daily_key)
    file.set_value("daily","time",daily_time)
    file.set_value("daily","place",daily_place)
    file.set_value("daily","streak",daily_streak)
    file.set_value("daily","last_day",daily_last_day)
    file.set_value("daily","total",daily_total)
    # Stage each write next to the live save so a partial write cannot truncate it.
    var temporary := save_path + (".saving-%d" % OS.get_process_id())
    var writer := FileAccess.open(temporary, FileAccess.WRITE)
    if writer == null:
        return FileAccess.get_open_error()
    var content := file.encode_to_text().to_utf8_buffer()
    writer.store_buffer(content)
    writer.flush()
    var write_error := writer.get_error()
    writer.close()
    if write_error == OK and FileAccess.get_file_as_bytes(temporary) != content:
        write_error = ERR_FILE_CANT_WRITE
    var staged := ProjectSettings.globalize_path(temporary)
    if write_error == OK:
        write_error = DirAccess.rename_absolute(staged, ProjectSettings.globalize_path(save_path))
    if write_error != OK:
        DirAccess.remove_absolute(staged)
    return write_error

func begin() -> void:
    starts += 1
    save()

func layout_best_time(track: int, layout: int) -> float:
    if track < 0 or track >= TRACKS.size() or layout < 0 or layout >= LAYOUTS_PER_TRACK:
        return 0.0
    return layout_times[track*LAYOUTS_PER_TRACK+layout]

func layouts_completed(track: int = -1) -> int:
    var count := 0
    for slot in range(layout_times.size()):
        if (track == -1 or slot / LAYOUTS_PER_TRACK == track) and layout_times[slot] > 0.0:
            count += 1
    return count

# Derived from persisted, trusted solo layout records; no new save keys
# and no second reward path. Legacy overall PBs cannot invent layout wins.
func layout_best_place(track: int, layout: int) -> int:
    if layout_best_time(track,layout) <= 0.0:
        return 0
    return layout_places[track*LAYOUTS_PER_TRACK+layout]

func layout_achievement_count(max_place: int, track: int = -1) -> int:
    if max_place < 1 or max_place > MAX_RACE_RANK or track < -1 or track >= TRACKS.size():
        return 0
    var count := 0
    for slot in range(layout_places.size()):
        if (track == -1 or floori(float(slot)/LAYOUTS_PER_TRACK) == track) and (
            layout_times[slot] > 0.0 and layout_places[slot] >= 1 and layout_places[slot] <= max_place):
            count += 1
    return count

func layout_goal(track: int, layout: int) -> String:
    if track < 0 or track >= TRACKS.size() or layout < 0 or layout >= LAYOUTS_PER_TRACK:
        return ""
    var best := layout_best_place(track,layout)
    if best == 0:
        return "FINISH THIS LAYOUT"
    if best > 10:
        return "FINISH TOP 10"
    if best > 3:
        return "EARN A PODIUM"
    if best > 1:
        return "WIN THIS LAYOUT"
    return "BEAT YOUR PERSONAL BEST"

func complete(index: int, place: int, time_seconds: float, finished: bool,
        layout: int = -1) -> Dictionary:
    if index < 0 or index >= TRACKS.size():
        return {"record":false,"unlocked":false,"stars":0,"best":0,
            "place":place,"finished":false,"layout_record":false,"layout_first":false,
            "layout_previous":0.0,"layout_best":0.0,"layout_place":0,"layout_goal":""}
    var record := false
    var layout_record := false
    var layout_first := false
    var layout_previous := layout_best_time(index,layout)
    var previous_place := layout_best_place(index,layout)
    var newly_unlocked := false
    var valid_finish := finished and place >= 1 and place <= MAX_RACE_RANK and (
        is_finite(time_seconds) and time_seconds > 0.0 and time_seconds <= 600.0)
    if valid_finish:
        if layout >= 0 and layout < LAYOUTS_PER_TRACK and is_finite(time_seconds) and time_seconds > 0.0 and time_seconds <= 600.0:
            var slot := index*LAYOUTS_PER_TRACK+layout
            layout_first = layout_previous == 0.0
            layout_record = layout_first or time_seconds < layout_previous
            if layout_record:
                layout_times[slot] = time_seconds
            if layout_places[slot] == 0 or place < layout_places[slot]:
                layout_places[slot] = place
        finishes += 1
        if place == 1: victories += 1
        if place <= 3: podiums += 1
        if track_best[index] == 0 or place < track_best[index]:
            track_best[index] = place
            record = true
        if track_time[index] == 0.0 or time_seconds < track_time[index]:
            track_time[index] = time_seconds
        var earned := 1
        if place <= 10: earned = 2
        if place <= 3: earned = 3
        stars[index] = maxi(stars[index],earned)
        if index == 0 and place <= TARGETS[0] and unlocked == 1:
            unlocked = 2
            newly_unlocked = true
        elif index == 1 and place <= TARGETS[1] and unlocked == 2:
            unlocked = 3
            newly_unlocked = true
    save()
    return {"record":record,"unlocked":newly_unlocked,"stars":stars[index],
        "best":track_best[index],"place":place,"finished":valid_finish,
        "layout_record":layout_record,"layout_first":layout_first,
        "layout_previous":layout_previous,"layout_best":layout_best_time(index,layout),
        "layout_place":layout_best_place(index,layout),
        "layout_first_podium":valid_finish and (previous_place == 0 or previous_place > 3) and (
            layout_best_place(index,layout) in [1,2,3]),
        "layout_first_win":valid_finish and previous_place != 1 and layout_best_place(index,layout) == 1,
        "layout_goal":layout_goal(index,layout)}


func track_mastery_count(index: int) -> int:
    if index < 0 or index >= TRACKS.size():
        return 0
    var mask: int = mastery_flags[index] & ALL_MASTERY_BITS
    return int(bool(mask & 1)) + int(bool(mask & 2)) + int(bool(mask & 4))

func mastery_count() -> int:
    var total := 0
    for track in range(TRACKS.size()):
        total += track_mastery_count(track)
    return total

func has_mastery(index: int, goal: int) -> bool:
    if index < 0 or index >= TRACKS.size() or goal < 0 or goal >= MASTERY_GOALS.size():
        return false
    return (mastery_flags[index] & (1 << goal)) != 0

func is_style_unlocked(style: int) -> bool:
    return style >= 0 and style < STYLE_NAMES.size() and (
        mastery_count() >= STYLE_THRESHOLDS[style])

func style_name() -> String:
    return STYLE_NAMES[selected_style]

func unlocked_style_count() -> int:
    var total := 0
    for i in range(STYLE_NAMES.size()):
        if is_style_unlocked(i):
            total += 1
    return total

func choose_style(style: int) -> bool:
    if not is_style_unlocked(style):
        return false
    if selected_style != style:
        selected_style = style
        save()
    return true

func cycle_style() -> int:
    # Unlock order is monotonic, but select via eligibility rather than
    # assuming a sequential progression. The first style is always free.
    for n in range(1,STYLE_NAMES.size()+1):
        var next: int = (selected_style+n)%STYLE_NAMES.size()
        if is_style_unlocked(next):
            choose_style(next)
            return selected_style
    return selected_style

func mastery_summary(index: int) -> String:
    if index < 0 or index >= TRACKS.size():
        return ""
    var parts: Array[String] = []
    for goal in range(MASTERY_GOALS.size()):
        parts.append(("%s " % MASTERY_GOALS[goal]) +
            ("✓" if has_mastery(index,goal) else "○"))
    return "  •  ".join(PackedStringArray(parts))

func complete_mastery(index: int, finished: bool,
    clean_passes: int, shortcut_completed: bool) -> Dictionary:
    # Caller is trusted solo finish logic only. Client/server results are
    # explicitly excluded at the game layer, and a DNF never grants stamps.
    var result: Dictionary = {"new_goals":[],"new_styles":[],
        "count":mastery_count(),"track_count":track_mastery_count(index)}
    if index < 0 or index >= TRACKS.size() or not finished:
        return result
    var previous_total: int = mastery_count()
    var earn: int = 1
    if clean_passes >= 1:
        earn |= 2
    if shortcut_completed:
        earn |= 4
    var before: int = mastery_flags[index]
    var delta: int = earn & (~before)
    if delta == 0:
        return result
    mastery_flags[index] = (before | earn) & ALL_MASTERY_BITS
    var new_goals: Array[String] = []
    for goal in range(MASTERY_GOALS.size()):
        if (delta & (1 << goal)) != 0:
            new_goals.append(MASTERY_GOALS[goal])
    var new_total: int = mastery_count()
    var new_styles: Array[String] = []
    for style in range(1,STYLE_NAMES.size()):
        var threshold: int = STYLE_THRESHOLDS[style]
        if previous_total < threshold and new_total >= threshold:
            new_styles.append(STYLE_NAMES[style])
    result["new_goals"] = new_goals
    result["new_styles"] = new_styles
    result["count"] = new_total
    result["track_count"] = track_mastery_count(index)
    save()
    return result


func precision_medal(index: int) -> String:
    if index < 0 or index >= TRACKS.size():
        return PRECISION_MEDALS[0]
    return PRECISION_MEDALS[clampi(precision_best[index],0,3)]

func award_precision(index: int, count: int, finished: bool) -> Dictionary:
    # Called exactly once during the trusted offline finished-race path.
    # 1, 2 and 3 genuine near-miss gates correspond to the three medals.
    var result := {"best":0,"new_record":false,"medal":"UNRANKED",
        "gates":0,"perfect_runs":precision_perfect_runs}
    if index < 0 or index >= TRACKS.size():
        return result
    result["best"] = precision_best[index]
    result["medal"] = precision_medal(index)
    if not finished or count < 0 or count > 3:
        return result
    var earned: int = clampi(count,0,3)
    result["gates"] = earned
    result["new_record"] = earned > precision_best[index]
    precision_best[index] = maxi(precision_best[index],earned)
    precision_total = mini(1000000,precision_total+earned)
    if earned == 3:
        precision_perfect_runs = mini(1000000,precision_perfect_runs+1)
    result["best"] = precision_best[index]
    result["medal"] = precision_medal(index)
    result["perfect_runs"] = precision_perfect_runs
    save()
    return result

func league_tier() -> int:
    var tier := 0
    for i in range(LEAGUE_LIMITS.size()):
        if league_points >= LEAGUE_LIMITS[i]:
            tier = i
    return tier

func league_name() -> String:
    return LEAGUE_TIERS[league_tier()]

func league_next_goal() -> int:
    var current: int = league_tier()
    return LEAGUE_LIMITS[current+1] if current+1 < LEAGUE_LIMITS.size() else LEAGUE_LIMITS[current]

func league_progress_label() -> String:
    if league_tier() == LEAGUE_TIERS.size()-1:
        return "LEGEND  •  %d REP  •  TOP LICENSE" % league_points
    return "%s  •  %d / %d REP" % [
        league_name(),league_points,league_next_goal()]

func league_races() -> int:
    var sum := 0
    for amount in league_runs:
        sum += amount
    return sum

func award_league(index: int, place: int, finished: bool,
    clean_passes: int, completed_shortcut: bool,
    precision_passes: int = 0) -> Dictionary:
    # The game calls this exactly once during trusted offline result finalization.
    # No client-supplied rank, claim IDs or network RPCs can reach this path.
    var result: Dictionary = {
        "earned":0,"previous":league_name(),"tier":league_name(),
        "promoted":false,"score":league_points,"next":league_next_goal()}
    if not finished or index < 0 or index >= TRACKS.size() or (
        place < 1 or place > MAX_RACE_RANK):
        return result
    var placement: int = 25 if place == 1 else (
        18 if place <= 3 else (
        12 if place <= 10 else (7 if place <= 20 else 4)))
    var clean: int = clampi(clean_passes,0,3)
    var points: int = 10+placement+clean*5+(8 if completed_shortcut else 0)
    # Purely cosmetic league reputation, only awarded from genuine
    # authoritative gate events on completed solo races; no speed perks.
    points += PRECISION_REP_PER_GATE*clampi(precision_passes,0,3)
    if clean == 3 and completed_shortcut:
        points += 5
    var old_tier: int = league_tier()
    league_points = mini(LEAGUE_SCORE_CAP,league_points+points)
    league_runs[index] = mini(1000000,league_runs[index]+1)
    league_clean_passes[index] = mini(1000000,league_clean_passes[index]+clean)
    if completed_shortcut:
        league_shortcuts[index] = mini(1000000,league_shortcuts[index]+1)
    result["earned"] = points
    result["tier"] = league_name()
    result["promoted"] = league_tier() > old_tier
    result["score"] = league_points
    result["next"] = league_next_goal()
    save()
    return result

func best_sector(index: int, sector: int) -> float:
    if index < 0 or index >= TRACKS.size() or sector < 0 or sector >= SECTORS_PER_TRACK:
        return 0.0
    return sector_best[index*SECTORS_PER_TRACK+sector]

func record_sectors(index: int, splits: Array[float]) -> Array[bool]:
    # Only completed races call this function. Reject invalid/missing sector data;
    # a malformed input must never poison the player's permanent records.
    var improved: Array[bool] = [false,false,false,false]
    if index < 0 or index >= TRACKS.size() or splits.size() != SECTORS_PER_TRACK:
        return improved
    for split in splits:
        if not is_finite(split) or split <= 0.0 or split >= 600.0:
            return improved
    for sector in range(SECTORS_PER_TRACK):
        var position := index*SECTORS_PER_TRACK + sector
        var prev := sector_best[position]
        if prev == 0.0 or splits[sector] < prev:
            sector_best[position] = splits[sector]
            improved[sector] = true
    if improved.has(true):
        save()
    return improved

func is_unlocked(index: int) -> bool:
    return index >= 0 and index < unlocked

func next_locked_requirement() -> String:
    if unlocked == 1:
        return "Finish TOP 10 on WOODWORKS to unlock SWITCHBACK."
    if unlocked == 2:
        return "Finish TOP 8 on SWITCHBACK to unlock GAUNTLET."
    return "All three circuits unlocked."

## Records or updates today's Daily Dash result. Only a genuinely finished run
## counts; the first finish of a new day extends or restarts the local streak,
## and later same-day runs may only improve the stored time. Progression
## counters (starts, finishes, bests, stars, unlocks, mastery, league, daily
## total) are never changed here, so the daily cannot be farmed for career rep.
func record_daily(day: int, key: String, place: int, time_seconds: float, finished: bool) -> Dictionary:
    var result := {"finished":false,"first":false,"improved":false,
        "best":daily_time if daily_day == day else 0.0,
        "place":daily_place if daily_day == day else 0,
        "streak":daily_streak_for(day),"new_streak":false,"total":daily_total}
    if day <= 0 or key.is_empty() or not finished or place < 1 or place > MAX_RACE_RANK:
        return result
    if not is_finite(time_seconds) or time_seconds <= 0.0 or time_seconds > 600.0:
        return result
    var first_day := false
    if daily_last_day != day:
        # A missed day resets the streak; a clock rolled backwards never
        # reduces the streak already earned, but cannot extend it either.
        if daily_last_day == day-1:
            daily_streak = daily_streak + 1
            result["new_streak"] = true
        elif day > daily_last_day:
            daily_streak = 1
            result["new_streak"] = true
        if day > daily_last_day:
            daily_last_day = day
            daily_total = mini(1000000, daily_total + 1)
            first_day = true
    if daily_day != day:
        daily_day = day
        daily_key = key
        daily_time = time_seconds
        daily_place = place
        result["first"] = true
        result["improved"] = true
    elif time_seconds < daily_time:
        daily_time = time_seconds
        daily_place = place
        result["improved"] = true
    result["finished"] = true
    result["best"] = daily_time
    result["place"] = daily_place
    result["streak"] = daily_streak
    result["total"] = daily_total
    result["first_day"] = first_day
    save()
    return result

## Current streak as shown to the player: alive only if the last completed
## daily is today or yesterday; otherwise the streak is effectively broken.
func daily_streak_for(day: int) -> int:
    if daily_last_day <= 0:
        return 0
    if daily_last_day >= day or daily_last_day == day-1:
        return daily_streak
    return 0

## Read-only snapshot for menus and results. Never mutates the save.
func daily_snapshot(day: int, key: String) -> Dictionary:
    var done_today: bool = daily_day == day and daily_key == key and daily_time > 0.0
    return {
        "done_today": done_today,
        "time": daily_time if done_today else 0.0,
        "place": daily_place if done_today else 0,
        "streak": daily_streak_for(day),
        "record_streak": daily_streak,
        "last_day": daily_last_day,
        "total": daily_total
    }
