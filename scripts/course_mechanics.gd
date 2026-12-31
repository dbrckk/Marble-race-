extends Node3D
## Deterministic biome-specific racing hazards and optional racing-line bonuses.
## All physical changes run offline or on the dedicated server, never on clients.
## Unlike rare items, natural hazards and surface zones affect AI as well.
const ZONE_Z := [-22.0, -61.0, -98.0, -139.0, -168.0]
# Three authored lane patterns give rematches genuinely different choices.
# Layout zero preserves the existing course, while the other two change
# the physical zones and their race-line consequences, not just decoration.
const LANE_PATTERNS := [
    [-3.3,3.3,-3.3,3.3,-3.3],
    [3.3,-3.3,3.3,-3.3,3.3],
    [-3.3,-3.3,3.3,3.3,-3.3]
]
const TRACK_PATH = preload("res://scripts/track_path.gd")
const FEEDBACK = preload("res://scripts/race_feedback.gd")
const TRACK_COLORS := [Color("#e6b56e"), Color("#8beaff"), Color("#ff8759")]
const ZONE_WIDTH := 3.4
const ZONE_LENGTH := 6.5
const ICE_SLAB_Y := 0.024
const ICE_SLAB_THICKNESS := 0.065
const ICE_PAINT_Y := ICE_SLAB_Y+ICE_SLAB_THICKNESS*0.5+0.020
const GRIP_MARK_OFFSETS := [13.0,10.2,7.4,4.6,1.8]
const ICE_SHUTTER_GAP := 12.0
const VENT_RADIUS_SQUARED := 2.45
const LAVA_CYCLE := 4.8
const LAVA_ACTIVE := 1.35
const VENT_WINDUP := 0.78
const VENT_WARNING_SECONDS := 1.55
# One optional technical line per remixed solo course; the physics and
# records of Daily Dash, online races and introductory layouts are untouched.
const TECHNICAL_STATION := 1
const TECHNICAL_WIDTH := 0.74 # half-width for marble center
const TECHNICAL_SPEED := 5.0
const TECHNICAL_REWARD := 0.65
const TECHNICAL_NAMES := ["TIMBER PRECISION","ICE CONTROL","COOL CROSSING"]
const CONTACT_PULSE_SECONDS := 0.52
const SPEED_MARK_REST := Color("#fff2b6")
const ICE_MARK_REST := Color("#ccf7ff")
const CONTACT_TINTS := [Color("#fffdf0"),Color("#55e6f4")]
var game: Node3D
var track_id := 0
var variation := 0
var zones: Array[Node3D] = []
var active_marks: Array[MeshInstance3D] = []
var vent_rims: Array[MeshInstance3D] = []
var vent_grates: Array[MultiMeshInstance3D] = []
var contact_marks: Array[MultiMeshInstance3D] = []
var contact_pulses := PackedFloat32Array()
var grip_mark_origins: Array[Vector3] = []
var ice_exit_shutters: Array[int] = []
var collected: Dictionary = {}
var last_burst: Dictionary = {}
var race_clock := 0.0
var zone_racers: Array[RigidBody3D] = []
var zone_samples := PackedVector3Array()
var technical_enabled := false
var technical_samples: Dictionary = {}
var technical_entered: Dictionary = {}
var technical_awarded: Dictionary = {}

static func lane_offset(index: int, track: int, layout: int) -> float:
    if index < 0 or index >= ZONE_Z.size():
        return 0.0
    return float(LANE_PATTERNS[posmod(layout,3)][
        (index+clampi(track,0,2))%ZONE_Z.size()])

static func placement_at(index: int, track: int, layout: int) -> Vector3:
    if index < 0 or index >= ZONE_Z.size():
        return Vector3.ZERO
    var z: float = ZONE_Z[index]
    return Vector3(TRACK_PATH.center_at(z,track)+lane_offset(
        index,track,layout),TRACK_PATH.height_at(z,track)+0.035,z)

func setup(owner: Node3D, course_id: int, next_layout: int = 0) -> void:
    game = owner
    track_id = clampi(course_id,0,2)
    variation = posmod(next_layout,3)
    for i in range(ZONE_Z.size()):
        var zone := Node3D.new()
        var kind := _kind()
        zone.name = "%sZone_%02d" % [kind.capitalize(),i]
        zone.position = placement_at(i,track_id,variation)
        add_child(zone)
        zones.append(zone)
        if track_id == 2:
            _vent_visual(zone,i)
        else:
            _ribbon_visual(zone)
            if track_id == 1:
                _ice_collision(zone)
    if track_id == 1:
        _find_ice_exit_shutters()
        _ice_grip_guides()
    technical_enabled = bool(game.board.get_meta("solo_mid_remix",false))
    if technical_enabled:
        _technical_visual(zones[TECHNICAL_STATION])
    reset_round()

func _kind() -> String:
    return ["speed","ice","vent"][track_id]

