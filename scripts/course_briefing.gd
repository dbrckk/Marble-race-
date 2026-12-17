extends Control
## Circuit schematic used in the briefing and solo results.
## All paths come from the same TrackPath / physical ShortcutRoute used by
## racing marbles. No fake physics, textures, downloads or extra cameras.
signal sector_selected(index: int)

const TRACK_PATH = preload("res://scripts/track_path.gd")
const SHORTCUT = preload("res://scripts/shortcut_route.gd")
const DIRECTOR = preload("res://scripts/race_director.gd")
const KICKERS = preload("res://scripts/arcade_bumpers.gd")
const RARE_ITEMS = preload("res://scripts/race_items.gd")
const ZONES = preload("res://scripts/course_mechanics.gd")
const OPENING = preload("res://scripts/opening_obstacles.gd")
const START_Z := 12.0
const TRACK_COLORS := [
    Color("#dfb77c"), Color("#9be4f1"), Color("#f4a079")]
const SIDE_COLORS := [
    Color("#ecd6a5"), Color("#9be7ff"), Color("#f7b188")]
const BACKGROUND := Color(0.065,0.088,0.12,0.95)
const SHEET_TONES := [Color("#271d1a"),Color("#132538"),Color("#2b1d27")]
const SHEET_LINES := [Color("#f0ba7e"),Color("#8de2ef"),Color("#ff9972")]
const SHEET_NAMES := ["WORKSHOP ROUTE DOSSIER","GLACIER ROUTE DOSSIER","FORGE ROUTE DOSSIER"]

const SECTOR_ACCENT := Color("#ffc18d")
const PracticeTiming = preload("res://scripts/practice_timing.gd")
const RELIEF_TOP_RATIO := 0.752
enum LandmarkRoute { MAIN, BRIDGE }

var stage: Node3D
var course := 0
var variation := 0
var drawn_sections := 0
var focused_sector := -1
var passage_span := Vector2.ZERO
var allow_sector_selection := false
var preparation_fr := false
var finish_z: float
var sector_landmarks: Array[Dictionary] = []

func _ready() -> void:
    name = "PhysicalCourseBriefingMap"
    custom_minimum_size = Vector2(0,178)
    mouse_filter = Control.MOUSE_FILTER_STOP if allow_sector_selection else Control.MOUSE_FILTER_IGNORE
    clip_contents = true

func configure(owner: Node3D, track: int, next_variation: int, french := false) -> void:
    stage = owner
    preparation_fr = french
    course = clampi(track,0,2)
    variation = posmod(next_variation,3)
    finish_z = stage.FINISH_Z
    focused_sector = -1
    passage_span = Vector2.ZERO
    sector_landmarks.clear()
    queue_redraw()

