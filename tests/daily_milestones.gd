extends SceneTree
## Daily Dash retention polish: streak milestones, next-goal copy, milestone
## celebration in results and Play Store link in share text.
const DailyDash = preload("res://scripts/daily_dash.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    assert(DailyDash.next_streak_milestone(0) == 3, "First milestone is 3 days")
    assert(DailyDash.next_streak_milestone(2) == 3, "Streak 2 targets 3 days")
    assert(DailyDash.next_streak_milestone(3) == 7, "Streak 3 targets 7 days")
    assert(DailyDash.next_streak_milestone(7) == 14, "Streak 7 targets 14 days")
    assert(DailyDash.next_streak_milestone(14) == 30, "Streak 14 targets 30 days")
    assert(DailyDash.next_streak_milestone(60) == 100, "Streak 60 targets 100 days")
    assert(DailyDash.next_streak_milestone(100) == 0, "Streak 100 is the top milestone")
    assert(DailyDash.is_streak_milestone(3) and DailyDash.is_streak_milestone(7) and
        DailyDash.is_streak_milestone(30) and not DailyDash.is_streak_milestone(4),
        "Only configured streaks are milestones")
    assert(DailyDash.goal_text(0) == "STREAK GOAL 3",
        "A fresh player sees the 3-day goal")
    assert(DailyDash.goal_text(2) == "GOAL 3" and
        DailyDash.goal_text(3) == "MILESTONE 3" and
        DailyDash.goal_text(101) == "STREAK MASTER",
        "Daily card goal copy follows the current streak")
    assert(DailyDash.milestone_note(2) == "NEXT MILESTONE 1 DAY",
        "One remaining day must use the singular")
    assert(DailyDash.milestone_note(4) == "NEXT MILESTONE 3 DAYS",
        "Multiple remaining days must use the plural")
    assert(DailyDash.milestone_note(3) == "3-DAY MILESTONE!" and
        DailyDash.milestone_note(100) == "100-DAY MILESTONE!",
        "Reached milestones are celebrated")

    var info: Dictionary = DailyDash.info_for_date(2026,12,21)
    var text: String = DailyDash.share_text(info,42.25,3,true,3,"Woodworks","Grip Tape")
    assert(text.contains("3-day streak | 3-DAY MILESTONE!"),
        "Share text must celebrate a reached milestone")
    assert(text.contains(DailyDash.STORE_URL),
        "Share text must carry the Play Store link")
    var next_text: String = DailyDash.share_text(info,45.0,5,true,2,"Woodworks","Grip Tape")
    assert(next_text.contains("2-day streak | NEXT 3-DAY GOAL"),
        "Share text must show the next streak goal")

    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    stage.career.save_path = "user://qa_daily_milestones.cfg"
    stage.set_process(false)
    stage.set_physics_process(false)
    var today: Dictionary = DailyDash.today()
    var day: int = int(today["day"])
    stage.career.daily_streak = 2
    stage.career.daily_last_day = day - 1
    stage.ui.show_menu()
    stage.ui._refresh_daily_card()
    assert(stage.ui.daily_button.text.contains("GOAL 3"),
        "Menu daily card must show the next streak goal")
    stage.career.daily_streak = 3
    stage.career.daily_last_day = day
    stage.ui._refresh_daily_card()
    assert(stage.ui.daily_button.text.contains("MILESTONE 3"),
        "Menu daily card must celebrate a reached milestone")

    stage.daily_info = today
    stage.last_result = {
        "daily": true, "daily_streak": 3, "daily_best": 42.0,
        "daily_place": 2, "daily_improved": true
    }
    var summary: String = stage.ui._daily_summary("01  Test  42.00s\n",true,42.0,2)
    assert(summary.contains("3-DAY MILESTONE!"),
        "Results summary must celebrate a reached milestone")
    stage.last_result["daily_streak"] = 4
    summary = stage.ui._daily_summary("01  Test  42.00s\n",true,42.0,2)
    assert(summary.contains("NEXT MILESTONE 3 DAYS"),
        "Results summary must show the next milestone countdown")

    stage.queue_free()
    for i in range(3):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_daily_milestones.cfg"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marble_settings.cfg"))
    print("DAILY_MILESTONES_PASS: 3/7/14/30/60/100 milestones, menu goal copy, results celebration and store link in shares")