func upcoming_lane(at: Vector3, velocity: Vector3, downstream_limit: float) -> Dictionary:
    if track_id == 0 or not at.is_finite() or not velocity.is_finite() or is_nan(downstream_limit):
        return {}
    var speed := maxf(2.0,-velocity.z)
    var reach := clampf(speed*1.6,12.0,27.0)
    var half_depth: float = sqrt(VENT_RADIUS_SQUARED) if track_id == 2 else ZONE_LENGTH*0.5
    for index in range(zones.size()):
        var center := zones[index].global_position
        # Use the leading edge for the display and the center for lateral drift.
        var distance := at.z-center.z
        var entry := maxf(0.0,distance-half_depth)
        if center.z > downstream_limit or distance < -half_depth or entry > reach:
            continue
        var left := lane_offset(index,track_id,variation) < 0.0
        var hint := {"index":index, "side":"LEFT" if left else "RIGHT",
            "other":"RIGHT" if left else "LEFT", "distance":ceili(entry), "eta":entry/speed}
        if track_id == 1:
            var entry_x := FEEDBACK.projected_lane_x(at.x,velocity.x,entry/speed)
            var exit_x := FEEDBACK.projected_lane_x(at.x,velocity.x,
                maxf(0.0,distance+half_depth)/speed)
            # A racer can slide onto the ice after its center passes.
            # The bounded drift is monotonic, so both endpoints suffice.
            hint["on_line"] = minf(entry_x,exit_x) < center.x+ZONE_WIDTH*0.5 and (
                maxf(entry_x,exit_x) > center.x-ZONE_WIDTH*0.5)
            hint["on_ice"] = entry <= 0.0 and absf(at.x-center.x) < ZONE_WIDTH*0.5 and (
                absf(at.y-center.y) <= 1.7)
            var shutter := ice_exit_shutters[index]
            hint["exit_shutter"] = shutter
            hint["grip_center"] = shutter >= 0 and game.race_director.side_at(shutter) == (
                -signf(lane_offset(index,track_id,variation)))
        else:
            var clock: float = game.race_time if game.net.role == "client" else race_clock
            hint["active"] = is_finite(vent_contact_eta(index,clock,speed,distance,half_depth))
            var contact := vent_line_contact_eta(index,clock,speed,distance,
                at.x-center.x,velocity.x)
            hint["on_line"] = is_finite(contact)
            if hint["on_line"]:
                hint["contact_eta"] = contact
        return hint
    return {}

# A full crossing interval is shared by the HUD and AI, so an eruption
# beginning before the marble clears the vent is never treated as safe.
func vent_contact_eta(index: int, clock: float, speed: float,
        distance: float, half_depth: float) -> float:
    if index < 0 or index >= ZONE_Z.size() or not is_finite(clock) or (
            not is_finite(speed) or speed <= 0.0 or not is_finite(distance) or
            not is_finite(half_depth) or half_depth <= 0.0):
        return INF
    var enter := maxf(0.0,(distance-half_depth)/speed)
    var leave := (distance+half_depth)/speed
    return _hot_in_window(index,clock,enter,leave)

static func _hot_in_window(index: int, clock: float, enter: float, leave: float) -> float:
    if leave < enter:
        return INF
    var phase := fposmod(clock+enter+float(index)*1.19,LAVA_CYCLE)
    var hot := enter if phase < LAVA_ACTIVE else enter+LAVA_CYCLE-phase
    return hot if hot <= leave else INF

# Exact line/circle contact over each segment of the existing 0.4 second
# drift forecast. Unlike a center-only chord, this detects an edge that
# the player actually crosses before lateral prediction comes to rest.
static func _circle_window(origin: Vector2, velocity: Vector2, duration: float) -> Vector2:
    if not origin.is_finite() or not velocity.is_finite() or (
            not is_finite(duration) or duration < 0.0):
        return Vector2(INF,-INF)
    var speed_sq := velocity.length_squared()
    var inside: bool = origin.length_squared() <= VENT_RADIUS_SQUARED
    if speed_sq <= 0.000001:
        return Vector2(0.0,duration) if inside else Vector2(INF,-INF)
    var dot := origin.dot(velocity)
    var discriminant := dot*dot-speed_sq*(origin.length_squared()-VENT_RADIUS_SQUARED)
    # A tangent is an instantaneous contact; a stationary marble already
    # inside the vent remains exposed for the full prediction interval.
    if discriminant < 0.0:
        return Vector2(INF,-INF)
    var root := sqrt(maxf(0.0,discriminant))
    var enter := maxf(0.0,(-dot-root)/speed_sq)
    var leave := minf(duration,(-dot+root)/speed_sq)
    return Vector2(enter,leave) if enter <= leave else Vector2(INF,-INF)