func focus_sector(index: int, loss_span := Vector2.ZERO) -> void:
    focused_sector = index
    passage_span = loss_span
    sector_landmarks = landmarks_for(stage,index)
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if not allow_sector_selection or not is_instance_valid(stage):
        return
    var pointer: bool = event is InputEventScreenTouch or (
        event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
    if not pointer or not event.is_pressed() or event.position.y >= size.y*RELIEF_TOP_RATIO:
        return
    var sector := 0
    for checkpoint in stage.CHECKPOINT_Z:
        if event.position.x < project(checkpoint,0.0).x:
            break
        sector += 1
    if sector != focused_sector:
        sector_selected.emit(sector)
    accept_event()

func sector_bounds() -> Vector2:
    return sector_bounds_for(stage,focused_sector)

static func sector_bounds_for(owner: Node3D, sector: int) -> Vector2:
    var exit: float = owner.FINISH_Z if sector == owner.CHECKPOINT_Z.size() else owner.sector_entry_z(sector+1)
    return Vector2(owner.sector_entry_z(sector),exit)

static func landmarks_for(stage: Node3D, sector: int) -> Array[Dictionary]:
    var landmarks: Array[Dictionary] = []
    var bounds := sector_bounds_for(stage,sector)
    var course: int = stage.selected_track
    var variation: int = stage.built_variation
    var opening: float = stage.first_obstacle_entry_z
    if is_finite(opening):
        var opening_edge := opening-OPENING.ENTRY_LEAD
        _add_landmark(landmarks,bounds,"OPENING OBSTACLES",opening_edge,TRACK_PATH.center_at(opening_edge,course),opening)
    if is_instance_valid(stage.final_obstacle_art):
        var approach: float = stage.final_obstacle_art.entry_z
        var edge := approach-OPENING.ENTRY_LEAD
        _add_landmark(landmarks,bounds,"FINAL OBSTACLES",edge,TRACK_PATH.center_at(edge,course),approach)
    for index in DIRECTOR.EVENT_Z.size():
        var z: float = DIRECTOR.event_z_for(course,variation,index)
        _add_landmark(landmarks,bounds,DIRECTOR.EVENT_NAMES[course],z,gate_x(course,variation,index,z),
            DIRECTOR.approach_row_z(z,2,course))
    var zone_lead := [ZONES.ZONE_LENGTH*0.5,ZONES.GRIP_MARK_OFFSETS[0],sqrt(ZONES.VENT_RADIUS_SQUARED)]
    for index in ZONES.ZONE_Z.size():
        var zone := ZONES.placement_at(index,course,variation)
        _add_landmark(landmarks,bounds,["SPEED STRIP","ICE PATCH","HEAT VENT"][course],zone.z,zone.x,zone.z+float(zone_lead[course]))
    for station in KICKERS.STATION_Z.size():
        var left := KICKERS.placement_at(station,-1,course,variation,true)
        var right := KICKERS.placement_at(station,1,course,variation,true)
        _add_landmark(landmarks,bounds,"SPRING POSTS",maxf(left.z,right.z),(left.x+right.x)*0.5,
            maxf(left.z,right.z)+KICKERS.RADIUS)
    var bridge: Node3D = stage.shortcut_route
    if is_instance_valid(bridge):
        _add_landmark(landmarks,bounds,"BRIDGE FORK",SHORTCUT.ENTRY_PORTAL_Z,bridge.point_at(SHORTCUT.ENTRY_PORTAL_Z).x,
            SHORTCUT.ENTRY_PORTAL_Z+SHORTCUT.FORK_ARROW_LEAD)
        _add_landmark(landmarks,bounds,"BRIDGE MERGE",SHORTCUT.EXIT_Z,bridge.point_at(SHORTCUT.EXIT_Z).x,
            SHORTCUT.RETURN_ARROW_Z[0],LandmarkRoute.BRIDGE)
    for landmark in landmarks:
        landmark["approach_z"] = minf(stage.race_start_z,landmark["approach_z"])
    landmarks.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a["z"] > b["z"])
    return landmarks

static func _add_landmark(landmarks: Array[Dictionary], bounds: Vector2, title: String,
        z: float, x: float, approach_z: float, route := LandmarkRoute.MAIN) -> void:
    if z <= bounds.x and z > bounds.y:
        landmarks.append({"title":title,"z":z,"x":x,"approach_z":approach_z,"route":route})

static func gate_x(course: int, variation: int, index: int, z: float) -> float:
    return TRACK_PATH.center_at(z,course)+float(hazard_side(course,variation,index))*(3.26 if course == 2 else 3.22)

static func hazard_side(track: int, next_variation: int, index: int) -> int:
    if index < 0 or index >= DIRECTOR.EVENT_Z.size():
        return 0
    return -1 if (index+clampi(track,0,2)+posmod(next_variation,3))%2 == 0 else 1

func hazard_side_at(index: int) -> int:
    return hazard_side(course,variation,index)

func hazard_z_at(index: int) -> float:
    return DIRECTOR.event_z_for(course,variation,index)

func kicker_marker(station: int, side: int) -> Vector2:
    var solo: bool = not is_instance_valid(stage) or not stage.net.is_active()
    var position: Vector3 = KICKERS.placement_at(station,side,course,variation,solo)
    return project(position.z,position.x)

