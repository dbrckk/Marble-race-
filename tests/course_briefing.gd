extends SceneTree
## Real-world pre-race schematic and phone usability regression.
## The map is informational only, while the bottom race buttons stay fixed.
const MAP = preload("res://scripts/course_briefing.gd")
const PATH = preload("res://scripts/track_path.gd")
const ROUTE = preload("res://scripts/shortcut_route.gd")
const DIRECTOR = preload("res://scripts/race_director.gd")
const KICKERS = preload("res://scripts/arcade_bumpers.gd")
const ZONES = preload("res://scripts/course_mechanics.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_course_briefing.cfg"
    game.career.unlocked = 3
    game.ui.show_perks()
    await process_frame
    var overview: Control = game.ui.course_briefing
    var scroll: ScrollContainer = game.ui.perk_scroll
    var footer: Control = game.ui.start_button.get_parent()
    assert(overview != null and overview.name == "PhysicalCourseBriefingMap")
    assert(scroll != null and scroll.name == "PerkSelectionScroll")
    assert(scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO)
    assert(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED)
    assert(overview.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "Track map must not block mobile scrolling and taps")
    assert(footer.name == "FixedPerkActions")
    assert(not scroll.is_ancestor_of(game.ui.start_button),
        "START RACE must stay visible even if descriptions overflow")
    assert(not scroll.is_ancestor_of(footer.get_child(0)),
        "BACK must remain reachable even while the perk list scrolls")
    assert(game.ui.select_buttons.size() == 6)
    assert(not game.ui.start_button.disabled and game.ui.selected_name == "Grip Tape",
        "First briefing starts with a valid, freely changeable recommended perk")
    assert(game.ui.start_button.is_visible_in_tree())
    assert(overview.custom_minimum_size.y >= 120.0)
    var panel_end: float = game.ui.perk_panel.get_global_rect().end.y
    var button_bottom: float = game.ui.start_button.get_global_rect().end.y
    assert(button_bottom <= panel_end+1.0 and button_bottom > 0.0,
        "The pinned start action must not be clipped outside the card")
    assert(not scroll.is_ancestor_of(game.ui.course_strategy_label) and
        game.ui.course_strategy_label.get_theme_font_size("font_size") >= 23,
        "Main driving advice must be large and stay in view while scrolling")
    assert(game.ui.briefing_title.text == game.track_title())
    for button: Button in game.ui.select_buttons:
        assert(scroll.get_global_rect().encloses(button.get_global_rect()),
            "All six perk choices must be visible on entry before scrolling")
        assert(button.get_theme_font_size("font_size") >= 20)
    assert(not scroll.is_ancestor_of(overview) and
        overview.get_global_rect().end.y <= scroll.get_global_rect().position.y,
        "The real route preview must stay above the scroll and visible on entry")
    var last_perk: Button = game.ui.select_buttons[-1]
    var pointer := InputEventMouseMotion.new()
    pointer.position = last_perk.get_global_rect().get_center()
    root.push_input(pointer,true)
    var click := InputEventMouseButton.new()
    click.position = pointer.position
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    root.push_input(click,true)
    var release := click.duplicate() as InputEventMouseButton
    release.pressed = false
    root.push_input(release,true)
    await process_frame
    assert(game.ui.selected_name == "Head Start" and not game.ui.start_button.disabled,
        "The last visible perk must respond to a tap at its centre")
    var track_colors := []
    for track in range(3):
        assert(game.set_track(track))
        game.ui.show_perks()
        await process_frame
        assert(overview.course == track and overview.variation == game.race_variation)
        assert(game.ui.briefing_title.text == game.track_title())
        assert(game.ui.course_strategy_label.text.contains(
            "BRIDGE RIGHT" if ROUTE.side_for(track) > 0 else "BRIDGE LEFT"))
        assert(overview.describe().contains(
            "RIGHT SHORTCUT" if ROUTE.side_for(track) > 0 else "LEFT SHORTCUT"))
        track_colors.append(MAP.TRACK_COLORS[track])
        var physical: Node3D = game.shortcut_route
        for z in [-49.0,-63.0,-80.0,-103.0]:
            var location: Vector3 = physical.point_at(z)
            assert(overview.shortcut_point(z).distance_to(
                overview.project(z,location.x)) < 0.01,
                "The briefing branch must project real shortcut geometry")
        # The optional elevated deck must show its true physics altitude
        # on the same pre-race relief chart as the main road.
        for z in [-49.0,-63.0,-76.0,-89.0,-103.0]:
            var alt_mark: Vector2 = overview.shortcut_relief_point(z)
            var deck_top: float = physical.point_at(z).y+0.28
            var y_expected: float = overview.size.y*0.855-(
                deck_top-z*PATH.BASE_SLOPE)*overview.size.y*0.074
            assert(alt_mark.is_finite() and absf(alt_mark.y-y_expected) < 0.001,
                "Branch relief on the map must match the raised physical road")
        assert(overview.describe().contains("RAISED BRIDGE"),
            "Mobile course description should explain the new vertical risk")
        for z in [-22.0,-61.0,-106.0,-139.0,-166.0]:
            var mark: Vector2 = overview.relief_point(z)
            var actual_deviation: float = game.height_at(z)-(
                z*PATH.BASE_SLOPE)
            assert(mark.is_finite() and
                absf(mark.y-(overview.size.y*0.855-
                actual_deviation*overview.size.y*0.074)) < 0.001,
                "Elevation diagram must show real collider heights, not fake scenery")
        assert(overview.custom_minimum_size.y >= 170.0,
            "Terrain chart needs its own readable touch-safe briefing region")
        for i in range(DIRECTOR.EVENT_Z.size()):
            assert(overview.hazard_side_at(i) == game.race_director.side_at(i),
                "First course preview must use the real timed hazard side")
            var actual_z: float = game.race_director.event_z(i)
            assert(is_equal_approx(overview.hazard_z_at(i),actual_z),
                "The displayed hazard marker must show the real collider Z")
            var marker: Vector2 = overview.project(overview.hazard_z_at(i),
                PATH.center_at(actual_z,track)+(
                float(overview.hazard_side_at(i))*3.22))
            assert(marker.is_finite())
            assert(marker.x > 20.0 and marker.x < overview.size.x-10.0)
        assert(overview.project(12.0,0.0).x <
            overview.project(-185.0,0.0).x,
            "Course overview should show forward progress left to right")
        game.ui._choose_perk("Grip Tape")
        assert(not game.ui.start_button.disabled,
            "Touch selection must make the always-visible START button active")
        # The race_variation is the NEXT attempt, while built_variation may
        # show a previous session's course. The map must forecast correctly.
        for next_variant in range(3):
            game.race_variation = next_variant
            game.ui.show_perks()
            assert(overview.variation == next_variant)
            assert(game.ui.course_strategy_label.text.contains(
                "LAYOUT %d / 3" % (next_variant+1)),
                "The player should know which physical rematch layout comes next")
            game.start_race("Grip Tape")
            assert(game.built_variation == next_variant)
            assert(game.course_mechanics.variation == next_variant,
                "Biome zones must follow the same rematch as moving gates")
            assert(game.course_mechanics.zones.size() == ZONES.ZONE_Z.size())
            for index in range(ZONES.ZONE_Z.size()):
                var forecast: Vector3 = ZONES.placement_at(
                    index,track,next_variant)
                var active_zone: Node3D = game.course_mechanics.zones[index]
                assert(active_zone.global_position.distance_to(forecast) < 0.001,
                    "The actual authoritative zone must follow next rematch geometry")
                assert(overview.zone_marker(index).distance_to(
                    overview.project(forecast.z,forecast.x)) < 0.01,
                    "Pre-race zone markers must match physical power or hazard areas")
                assert(absf(forecast.x-PATH.center_at(forecast.z,track)) <= 3.31,
                    "Changing track lanes must not move a patch outside the rails")
            for station in range(KICKERS.STATION_Z.size()):
                for side in KICKERS.SIDES:
                    var actual: Vector3 = game.arcade_bumpers.location_at(station,side)
                    assert(overview.kicker_marker(station,side).distance_to(
                        overview.project(actual.z,actual.x)) < 0.01,
                        "Pre-race neon spring posts must match real collider placements")
            var landmarks: Array[Dictionary] = []
            for sector in range(game.CHECKPOINT_Z.size()+1):
                overview.focus_sector(sector)
                var bounds: Vector2 = overview.sector_bounds()
                assert(not overview.sector_landmarks.is_empty())
                var last_z := bounds.x
                for landmark in overview.sector_landmarks:
                    assert(landmark["z"] <= last_z and landmark["z"] > bounds.y)
                    assert(landmark["approach_z"] >= landmark["z"])
                    last_z = landmark["z"]
                landmarks.append_array(overview.sector_landmarks)
            for i in range(DIRECTOR.EVENT_Z.size()):
                assert(MAP.hazard_side(track,next_variant,i) ==
                    game.race_director.side_at(i),
                    "Previewed hazard side must match its built rematch")
                assert(is_equal_approx(overview.hazard_z_at(i),
                    game.race_director.event_z(i)),
                    "Previewed hazard Z must match the real obstacle in every rematch")
                var gate_z: float = game.race_director.event_z(i)
                var marking := game.race_director.get_node("GateApproachMarkings_%02d" % i) as MultiMeshInstance3D
                assert(marking.multimesh.instance_count == 12)
                var approach_z := DIRECTOR.approach_row_z(gate_z,2,track)
                assert(landmarks.any(func(feature: Dictionary) -> bool:
                    return feature["title"] == DIRECTOR.EVENT_NAMES[track] and (
                        is_equal_approx(feature["z"],gate_z) and is_equal_approx(feature["approach_z"],approach_z))),
                    "The sector approach chevron must match the first painted row at the real gate")
            if track == 1:
                for index in ZONES.ZONE_Z.size():
                    var first_grip_paint: Vector3 = game.course_mechanics.grip_mark_origins[index*ZONES.GRIP_MARK_OFFSETS.size()]
                    assert(landmarks.any(func(feature: Dictionary) -> bool:
                        return feature["title"] == "ICE PATCH" and (
                            is_equal_approx(feature["z"],float(ZONES.ZONE_Z[index])) and
                            is_equal_approx(feature["approach_z"],first_grip_paint.z))))
            game.return_to_menu()
        assert(game.ui.start_button.visible)
    assert(track_colors[0] != track_colors[1] and
        track_colors[1] != track_colors[2],
        "Each physical landscape needs its own course card colors")
    assert(MAP.hazard_side(0,0,-1) == 0)
    assert(MAP.hazard_side(0,0,99) == 0)
    assert(MAP.hazard_side(0,0,0) != MAP.hazard_side(0,1,0),
        "The upcoming obstacle side must rotate for rematches")
    game.return_to_menu()
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://qa_course_briefing.cfg"))
    print("COURSE_BRIEFING_PASS: real road map, sector landmarks and approach paint on 3x3 rematches, fixed phone actions")
    quit()