func vent_line_contact_eta(index: int, clock: float, speed: float,
        distance: float, lateral: float, lateral_speed: float) -> float:
    if index < 0 or index >= ZONE_Z.size() or not is_finite(clock) or (
            not is_finite(speed) or speed <= 0.0 or not is_finite(distance) or
            not is_finite(lateral) or not is_finite(lateral_speed)):
        return INF
    var drift := clampf(lateral_speed,-5.0,5.0)
    # Preserve the exact existing chord calculation for straight lines.
    if is_zero_approx(drift):
        # A parallel line outside the circular footprint never touches lava.
        # Clamping a negative radicand to zero incorrectly reported a hit.
        var lateral_sq: float = lateral*lateral
        if lateral_sq > VENT_RADIUS_SQUARED:
            return INF
        var chord := sqrt(maxf(0.0,VENT_RADIUS_SQUARED-lateral_sq))
        return vent_contact_eta(index,clock,speed,distance,chord)
    var origin := Vector2(lateral,distance)
    var velocity := Vector2(drift,-speed)
    var window := _circle_window(origin,velocity,0.40)
    if window.is_finite():
        var hot := _hot_in_window(index,clock,window.x,window.y)
        if is_finite(hot):
            return hot
    var next_origin := origin+velocity*0.40
    # After the drift prediction settles, the remaining straight trajectory
    # is safe when it lies entirely outside the vent radius.
    var lateral_sq: float = next_origin.x*next_origin.x
    if lateral_sq > VENT_RADIUS_SQUARED:
        return INF
    var chord := sqrt(maxf(0.0,VENT_RADIUS_SQUARED-lateral_sq))
    var later := vent_contact_eta(index,clock+0.40,speed,next_origin.y,chord)
    return 0.40+later if is_finite(later) else INF

func _ribbon_visual(zone: Node3D) -> void:
    var art := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(ZONE_WIDTH,0.055,ZONE_LENGTH)
    art.mesh = mesh
    art.rotation.x = -atan(game.track_grade_at(zone.position.z))
    art.position.y = 0.035
    if track_id == 1:
        art.name = "GlacierIceSurface"
        mesh.size.y = 0.014
        art.position.y = ICE_SLAB_Y+ICE_SLAB_THICKNESS*0.5
    # Authored station variation: each physical zone has a recognizable
    # surface identity without spawning additional geometry or draw calls.
    # Preserve contrast against the existing painted chevrons and grip cues.
    var station: int = maxi(0,zones.size()-1)
    var tint: Color = TRACK_COLORS[track_id]
    var emission: Color = TRACK_COLORS[track_id]
    var roughness: float = 0.22 if track_id == 1 else 0.52
    if track_id == 1:
        var frost_palette := [
            Color("#388ab3"),Color("#317f9d"),Color("#427cba"),
            Color("#367fba"),Color("#397d9f")
        ]
        tint = frost_palette[station%frost_palette.size()]
        emission = Color("#7ddaff")
        roughness = 0.16+0.035*float(station%3)
    else:
        var wood_palette := [
            Color("#cfa35b"),Color("#d3b06b"),Color("#c79551"),
            Color("#d6aa61"),Color("#c9a06a")
        ]
        tint = wood_palette[station%wood_palette.size()]
        emission = Color("#e6b56e")
        roughness = 0.45+0.055*float(station%3)
    art.material_override = game._sculpt_mat(tint,0.32,false,roughness,0.25,false,emission)
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    zone.add_child(art)
    if track_id == 1:
        _ice_markings(zone,art.rotation.x)
        return
    # Three double-arm chevrons are baked into a single draw batch.
    # Their coordinates use the actual strip slope, so the paint never
    # floats above the downhill ribbon or disappears beneath it.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = BoxMesh.new()
    batch.instance_count = 12
    var slot := 0
    for row in range(3):
        var z := 2.15-float(row)*2.12
        for flank in [-1.0,1.0]:
            var angle := Basis(Vector3.UP,flank*0.55)
            var center := Vector3(flank*0.60,0.0,z+0.14)
            batch.set_instance_transform(slot,Transform3D(
                angle.scaled_local(Vector3(1.40,0.025,0.30)),center))
            batch.set_instance_color(slot,Color("#4b3426"))
            batch.set_instance_transform(slot+1,Transform3D(
                angle.scaled_local(Vector3(1.25,0.020,0.14)),center+Vector3.UP*0.016))
            batch.set_instance_color(slot+1,SPEED_MARK_REST)
            slot += 2
    var ink := StandardMaterial3D.new()
    ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.vertex_color_use_as_albedo = true
    var marks := MultiMeshInstance3D.new()
    marks.name = "SpeedLaneChevrons"
    marks.multimesh = batch
    marks.material_override = ink
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    marks.rotation.x = art.rotation.x
    marks.position.y = art.position.y+0.052
    zone.add_child(marks)
    contact_marks.append(marks)