func item_marker(index: int) -> Vector2:
    # Exactly the same absolute world-space placement as the collectible
    # mesh and its 3D pickup check in every one of the nine race layouts.
    var solo: bool = not is_instance_valid(stage) or not stage.net.is_active()
    var position: Vector3 = RARE_ITEMS.placement_at(index,course,variation,solo)
    return project(position.z,position.x)

func zone_marker(index: int) -> Vector2:
    # The briefing and the actual contact-zone geometry use one pure
    # placement function. It forecasts NEXT layout even while a previous
    # built race still exists in the scene.
    var position: Vector3 = ZONES.placement_at(index,course,variation)
    return project(position.z,position.x)

func describe() -> String:
    var side: String = "RIGHT" if SHORTCUT.side_for(course) > 0 else "LEFT"
    var hazard: String = DIRECTOR.EVENT_NAMES[course]
    var theme: String = ["WOODLAND • FAST ROLLING","GLACIER • ICY CORNERS",
        "FORGE • HOT AIR VENTS"][course]
    return "%s   •   %s   •   %s SHORTCUT   •   RAISED BRIDGE" % [theme,hazard,side]

func project(world_z: float, world_x: float) -> Vector2:
    # Main racing lane and bypass are drawn with shared absolute world X.
    var progress: float = clampf((START_Z-world_z)/(START_Z-finish_z),0.0,1.0)
    return Vector2(lerpf(19.0,maxf(20.0,size.x-19.0),progress),
        size.y*0.35-world_x*3.3)

func relief_point(world_z: float) -> Vector2:
    # Show changes in elevation relative to the continuous 8.5% baseline:
    # absolute altitude would hide the interesting local crests and dips.
    var deviation: float = TRACK_PATH.height_at(world_z,course)-(
        world_z*TRACK_PATH.BASE_SLOPE)
    return Vector2(project(world_z,0.0).x,
        size.y*0.855-deviation*size.y*0.074)

func shortcut_relief_point(world_z: float) -> Vector2:
    # The lower graph shows the actual top of the optional bridge beside
    # the original course, not an arbitrary painted rollercoaster curve.
    var altitude: float = TRACK_PATH.height_at(world_z,course)
    if is_instance_valid(stage) and is_instance_valid(stage.shortcut_route):
        altitude = stage.shortcut_route.point_at(world_z).y+0.28
    var deviation: float = altitude-world_z*TRACK_PATH.BASE_SLOPE
    return Vector2(project(world_z,0.0).x,
        size.y*0.855-deviation*size.y*0.074)

func shortcut_point(world_z: float) -> Vector2:
    if is_instance_valid(stage) and is_instance_valid(stage.shortcut_route):
        return project(world_z,stage.shortcut_route.point_at(world_z).x)
    var travel: float = clampf(
        (SHORTCUT.ENTRY_Z-world_z)/(SHORTCUT.ENTRY_Z-SHORTCUT.EXIT_Z),
        0.0,1.0)
    var x: float = TRACK_PATH.center_at(world_z,course)+float(
        SHORTCUT.side_for(course))*sin(PI*travel)*SHORTCUT.OUTER_OFFSET
    return project(world_z,x)

func _draw() -> void:
    var w: float = size.x
    var h: float = size.y
    if not is_instance_valid(stage) or w < 70.0 or h < 50.0:
        return
    var full := Rect2(Vector2(1,1),Vector2(w-2,h-2))
    var chart_top := h*RELIEF_TOP_RATIO
    _draw_sheet(full,chart_top)
    var sector_span := Vector2.ZERO
    if focused_sector >= 0:
        var bounds := sector_bounds()
        sector_span = Vector2(project(bounds.x,0.0).x,project(bounds.y,0.0).x)
        draw_rect(Rect2(sector_span.x,24.0,sector_span.y-sector_span.x,chart_top-25.0),
            Color(SECTOR_ACCENT,0.19))
        if passage_span != Vector2.ZERO:
            var first := project(passage_span.x,0.0).x
            var last := project(passage_span.y,0.0).x
            draw_rect(Rect2(first,26.0,last-first,chart_top-27.0),Color(PracticeTiming.PASSAGE_LOSS_COLOR,0.28))
            draw_line(Vector2(first,28.0),Vector2(last,28.0),PracticeTiming.PASSAGE_LOSS_COLOR,4.0)
    var main := PackedVector2Array()
    var detour := PackedVector2Array()
    drawn_sections = 0
    for i in range(65):
        var z: float = lerpf(START_Z,finish_z,float(i)/64.0)
        main.append(project(z,TRACK_PATH.center_at(z,course)))
        drawn_sections += 1
    for i in range(33):
        var z: float = lerpf(SHORTCUT.ENTRY_Z,SHORTCUT.EXIT_Z,float(i)/32.0)
        detour.append(shortcut_point(z))
    # Schematic underlays: the exterior route is intentionally presented as
    # a separate road rather than a fictional teleporting shortcut icon.
    var accent: Color = TRACK_COLORS[course]
    draw_polyline(main,Color(0.02,0.025,0.04,1.0),17.0,true)
    draw_polyline(main,accent.darkened(0.30),13.0,true)
    draw_polyline(main,accent.darkened(0.52),8.0,true)
    for i in range(0,main.size()-1,3):
        draw_line(main[i],main[mini(i+1,main.size()-1)],accent.lightened(0.34),1.6,true)
    draw_polyline(detour,Color(0.01,0.025,0.04,1.0),10.0,true)
    draw_polyline(detour,SIDE_COLORS[course],6.0,true)
    draw_circle(detour[0],4.6,SIDE_COLORS[course])
    draw_circle(detour[detour.size()-1],4.6,SIDE_COLORS[course])
    for checkpoint in stage.CHECKPOINT_Z:
        var dot: Vector2 = project(checkpoint,TRACK_PATH.center_at(checkpoint,course))
        draw_circle(dot,5.25,Color("#152333"))
        draw_circle(dot,3.4,Color("#e5f4eb"))
    for index in range(DIRECTOR.EVENT_Z.size()):
        var hazard_z: float = hazard_z_at(index)
        var marker: Vector2 = project(hazard_z,gate_x(course,variation,index,hazard_z))
        draw_circle(marker,6.0,Color(0.15,0.03,0.03,0.9))
        draw_circle(marker,4.0,Color("#ff6d62"))
        draw_circle(marker,1.5,Color("#fff0db"))
    # Two springy edge posts at each of three real racing seam stations.
    # Gold/cyan/coral rings are different from the red timed-hazard markers.
    for station in range(KICKERS.STATION_Z.size()):
        for side in KICKERS.SIDES:
            var point: Vector2 = kicker_marker(station,side)
            draw_circle(point,4.2,Color(0.03,0.07,0.10,0.94))
            draw_circle(point,2.8,KICKERS.COLORS[course])
    # Five physically effective strips, ice patches or Forge vents.
    # Small filled markers distinguish them from red moving gates and
    # the diamond-shaped human-only items without adding a HUD overlay.
    for index in range(ZONES.ZONE_Z.size()):
        var position: Vector2 = zone_marker(index)
        draw_circle(position,3.4,Color(0.02,0.03,0.05,0.96))
        draw_circle(position,2.2,ZONES.TRACK_COLORS[course])
    # Four rare, instant HUMAN-only powerups. The diamond shape is distinct
    # from circular kinetic hazards and bumper posts even on small screens.
    for index in range(RARE_ITEMS.ITEM_Z.size()):
        var position: Vector2 = item_marker(index)
        var offline: bool = not is_instance_valid(stage) or stage.net.role == "offline"
        var color: Color = RARE_ITEMS.COLORS[RARE_ITEMS.effect_at(index,course,variation,offline)]
        draw_circle(position,6.0,Color(0.015,0.025,0.04,0.97))
        draw_colored_polygon(PackedVector2Array([
            position+Vector2(0.0,-4.8),position+Vector2(4.8,0.0),
            position+Vector2(0.0,4.8),position+Vector2(-4.8,0.0)]),color)
        # Color-independent item names at a phone-safe small-map scale.
        var item_name: String = RARE_ITEMS.label_at(index,course,variation,offline)
        if preparation_fr:
            item_name = ["TURBO","SAUT","ONDE","ÉLAN STABLE","FRONDE","BOUCLIER"][
                RARE_ITEMS.effect_at(index,course,variation,offline)]
        draw_string(get_theme_default_font(),position+Vector2(7.0,3.0),item_name,
            HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#e5f1e9"))
    draw_circle(main[0],6.0,Color("#9bebcf"))
    draw_circle(main[main.size()-1],6.0,Color("#ffde85"))
    if focused_sector >= 0:
        _draw_sector_marker(sector_span.x,"ENTRY")
        _draw_sector_marker(sector_span.y,"EXIT")
        _draw_sector_landmarks(chart_top)
    # A separate real terrain profile makes the biome's physical hills
    # visible before choosing a perk. This never changes race mechanics.
    draw_rect(Rect2(1.0,chart_top,w-2.0,h-chart_top-1.0),
        SHEET_TONES[course].darkened(0.35),true)
    draw_line(Vector2(19.0,h*0.855),Vector2(w-19.0,h*0.855),
        Color(0.53,0.67,0.72,0.42),1.0)
    var relief := PackedVector2Array()
    for i in range(65):
        var z: float = lerpf(START_Z,finish_z,float(i)/64.0)
        relief.append(relief_point(z))
    # Paint the measured terrain into its own strip. Build a single
    # monotonic X polygon with a fixed floor, never crossing the plotted path.
    var wash := PackedVector2Array()
    for sample in relief:
        wash.append(Vector2(sample.x,minf(sample.y,h-3.0)))
    wash.append(Vector2(relief[relief.size()-1].x,h-2.0))
    wash.append(Vector2(relief[0].x,h-2.0))
    draw_colored_polygon(wash,Color(accent,0.13))
    draw_polyline(relief,accent.lightened(0.28),2.2,true)
    var raised_bridge := PackedVector2Array()
    for i in range(33):
        var z: float = lerpf(SHORTCUT.ENTRY_Z,SHORTCUT.EXIT_Z,float(i)/32.0)
        raised_bridge.append(shortcut_relief_point(z))
    draw_polyline(raised_bridge,SIDE_COLORS[course],2.2,true)
    draw_string(get_theme_default_font(),Vector2(9.0,h-5.0),
        "RELIEF MESURÉ DU CIRCUIT" if preparation_fr else "PHYSICAL TERRAIN  •  RELIEF FROM BASE GRADE",
        HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(0.69,0.83,0.85,0.84))

func _draw_sheet(full: Rect2, chart_top: float) -> void:
    var tone: Color = SHEET_TONES[course]
    var accent: Color = SHEET_LINES[course]
    draw_rect(full,tone)
    draw_rect(full,Color(accent,0.38),false,1.0)
    # Quiet engineering-paper motifs never cover map landmarks.
    var middle := Rect2(2.0,23.0,size.x-4.0,chart_top-25.0)
    var ink := Color(accent,0.09)
    if course == 0:
        for line in range(1,5):
            var y := middle.position.y+middle.size.y*float(line)/5.0
            draw_line(Vector2(middle.position.x,y),Vector2(middle.end.x,y),ink,1.0,true)
    else:
        var rise := minf(38.0,middle.size.y*0.47)
        for column in range(0,maxi(0,int(middle.size.x-90.0)),58):
            var x := 24.0+float(column)
            var low := middle.end.y-3.0
            if course == 1:
                var upper := middle.position.y+4.0
                draw_polyline(PackedVector2Array([Vector2(x-12.0,low),Vector2(x+5.0,upper),
                    Vector2(x+25.0,low)]),ink,1.0,true)
            else:
                draw_line(Vector2(x,low),Vector2(x+rise,middle.position.y+3.0),ink,1.0,true)

    var checkpoints: Array[float] = [START_Z]
    for checkpoint in stage.CHECKPOINT_Z:
        checkpoints.append(float(checkpoint))
    checkpoints.append(finish_z)
    for i in range(checkpoints.size()-1):
        var first := project(checkpoints[i],0.0).x
        var last := project(checkpoints[i+1],0.0).x
        if i%2 == 0:
            draw_rect(Rect2(first,23.0,last-first,chart_top-24.0),Color(accent,0.042))
        if i > 0:
            draw_dashed_line(Vector2(first,23.0),Vector2(first,chart_top-1.0),
                Color(accent,0.30),1.0,5.0)
        if focused_sector < 0 and size.x >= 410.0:
            draw_string(get_theme_default_font(),Vector2(first,chart_top-5.0),
                ("SECTEUR %02d" if preparation_fr else "SECTOR %02d") % (i+1),
                HORIZONTAL_ALIGNMENT_CENTER,last-first,10,Color(accent,0.77))
    if focused_sector < 0:
        draw_rect(Rect2(1.0,1.0,size.x-2.0,20.0),tone.darkened(0.30))
        var font := get_theme_default_font()
        var title: String = ["PLAN DE L’ATELIER","PLAN DU GLACIER","PLAN DE LA FORGE"][
            course] if preparation_fr else SHEET_NAMES[course]
        draw_string(font,Vector2(11.0,15.0),title,
            HORIZONTAL_ALIGNMENT_LEFT,-1,12,accent.lightened(0.22))
        if size.x >= 390.0:
            var tag := ("TRACÉ %02d  /  PONT SURÉLEVÉ" if preparation_fr else (
                "LAYOUT %02d  /  RAISED BRIDGE")) % (variation+1)
            draw_string(font,Vector2(size.x*0.55,15.0),tag,
                HORIZONTAL_ALIGNMENT_RIGHT,size.x*0.45-11.0,11,Color("#e2f1f5"))

func _draw_sector_marker(x: float, caption: String) -> void:
    var font := get_theme_default_font()
    var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
    var label_x := clampf(x-width*0.5,8.0,size.x-width-8.0)
    draw_string(font,Vector2(label_x,20.0),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16,SECTOR_ACCENT)
    draw_dashed_line(Vector2(x,25.0),Vector2(x,size.y*RELIEF_TOP_RATIO-2.0),SECTOR_ACCENT,2.0,6.0)

func _draw_sector_landmarks(chart_top: float) -> void:
    var badge_y := chart_top-25.0
    var approach_y := chart_top-7.0
    var next_badge_x := 12.0
    var spacing := minf(23.0,(size.x-24.0)/maxi(1,sector_landmarks.size()))
    var font := get_theme_default_font()
    for index in sector_landmarks.size():
        var landmark := sector_landmarks[index]
        var point := project(landmark["z"],landmark["x"])
        var remaining := sector_landmarks.size()-index-1
        var badge := Vector2(clampf(point.x,next_badge_x,size.x-12.0-spacing*remaining),badge_y)
        next_badge_x = badge.x+spacing
        draw_circle(point,9.0,SECTOR_ACCENT,false,2.0,true)
        draw_line(point+Vector2(0.0,9.0),badge,Color(SECTOR_ACCENT,0.75),1.2,true)
        draw_circle(badge,10.0,BACKGROUND)
        draw_circle(badge,10.0,SECTOR_ACCENT,false,1.4,true)
        draw_string(font,badge+Vector2(-10.0,4.5),str(index+1),HORIZONTAL_ALIGNMENT_CENTER,20.0,13,SECTOR_ACCENT)
        var lead := Vector2(project(landmark["approach_z"],0.0).x,approach_y)
        draw_line(lead,Vector2(point.x,approach_y),Color(SECTOR_ACCENT,0.36),1.0)
        draw_polyline(PackedVector2Array([lead+Vector2(-3.0,-4.0),lead+Vector2(2.0,0.0),
            lead+Vector2(-3.0,4.0)]),SECTOR_ACCENT,1.7,true)