func _ice_markings(zone: Node3D, pitch: float) -> void:
    # This entire batch shares the physical slab's X/Z bounds and slope.
    var ink := StandardMaterial3D.new()
    ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.vertex_color_use_as_albedo = true
    var strip := BoxMesh.new()
    strip.size = Vector3.ONE
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = strip
    batch.instance_count = 12
    for edge in range(2):
        var side := -1.0 if edge == 0 else 1.0
        batch.set_instance_transform(edge,Transform3D(
            Basis().scaled(Vector3(0.16,0.016,ZONE_LENGTH)),
            Vector3(side*(ZONE_WIDTH*0.5-0.08),0.0,0.0)))
        batch.set_instance_color(edge,ICE_MARK_REST)
        batch.set_instance_transform(edge+2,Transform3D(
            Basis().scaled(Vector3(ZONE_WIDTH-0.32,0.016,0.21)),
            Vector3(0.0,0.0,side*(ZONE_LENGTH*0.5-0.105))))
        batch.set_instance_color(edge+2,ICE_MARK_REST)
    for row in range(4):
        var z := 2.42-float(row)*1.61
        for edge in range(2):
            var side := -1.0 if edge == 0 else 1.0
            var slot := 4+row*2+edge
            var angle := Basis(Vector3.UP,side*0.71)
            batch.set_instance_transform(slot,Transform3D(
                angle.scaled_local(Vector3(1.68,0.015,0.14)),
                Vector3(side*0.63,0.002,z+0.18)))
            batch.set_instance_color(slot,Color("#123951"))
    var marks := MultiMeshInstance3D.new()
    marks.name = "IceLaneEdgesAndChevrons"
    marks.multimesh = batch
    marks.material_override = ink
    marks.position.y = ICE_PAINT_Y
    marks.rotation.x = pitch
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    zone.add_child(marks)
    contact_marks.append(marks)

func _find_ice_exit_shutters() -> void:
    var director: Node3D = game.race_director
    for zone in zones:
        var exit_z := zone.position.z-ZONE_LENGTH*0.5
        var next_gate: Dictionary = director.event_ahead(exit_z,INF,ICE_SHUTTER_GAP)
        ice_exit_shutters.append(int(next_gate.get("index",-1)))

func _ice_grip_guides() -> void:
    # Twin painted arms on the regular road, running into the clear side.
    # Both the black backing and amber paint share one static GPU batch.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = BoxMesh.new()
    batch.instance_count = zones.size()*GRIP_MARK_OFFSETS.size()*4
    var slot := 0
    for index in range(zones.size()):
        var zone := zones[index]
        var dry_side := -signf(lane_offset(index,track_id,variation))
        var shutter := ice_exit_shutters[index]
        var grip_center: bool = shutter >= 0 and game.race_director.side_at(shutter) == dry_side
        for row in range(GRIP_MARK_OFFSETS.size()):
            var z: float = zone.position.z+GRIP_MARK_OFFSETS[row]
            var section_z: float = 8.0-roundf((8.0-z)/game.SEGMENT_LENGTH)*game.SEGMENT_LENGTH
            var seam_z := section_z+(6.0 if z > section_z else -6.0)
            var pitch := -atan(game.track_grade_at(section_z))
            var y: float = game.height_at(section_z)-0.34+0.325/cos(pitch)-tan(pitch)*(z-section_z)
            if absf(z-seam_z) < 1.4:
                var seam_pitch := -atan(game.track_grade_at(seam_z))
                var seam_y: float = game.height_at(seam_z)-0.34+0.33/cos(seam_pitch)-tan(seam_pitch)*(z-seam_z)
                if seam_y > y:
                    pitch = seam_pitch
                    y = seam_y
            var progress := float(row)/float(GRIP_MARK_OFFSETS.size()-1)
            var end_offset := 0.50 if grip_center else 3.10
            var x: float = game.track_center_at(section_z)+dry_side*lerpf(1.95,end_offset,progress)
            var center := Vector3(x,y+0.055,z)
            grip_mark_origins.append(center)
            var road_basis := Basis(Vector3.RIGHT,pitch)
            for flank in [-1.0,1.0]:
                var pose := road_basis*Basis(Vector3.UP,flank*0.58)
                var at := center+Vector3(flank*0.47,0.0,0.0)
                batch.set_instance_transform(slot,Transform3D(
                    pose.scaled_local(Vector3(1.25,0.022,0.34)),at))
                batch.set_instance_color(slot,Color("#192632"))
                batch.set_instance_transform(slot+1,Transform3D(
                    pose.scaled_local(Vector3(1.08,0.015,0.185)),at+Vector3.UP*0.022))
                batch.set_instance_color(slot+1,Color("#ffda8c"))
                slot += 2
    var paint := StandardMaterial3D.new()
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.vertex_color_use_as_albedo = true
    var guides := MultiMeshInstance3D.new()
    guides.name = "GlacierGripApproach"
    guides.multimesh = batch
    guides.material_override = paint
    guides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(guides)

func _ice_collision(zone: Node3D) -> void:
    # A very shallow, low-friction physical slab; no tall edge blocking 30 racers.
    var surface := StaticBody3D.new()
    surface.name = "LowFrictionIce"
    surface.rotation.x = -atan(game.track_grade_at(zone.position.z))
    surface.position.y = ICE_SLAB_Y
    var friction := PhysicsMaterial.new()
    friction.friction = 0.04
    friction.rough = false
    friction.bounce = 0.02
    surface.physics_material_override = friction
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(ZONE_WIDTH,ICE_SLAB_THICKNESS,ZONE_LENGTH)
    hit.shape = shape
    surface.add_child(hit)
    zone.add_child(surface)

func _vent_visual(zone: Node3D, index: int) -> void:
    var rim := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.outer_radius = sqrt(VENT_RADIUS_SQUARED)
    torus.inner_radius = torus.outer_radius-0.12
    torus.rings = 24
    torus.ring_segments = 8
    rim.mesh = torus
    var metal: ShaderMaterial = game._sculpt_mat(Color("#4b4045"),0.0,false,0.38,0.72,false)
    var rim_material := StandardMaterial3D.new()
    rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rim_material.albedo_color = Color("#46545c")
    rim.material_override = rim_material
    rim.rotation.x = -atan(game.track_grade_at(zone.position.z))
    rim.position.y = 0.095
    rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    zone.add_child(rim)
    vent_rims.append(rim)
    var grate := CylinderMesh.new()
    grate.top_radius = sqrt(VENT_RADIUS_SQUARED)
    grate.bottom_radius = grate.top_radius
    grate.height = 0.055
    grate.radial_segments = 24
    var surround := MeshInstance3D.new()
    surround.name = "VentFootprint"
    surround.mesh = grate
    surround.material_override = metal
    surround.rotation.x = -atan(game.track_grade_at(zone.position.z))
    surround.position.y = 0.045
    surround.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    zone.add_child(surround)
    _vent_grate(zone,surround.rotation.x)
    var flame := MeshInstance3D.new()
    flame.name = "FlameWarning"
    var plume := SphereMesh.new()
    plume.radius = 0.75
    plume.height = 1.1
    plume.radial_segments = 10
    plume.rings = 4
    flame.mesh = plume
    flame.position.y = 0.56
    var molten := StandardMaterial3D.new()
    molten.albedo_color = Color("#ff9752")
    molten.emission_enabled = true
    molten.emission = Color("#ff612c")
    molten.emission_energy_multiplier = 2.0
    flame.material_override = molten
    flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    flame.visible = false
    zone.add_child(flame)
    active_marks.append(flame)

func _vent_grate(zone: Node3D, pitch: float) -> void:
    # Machined slats stay inside the circular vent artwork and do not add
    # collision geometry, lights or particles. One instanced draw per vent.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = BoxMesh.new()
    batch.instance_count = 7
    var radius := sqrt(VENT_RADIUS_SQUARED)-0.16
    for i in range(batch.instance_count):
        var x := (float(i)-3.0)*0.38
        var span := 2.0*sqrt(maxf(0.0,radius*radius-x*x))
        batch.set_instance_transform(i,Transform3D(
            Basis().scaled(Vector3(0.12,0.045,span)),Vector3(x,0.0,0.0)))
    var grate := MultiMeshInstance3D.new()
    grate.name = "ThermalGrateSlats"
    grate.multimesh = batch
    grate.rotation.x = pitch
    grate.position.y = 0.090
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color("#626970")
    metal.metallic = 0.70
    metal.roughness = 0.38
    metal.emission_enabled = true
    metal.emission = Color("#ff8b38")
    metal.emission_energy_multiplier = 0.0
    grate.material_override = metal
    grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    grate.visible = game.graphics_quality > 0
    zone.add_child(grate)
    vent_grates.append(grate)

func _pulse_contact(index: int) -> void:
    if index < 0 or index >= contact_pulses.size():
        return
    # Coalesce the 30-racer pack into a single brief surface reaction.
    if contact_pulses[index] <= 0.0:
        contact_pulses[index] = CONTACT_PULSE_SECONDS

func _paint_contact(index: int, remaining: float) -> void:
    if index < 0 or index >= contact_marks.size():
        return
    var marks := contact_marks[index]
    if not is_instance_valid(marks):
        return
    var batch := marks.multimesh
    var phase := 1.0-clampf(remaining/CONTACT_PULSE_SECONDS,0.0,1.0)
    var rest := SPEED_MARK_REST if track_id == 0 else ICE_MARK_REST
    var tint: Color = CONTACT_TINTS[track_id]
    if track_id == 0:
        # Keep the dark chevron outlines intact; sweep the bright inlays
        # in the physical downhill direction, once per zone contact.
        for row in range(3):
            var wave := sin(PI*clampf((phase-float(row)*0.16)*1.45,0.0,1.0)) if remaining > 0.0 else 0.0
            for flank in range(2):
                batch.set_instance_color(row*4+flank*2+1,rest.lerp(tint,wave))
    else:
        # The ice boundary flashes as a whole; warning chevrons stay dark.
        var wave := sin(PI*phase) if remaining > 0.0 else 0.0
        for slot in range(4):
            batch.set_instance_color(slot,rest.lerp(tint,wave*0.85))

func _tick_contact_marks(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    for i in range(contact_pulses.size()):
        if contact_pulses[i] <= 0.0:
            continue
        contact_pulses[i] = maxf(0.0,contact_pulses[i]-delta)
        _paint_contact(i,contact_pulses[i])

func reset_round() -> void:
    technical_samples.clear()
    technical_entered.clear()
    technical_awarded.clear()
    collected.clear()
    last_burst.clear()
    race_clock = 0.0
    contact_pulses.resize(contact_marks.size())
    contact_pulses.fill(0.0)
    for i in range(contact_marks.size()):
        _paint_contact(i,0.0)

func vent_active(index: int, seconds: float) -> bool:
    return fposmod(seconds+float(index)*1.19,LAVA_CYCLE) < LAVA_ACTIVE

func vent_charge(index: int, seconds: float) -> float:
    # A visible half-second windup makes a real eruption avoidable by skill,
    # without granting immunity or moving its actual physical hit window.
    if index < 0 or index >= ZONE_Z.size() or not is_finite(seconds) or seconds < 0.0:
        return 0.0
    var phase: float = fposmod(seconds+float(index)*1.19,LAVA_CYCLE)
    if phase < LAVA_ACTIVE:
        return 1.0
    return smoothstep(LAVA_CYCLE-VENT_WINDUP,LAVA_CYCLE,phase)

func _process(delta: float) -> void:
    if not is_instance_valid(game):
        return
    if track_id != 2:
        # Let any last contact fade naturally on the results screen too.
        _tick_contact_marks(delta)
        return
    # The offline and dedicated-server effect uses race_clock at physics
    # frequency. Rendering it from a different process clock could show
    # a safe vent while the authoritative impulse is already active.
    # Online clients remain visual-only and follow their local race timer.
    var t: float = -10.0
    if game.race_state == "RACING":
        t = game.race_time if game.net.role == "client" else race_clock
    for i in range(active_marks.size()):
        var flame := active_marks[i]
        if not is_instance_valid(flame) or not is_instance_valid(vent_rims[i]):
            continue
        var intensity: float = vent_charge(i,t)
        var active: bool = t >= 0.0 and vent_active(i,t)
        var rim_material := vent_rims[i].material_override as StandardMaterial3D
        if rim_material == null:
            continue
        # The same ring telegraphs each state: cool = safe, amber = charging,
        # hot orange = active. No extra light, shader or physics entity.
        var rim_tint := Color("#ff7549") if active else (
            Color("#46545c").lerp(Color("#ffd278"),intensity))
        if rim_material.albedo_color != rim_tint:
            rim_material.albedo_color = rim_tint
        if i < vent_grates.size() and is_instance_valid(vent_grates[i]):
            var grate := vent_grates[i]
            grate.visible = game.graphics_quality > 0
            if grate.visible:
                var metal := grate.material_override as StandardMaterial3D
                metal.emission_energy_multiplier = 1.15*intensity
                metal.albedo_color = Color("#626970").lerp(Color("#b85d37"),intensity*0.60)
        var show_flame: bool = intensity > 0.02
        if flame.visible != show_flame:
            flame.visible = show_flame
        if not show_flame:
            continue
        # Keep the hitbox and authority unchanged: the existing flame mesh
        # conveys charge, eruption and decay entirely through its transform.
        # Avoid fast oscillation in Economy to reduce distraction and CPU work.
        var economy: bool = game.graphics_quality == 0
        if active:
            var phase: float = fposmod(t+float(i)*1.19,LAVA_CYCLE)
            var attack: float = smoothstep(0.0,0.16,phase)
            var release: float = 1.0-smoothstep(
                LAVA_ACTIVE-0.24,LAVA_ACTIVE,phase)
            var envelope: float = maxf(0.28,attack*release)
            var flutter: float = 0.0 if economy else 0.12*sin(t*11.0+float(i)*2.1)
            var lift: float = (0.94+flutter)*envelope
            flame.position.y = 0.17+0.43*lift
            flame.scale = Vector3(0.74+0.12*envelope,
                maxf(0.12,lift),0.74+0.12*envelope)
        else:
            # A charge ramps smoothly, then pulses gently near ignition.
            # Economy uses a static ramp for stable low-end readability.
            var warning_pulse: float = 0.0 if economy else (
                0.06*sin(t*9.0+float(i))*intensity)
            var charge: float = clampf(intensity+warning_pulse,0.0,1.0)
            flame.position.y = 0.18+0.38*charge
            flame.scale = Vector3(0.45+0.48*charge,
                0.12+0.60*charge,0.45+0.48*charge)

func tick(delta: float, racers: Array[RigidBody3D], net: Node) -> void:
    # Defense in depth: no rendering-only client can trigger zone physics.
    if net.role == "client" or not is_finite(delta) or delta <= 0.0:
        return
    race_clock += delta
    if track_id == 2:
        _tick_vents(racers, net)
        _tick_technical_line(delta,racers,net)
        return
    # Surface impulses and continuous grip only change velocity. Sample each
    # eligible racer once and keep the original zone and racer ordering.
    zone_samples.resize(racers.size())
    for marble in racers:
        if is_instance_valid(marble) and not marble.finished and not marble.eliminated and not marble.freeze:
            var at := marble.global_position
            if not at.is_finite() or not marble.linear_velocity.is_finite():
                continue
            zone_samples[zone_racers.size()] = at
            zone_racers.append(marble)
    var ice := track_id == 1
    for i in range(zones.size()):
        var zone := zones[i]
        if not is_instance_valid(zone):
            continue
        var center := zone.global_position
        var side := signf(lane_offset(i, track_id, variation))
        for racer_index in range(zone_racers.size()):
            var at := zone_samples[racer_index]
            if absf(at.z-center.z) >= ZONE_LENGTH*0.5:
                continue
            var offset := at-center
            if absf(offset.y) > 1.7 or not (absf(offset.x) < ZONE_WIDTH*0.5):
                continue
            var marble := zone_racers[racer_index]
            if ice:
                marble.apply_central_force(Vector3(side*2.3,0.0,0.0)*marble.mass)
            var key := "%d:%d" % [i,marble.racer_id]
            if collected.has(key):
                continue
            collected[key] = true
            if net.role == "offline":
                _pulse_contact(i)
            if ice:
                marble.apply_central_impulse(Vector3(side*1.2,0.05,-0.4)*marble.mass)
                _feedback(marble,net,"ice")
            else:
                marble.apply_central_impulse(Vector3(0.0,0.15,-4.6)*marble.mass)
                _feedback(marble,net,"speed")
    zone_racers.clear()
    _tick_technical_line(delta,racers,net)

func _tick_vents(racers: Array[RigidBody3D], net: Node) -> void:
    # Most Forge ticks have only one active vent, so skip the batch snapshot.
    var depth := sqrt(VENT_RADIUS_SQUARED)
    for i in range(zones.size()):
        var zone := zones[i]
        if not is_instance_valid(zone) or not vent_active(i,race_clock):
            continue
        var center := zone.global_position
        var side := signf(lane_offset(i, track_id, variation))
        for marble in racers:
            if not is_instance_valid(marble) or marble.finished or marble.eliminated or marble.freeze:
                continue
            var at := marble.global_position
            if not at.is_finite() or not marble.linear_velocity.is_finite():
                continue
            if absf(at.z-center.z) >= depth:
                continue
            var offset := at-center
            if absf(offset.y) > 1.7 or not (
                offset.x*offset.x+offset.z*offset.z < VENT_RADIUS_SQUARED):
                continue
            var key := "%d:%d" % [i,marble.racer_id]
            if race_clock-float(last_burst.get(key,-100.0)) < LAVA_CYCLE-0.3:
                continue
            last_burst[key] = race_clock
            if net.role == "offline" and marble.is_player and (
                    is_instance_valid(game.race_items) and game.race_items.consume_aegis(marble)):
                continue
            marble.apply_central_impulse(Vector3(side*1.35,1.05,1.75)*marble.mass)
            _feedback(marble,net,"vent")

func technical_depth() -> float:
    # Forge's markers sit beyond the whole circular footprint. A player
    # must clear the vent, not just cross its center before ignition.
    return 1.65 if track_id == 2 else 1.15

func _technical_visual(zone: Node3D) -> void:
    # Four corner brackets and two edge rails, all in one mobile batch.
    # Mint denotes skill instead of a hot vent or ordinary boost arrow.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = BoxMesh.new()
    var shapes: Array[Vector3] = []
    var centers: Array[Vector3] = []
    var half_depth := technical_depth()
    for side in [-1.0,1.0]:
        for end in [-1.0,1.0]:
            centers.append(Vector3(side*(TECHNICAL_WIDTH-0.18),0.0,end*half_depth))
            shapes.append(Vector3(0.52,0.016,0.14))
            centers.append(Vector3(side*TECHNICAL_WIDTH,0.0,end*(half_depth-0.15)))
            shapes.append(Vector3(0.14,0.016,0.42))
        centers.append(Vector3(side*TECHNICAL_WIDTH,0.0,0.0))
        shapes.append(Vector3(0.075,0.016,half_depth*1.35))
    batch.instance_count = shapes.size()*2
    for i in range(shapes.size()):
        batch.set_instance_transform(i*2,Transform3D(
            Basis().scaled(shapes[i]+Vector3(0.064,0.0,0.064)),centers[i]))
        batch.set_instance_color(i*2,Color("#183d38"))
        batch.set_instance_transform(i*2+1,Transform3D(
            Basis().scaled(shapes[i]),centers[i]+Vector3.UP*0.012))
        batch.set_instance_color(i*2+1,Color("#a8f4cc"))
    var ink := StandardMaterial3D.new()
    ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.vertex_color_use_as_albedo = true
    var art := MultiMeshInstance3D.new()
    art.name = "TechnicalLineBrackets"
    art.multimesh = batch
    art.material_override = ink
    art.rotation.x = -atan(game.track_grade_at(zone.position.z))
    art.position.y = 0.12 if track_id != 2 else 0.145
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    zone.add_child(art)

func _technical_available(net: Node) -> bool:
    return technical_enabled and net.role == "offline" and not net.is_active() and not game.daily_mode

func technical_result(id: int) -> String:
    if _technical_available(game.net) and technical_awarded.has(id):
        return TECHNICAL_NAMES[track_id]
    return ""

func technical_hint(marble: RigidBody3D) -> String:
    if not _technical_available(game.net) or not is_instance_valid(marble) or (
            marble.freeze or marble.finished or technical_awarded.has(marble.racer_id)):
        return ""
    var center := zones[TECHNICAL_STATION].global_position
    var at := marble.global_position
    var distance := at.z-center.z-technical_depth()
    if not at.is_finite() or distance < 0.0 or distance > 13.0:
        return ""
    # No incentive to enter a vent with a predicted hot crossing. Existing
    # hazard cues always outrank the optional skill cue.
    if track_id == 2 and is_finite(vent_contact_eta(TECHNICAL_STATION,race_clock,
            maxf(2.0,-marble.linear_velocity.z),at.z-center.z,technical_depth())):
        return ""
    var side := "LEFT" if lane_offset(TECHNICAL_STATION,track_id,variation) < 0.0 else "RIGHT"
    return "%s  •  %s" % [TECHNICAL_NAMES[track_id],side]

func _technical_point_ok(at: Vector3, center: Vector3) -> bool:
    var clearance: float = at.y-game.height_at(at.z)
    return absf(at.x-center.x) <= TECHNICAL_WIDTH and clearance >= 0.16 and clearance <= 0.92

func _tick_technical_line(delta: float, racers: Array[RigidBody3D], net: Node) -> void:
    if not _technical_available(net):
        return
    if delta > 0.12:
        technical_samples.clear()
        technical_entered.clear()
        return
    var center := zones[TECHNICAL_STATION].global_position
    var entry := center.z+technical_depth()
    var exit := center.z-technical_depth()
    for marble in racers:
        if not is_instance_valid(marble):
            continue
        var id: int = marble.racer_id
        if technical_awarded.has(id):
            continue
        var at := marble.global_position
        var velocity := marble.linear_velocity
        if marble.freeze or marble.finished or marble.eliminated or not at.is_finite() or (
                not velocity.is_finite()) or absf(at.z-center.z) > technical_depth()+4.0:
            technical_samples.erase(id)
            technical_entered.erase(id)
            continue
        var previous: Vector3 = technical_samples.get(id,at)
        technical_samples[id] = at
        var step := previous.z-at.z
        # A teleported, stopped, reversing or airborne marble cannot earn
        # a pass. Inspect the clipped trace, including between physics ticks.
        if step <= 0.0 or previous.distance_to(at) > maxf(0.55,velocity.length()*delta*2.0) or (
                -velocity.z < TECHNICAL_SPEED or (track_id == 1 and absf(velocity.x) > 2.8)):
            technical_entered.erase(id)
            continue
        if previous.z >= entry and at.z < entry:
            technical_entered[id] = true
        if not technical_entered.has(id):
            continue
        var first := clampf((previous.z-entry)/step,0.0,1.0)
        var last := clampf((previous.z-exit)/step,0.0,1.0)
        if not _technical_point_ok(previous.lerp(at,first),center) or (
                not _technical_point_ok(previous.lerp(at,last),center)):
            technical_entered.erase(id)
            continue
        var key := "%d:%d" % [TECHNICAL_STATION,id]
        if track_id == 2 and (last_burst.has(key) or is_finite(
                _hot_in_window(TECHNICAL_STATION,race_clock-delta,first*delta,last*delta))):
            technical_entered.erase(id)
            continue
        if at.z >= exit:
            continue
        technical_entered.erase(id)
        if track_id != 2 and not collected.has(key):
            continue
        technical_awarded[id] = true
        # Equal bounded momentum reward for humans and bots, once per race.
        # Avoid stacking extra acceleration at the upper drive speed.
        var reward := minf(TECHNICAL_REWARD,maxf(0.0,22.0+velocity.z))
        if reward > 0.0:
            marble.apply_central_impulse(Vector3(0.0,0.0,-reward)*marble.mass)
        if marble.is_player:
            game.audio.course_event("near_miss_precision")
            game.ui.show_race_moment(TECHNICAL_NAMES[track_id]+"  •  "+(
                "SPEED BONUS" if reward > 0.0 else "CLEAN PASS"),1.25,1)

func _feedback(marble: RigidBody3D, net: Node, kind: String) -> void:
    if net.role == "server":
        if marble.network_controlled and net.joined_slots.values().has(marble.racer_id):
            net.notify_course_event(marble.racer_id,kind)
    elif net.role == "offline" and marble.is_player:
        game.audio.course_event(kind)
        game.ui.show_course_event(kind)
