extends Node3D
## Sparse arcade pickups. The offline game or dedicated server owns effects.
## Computer-controlled marbles never collect or activate an item.
const ITEM_Z := [-28.0, -79.0, -128.0, -169.0]
const ITEM_X := [-2.8, 2.8, -2.0, 2.0]
# Solo slots in course order. Each row is a layout, and each pair is
# (distance along the course, lateral offset from its actual centerline).
const SOLO_LINES := [
    [
        [Vector2(-21.7,-1.65), Vector2(-95.1,2.20), Vector2(-129.4,-1.55), Vector2(-166.0,1.45)],
        [Vector2(-21.7,1.65), Vector2(-95.1,2.20), Vector2(-129.4,1.85), Vector2(-166.0,-1.45)],
        [Vector2(-21.7,-1.65), Vector2(-95.1,2.20), Vector2(-129.4,-1.85), Vector2(-166.0,1.45)]
    ],
    # Glacier: jump near the ice, shockwave on the main route, steady
    # dash through the late ice section, then boost on the run home.
    [
        [Vector2(-21.0,2.55), Vector2(-82.0,1.80), Vector2(-139.0,-1.80), Vector2(-174.5,1.80)],
        [Vector2(-21.0,-1.80), Vector2(-82.0,-1.80), Vector2(-141.0,1.80), Vector2(-175.0,-1.80)],
        [Vector2(-20.0,-1.80), Vector2(-83.0,1.80), Vector2(-135.0,-1.80), Vector2(-176.0,1.80)]
    ],
    # Forge: shockwave in early traffic, steady dash on the main route,
    # turbo on the open side of the final piston, jump ahead of the last vent.
    [
        [Vector2(-24.0,1.15), Vector2(-83.0,1.80), Vector2(-143.0,1.80), Vector2(-164.0,1.15)],
        [Vector2(-25.0,-1.80), Vector2(-83.0,-1.80), Vector2(-143.0,-1.80), Vector2(-166.0,-2.55)],
        [Vector2(-24.0,-1.80), Vector2(-83.0,1.80), Vector2(-143.0,1.80), Vector2(-164.0,-1.80)]
    ]
]
const PICKUP_RADIUS_SQUARED := 3.1
# Conservative longitudinal broad phase; the exact radius remains sqrt(3.1).
const PICKUP_SEARCH_HALF_LENGTH := 2.0
const PACK_MARK_MIN_DISTANCE := 2.3
const PACK_MARK_REACH := 15.0
# The physical shockwave is a true radial, same-deck interaction. Remote
# clients only render the confirmed result; no client can apply its impulse.
const PULSE_RANGE := 4.12
const PULSE_MIN_DISTANCE := 0.32
const PULSE_VERTICAL_LIMIT := 1.20
const PULSE_HORIZONTAL_IMPULSE := 4.15
const PULSE_LIFT_IMPULSE := 1.10
const PULSE_VISUAL_DURATION := 0.52
const ACTIVATION_DURATION := 0.38
const DASH_CHARGE := 0.32
const EMPTY_PULSE_ESCAPE_SPEED := 3.8
const BASE_EFFECT_COUNT := 4
const SLINGSHOT_EFFECT := 4
const AEGIS_EFFECT := 5
const AEGIS_DURATION := 5.0
const ITEM_KINDS := ["turbo", "spring", "pulse", "stabilizer", "slingshot", "aegis"]
const ITEM_NAMES := ["TURBO", "JUMP", "SHOCKWAVE", "STEADY DASH", "SLINGSHOT", "AEGIS"]
const TRACK_PATH = preload("res://scripts/track_path.gd")
const RARE_ART = preload("res://scripts/rare_item_art.gd")
const RaceFeedback = preload("res://scripts/race_feedback.gd")
const COLORS := [
    Color("#5ff0ff"), Color("#fce67b"), Color("#df90ff"), Color("#70edb8"), Color("#ff936a"), Color("#9fc9ff")
]
var game: Node3D
var items: Array[Node3D] = []
var used: Dictionary = {}
var clock := 0.0
# Reused scratch list: scan the 30 marbles ONCE per physics frame, then
# test pickup collisions for only the 1-4 authoritative human racers.
var eligible_collectors: Array[RigidBody3D] = []
var collector_previous: Dictionary = {}
var collector_segments: Dictionary = {}
var collector_next: Dictionary = {}
var pulse_ring: MeshInstance3D
var pulse_material: StandardMaterial3D
var pulse_remaining := 0.0
var pulse_hit_mask := 0
var visual_quality := 1
var _legacy_pickup_finish: StandardMaterial3D
var confirmed_pulses := 0
var activation_mesh: MeshInstance3D
var activation_material: StandardMaterial3D
var activation_remaining := 0.0
var activation_kind := ""
var activation_origin := Vector3.ZERO
var last_dash_charge := 0.0
var last_slingshot_strength := 0.0
var aegis_until := 0.0
var aegis_forward := 0.0
var aegis_mesh: MeshInstance3D
var aegis_material: StandardMaterial3D

static func effect_at(index: int, track: int, layout := 0, solo := false) -> int:
    var base := posmod(index+clampi(track,0,2),BASE_EFFECT_COUNT)
    # Reserve the fourth power family for the two alternate loadouts.
    # Shockwave remains available on all nine circuits.
    if solo and posmod(layout,3) == 1 and base == 3:
        return AEGIS_EFFECT
    return SLINGSHOT_EFFECT if solo and posmod(layout,3) == 2 and base == 3 else base

static func kind_at(index: int, track: int, layout := 0, solo := false) -> String:
    return ITEM_KINDS[effect_at(index,track,layout,solo)]

static func label_at(index: int, track: int, layout := 0, solo := false) -> String:
    return ITEM_NAMES[effect_at(index,track,layout,solo)]

func current_effect(index: int) -> int:
    return effect_at(index,game.selected_track,game.built_variation,
        game.net.role == "offline")

func _refresh_pickup_identity(index: int) -> void:
    var pickup := items[index]
    var effect := current_effect(index)
    var shell := pickup.get_node("EffectCrystal") as MeshInstance3D
    _set_crystal_art(shell,effect)
    var title := pickup.get_node("ImmediateEffectLabel") as Label3D
    title.text = ITEM_NAMES[effect]
    title.modulate = COLORS[effect].lightened(0.27)

func _set_crystal_art(shell: MeshInstance3D, effect: int) -> void:
    var art: ArrayMesh
    if visual_quality > 0:
        art = RARE_ART.crafted(effect,COLORS[effect])
    if art != null:
        shell.mesh = art
        shell.material_override = RARE_ART.optics_material(effect,COLORS[effect])
    else:
        shell.mesh = RARE_ART.build(effect,COLORS[effect])
        shell.material_override = _legacy_pickup_finish

static func lane_offset(index: int, track: int, variation: int, solo := true) -> float:
    return _line_at(index,track,variation,solo).y

static func placement_at(index: int, track: int, variation: int, solo := true) -> Vector3:
    var line := _line_at(index,track,variation,solo)
    return Vector3(TRACK_PATH.center_at(line.x,track)+line.y,
        TRACK_PATH.height_at(line.x,track)+1.05,line.x)

static func _line_at(index: int, track: int, variation: int, solo: bool) -> Vector2:
    var course := clampi(track,0,2)
    var layout := posmod(variation,3)
    if solo:
        return SOLO_LINES[course][layout][index]
    # Keep online coordinates compatible with deployed clients and servers.
    return Vector2(ITEM_Z[index],ITEM_X[posmod(index+course+layout,ITEM_X.size())])

func nearest_available(at: Vector3, racer_id: int, max_distance: float = 28.0,
        continuing_merge := false) -> Dictionary:
    if not at.is_finite() or not is_finite(max_distance) or max_distance <= 0.0:
        return {}
    # Only four candidates for the HUD and local race guidance.
    # A collected client pickup stays hidden until reset.
    # A racer committed to the exterior bridge cannot reach main-road items
    # before the physical merge. Suppress misleading impossible pickup cues.
    var best: Dictionary = {}
    var nearest := max_distance
    var on_outer_bridge: bool = is_instance_valid(game.shortcut_route) and (
        str(game.shortcut_route.shortcut_hint(at,continuing_merge).get("mode","")) == "merge")
    for i in range(items.size()):
        var pickup: Node3D = items[i]
        if not is_instance_valid(pickup) or not pickup.visible or (
            used.has("%d:%d" % [i,racer_id])):
            continue
        if on_outer_bridge and pickup.position.z <= game.shortcut_route.ENTRY_Z and (
            pickup.position.z >= game.shortcut_route.EXIT_Z):
            continue
        var distance: float = at.z-pickup.position.z
        if not is_finite(distance) or distance < 0.0 or distance > nearest:
            continue
        if not best.is_empty() and is_equal_approx(distance,nearest):
            continue
        var side := "LEFT" if pickup.position.x < game.track_center_at(pickup.position.z) else "RIGHT"
        nearest = distance
        best = {"index":i, "distance":distance, "side":side,
            "kind":ITEM_KINDS[current_effect(i)],
            "label":ITEM_NAMES[current_effect(i)]}
    return best

func pickup_marker_ahead(at: Vector3, velocity: Vector3, continuing_merge: bool) -> int:
    var forward := -velocity.z
    if forward < 5.0 or not velocity.is_finite() or not at.is_finite() or (
            not is_instance_valid(game.player) or not is_instance_valid(game.airtime) or game.airtime.airborne):
        return -1
    var hint := nearest_available(at,game.player.racer_id,PACK_MARK_REACH,continuing_merge)
    var index := int(hint.get("index",-1))
    if index < 0 or (game.selected_track == 0 and index == 0 and not game.woodworks_opening_cleared(at.z)):
        return -1
    var target := items[index].global_position
    var distance: float = hint["distance"]
    var eta := distance/forward
    var aim := RaceFeedback.projected_lane_x(at.x,velocity.x,eta)
    return index if distance > PACK_MARK_MIN_DISTANCE and absf(aim-target.x) < 0.8+3.8*eta else -1

func pickup_marker_position(index: int) -> Vector3:
    if index < 0 or index >= items.size() or not is_instance_valid(items[index]) or not items[index].visible:
        return Vector3.INF
    var target := items[index].global_position
    return Vector3(target.x,game.height_at(target.z)+0.39,target.z)

func setup(owner: Node3D, track: int, variation: int) -> void:
    game = owner
    visual_quality = game.graphics_quality
    _legacy_pickup_finish = StandardMaterial3D.new()
    _legacy_pickup_finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _legacy_pickup_finish.cull_mode = BaseMaterial3D.CULL_DISABLED
    _legacy_pickup_finish.vertex_color_use_as_albedo = true
    _legacy_pickup_finish.vertex_color_is_srgb = true
    for i in range(ITEM_Z.size()):
        var pickup := Node3D.new()
        pickup.name = "RarePickup_%02d" % i
        var solo: bool = not is_instance_valid(game.net) or game.net.role == "offline"
        var effect_index := effect_at(i,track,variation,solo)
        var shell := MeshInstance3D.new()
        shell.name = "EffectCrystal"
        _set_crystal_art(shell,effect_index)
        shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pickup.add_child(shell)
        pickup.position = placement_at(i,track,variation,solo)
        # Readable identity from the approach, without changing hitbox size.
        # One billboard per rare collectible; no extra lights or shadows.
        var title := Label3D.new()
        title.name = "ImmediateEffectLabel"
        title.text = ITEM_NAMES[effect_index]
        title.font_size = 34
        title.pixel_size = 0.010
        title.outline_size = 10
        title.modulate = COLORS[effect_index].lightened(0.27)
        title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        title.position = Vector3(0.0,1.00,0.0)
        pickup.add_child(title)
        add_child(pickup)
        items.append(pickup)
    _build_pulse_fx()
    activation_mesh = MeshInstance3D.new()
    activation_mesh.name = "ConfirmedPickupEffect"
    activation_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    activation_material = pulse_material.duplicate() as StandardMaterial3D
    activation_material.emission_enabled = false
    activation_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    activation_mesh.material_override = activation_material
    activation_mesh.hide()
    add_child(activation_mesh)
    aegis_mesh = MeshInstance3D.new()
    aegis_mesh.name = "ArmedAegisField"
    aegis_mesh.mesh = RARE_ART.activation("aegis")
    aegis_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    aegis_material = activation_material.duplicate() as StandardMaterial3D
    aegis_mesh.material_override = aegis_material
    aegis_mesh.hide()
    add_child(aegis_mesh)

func _build_pulse_fx() -> void:
    # A single reusable unlit torus is enough for one local human's instant
    # rare item. No lights, shaders, particles, physics bodies or extra
    # audio channels; it is invisible unless a real pulse is confirmed.
    pulse_ring = MeshInstance3D.new()
    pulse_ring.name = "ConfirmedShockwaveVisual"
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.90
    mesh.outer_radius = 1.03
    mesh.rings = 24
    mesh.ring_segments = 6
    pulse_ring.mesh = mesh
    pulse_material = StandardMaterial3D.new()
    pulse_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    pulse_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    pulse_material.albedo_color = COLORS[2]
    pulse_material.emission_enabled = true
    pulse_material.emission = COLORS[2]
    pulse_material.emission_energy_multiplier = 0.72
    pulse_material.no_depth_test = false
    pulse_ring.material_override = pulse_material
    pulse_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pulse_ring.visible = false
    add_child(pulse_ring)

func set_quality(quality: int) -> void:
    var was_detailed := visual_quality > 0
    visual_quality = clampi(quality,0,2)
    if was_detailed != (visual_quality > 0):
        for index in items.size():
            var shell := items[index].get_node("EffectCrystal") as MeshInstance3D
            _set_crystal_art(shell,current_effect(index))
    if is_instance_valid(pulse_ring):
        pulse_ring.visible = visual_quality > 0 and pulse_remaining > 0.0
    if is_instance_valid(activation_mesh):
        activation_mesh.visible = visual_quality > 0 and activation_remaining > 0.0
        if activation_mesh.visible:
            _update_activation()
    _update_aegis_visual()

func has_aegis() -> bool:
    return is_instance_valid(game) and is_instance_valid(game.net) and (
        game.net.role == "offline" and game.race_state == "RACING" and
        clock < aegis_until and is_instance_valid(game.player) and
        not game.player.finished and not game.player.eliminated)

func aegis_fraction() -> float:
    return clampf((aegis_until-clock)/AEGIS_DURATION,0.0,1.0) if has_aegis() else 0.0

func _update_aegis_visual() -> void:
    if not is_instance_valid(aegis_mesh):
        return
    aegis_mesh.visible = visual_quality > 0 and has_aegis()
    if not aegis_mesh.visible:
        return
    aegis_mesh.global_position = game.player.global_position
    aegis_mesh.rotation.y = fposmod(clock*2.5,TAU)
    var tint: Color = COLORS[AEGIS_EFFECT]
    # The final second pulses faster, matching the remaining HUD charge.
    var remaining := aegis_fraction()
    var warning := 1.0-smoothstep(0.0,0.20,remaining)
    tint.a = lerpf(0.65,0.48,warning)+0.25*sin(clock*lerpf(7.0,13.0,warning))
    aegis_material.albedo_color = tint

func consume_aegis(racer: RigidBody3D) -> bool:
    if not has_aegis() or racer != game.player or racer.freeze:
        return false
    aegis_until = 0.0
    aegis_forward = 0.0
    _update_aegis_visual()
    game.audio.item_pickup("aegis_break")
    game.ui.show_race_moment("AEGIS  •  IMPACT PROTECTED",1.3,2)
    return true

func recover_aegis_contact(racer: RigidBody3D, body: Node) -> void:
    if not has_aegis() or racer != game.player or racer.freeze or not is_instance_valid(body):
        return
    var kind := RaceFeedback.collision_kind(body)
    if kind not in ["bumper","mechanism","glass"] or not racer.linear_velocity.is_finite():
        return
    # Reimburse a bounded fraction of confirmed lost forward speed.
    # This never disables collisions or makes the marble intangible.
    var loss := aegis_forward-maxf(0.0,-racer.linear_velocity.z)
    if loss < 1.5 or aegis_forward < 5.0:
        return
    if consume_aegis(racer):
        racer.apply_central_impulse(Vector3(0,0,-minf(3.2,loss*0.65))*racer.mass)

func _show_pulse(at: Vector3, hit_mask: int) -> void:
    # Triggered only after offline/server-authoritative human collection.
    # The client uses the validated dedicated-server notification instead.
    confirmed_pulses += 1
    pulse_remaining = PULSE_VISUAL_DURATION
    pulse_hit_mask = hit_mask
    if not is_instance_valid(pulse_ring):
        return
    pulse_ring.global_position = at+Vector3(0.0,-0.46,0.0)
    pulse_ring.scale = Vector3.ONE*0.36
    pulse_material.albedo_color = COLORS[2]
    set_quality(visual_quality)

func _present_pickup(kind: String, at: Vector3, hit_mask: int) -> void:
    if kind == "pulse":
        _show_pulse(at,hit_mask)
    elif kind == "aegis":
        _update_aegis_visual()
    else:
        activation_kind = kind
        activation_origin = at
        activation_remaining = ACTIVATION_DURATION
        activation_mesh.mesh = RARE_ART.activation(kind)
        set_quality(visual_quality)
        if kind == "spring":
            game.airtime.begin_super_jump()
    game.audio.item_pickup(kind)
    game.ui.show_item_pickup(kind,hit_mask,last_dash_charge,
        kind == "pulse" and hit_mask == 0 and game.net.role == "offline",
        last_slingshot_strength)

func active_speed_item() -> int:
    if activation_remaining > 0.0 and activation_kind in ["turbo","stabilizer","slingshot"]:
        return ITEM_KINDS.find(activation_kind)
    return AEGIS_EFFECT if has_aegis() else -1

func _update_activation() -> void:
    var progress := 1.0-activation_remaining/ACTIVATION_DURATION
    var anchor := activation_origin
    var drift := Vector3.ZERO
    var extent := Vector3.ONE
    var follows_player := activation_kind in ["turbo","stabilizer","slingshot"]
    var heading := 0.0
    if follows_player and is_instance_valid(game.player) and game.player.global_position.is_finite():
        anchor = game.player.global_position
        var velocity: Vector3 = game.net.local_replica_velocity() if game.net.is_client() else game.player.linear_velocity
        if velocity.is_finite() and Vector2(velocity.x,velocity.z).length_squared() > 4.0:
            # The speed glyph points toward travel, never the rotating glass.
            heading = atan2(-velocity.x,-velocity.z)
    match activation_kind:
        "turbo":
            drift.y = 0.03
            extent.z = lerpf(0.78,1.35,progress)
        "spring":
            drift.y = 0.05+1.25*progress
            extent.y = lerpf(0.70,1.20,progress)
        "slingshot":
            drift.y = 0.06
            extent.z = lerpf(0.85,1.45,progress)
            extent.x = lerpf(0.95,0.72,progress)
        "stabilizer":
            drift.y = 0.17
            extent.x = lerpf(1.55,0.81,progress)
    activation_mesh.global_transform = Transform3D(
        Basis(Vector3.UP,heading).scaled_local(extent),anchor+drift)
    var tint: Color = COLORS[ITEM_KINDS.find(activation_kind)].lightened(0.22)
    tint.a = 0.94*(1.0-smoothstep(0.36,1.0,progress)) if follows_player else (
        0.94*pow(1.0-progress,1.6))
    activation_material.albedo_color = tint

func _process(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    # Write only the visible pose once per rendered frame. The authority
    # still supplies the same last completed physics time, even at 30 FPS
    # with more than one physics tick per rendered frame.
    if is_instance_valid(game) and game.race_state == "RACING" and game.net.role != "server":
        var replica: bool = game.net.is_client()
        if replica or clock > 0.0:
            var phase: float = game.race_time if replica else clock
            for i in range(items.size()):
                var pickup := items[i]
                if is_instance_valid(pickup) and pickup.visible:
                    _animate_pickup(pickup,i,phase)
    _update_aegis_visual()
    if activation_remaining > 0.0:
        activation_remaining = maxf(0.0,activation_remaining-delta)
        if activation_remaining > 0.0 and visual_quality > 0:
            _update_activation()
        else:
            activation_mesh.hide()
    if pulse_remaining <= 0.0:
        return
    pulse_remaining = maxf(0.0,pulse_remaining-delta)
    if pulse_remaining == 0.0:
        pulse_hit_mask = 0
    if not is_instance_valid(pulse_ring):
        return
    if visual_quality == 0 or pulse_remaining <= 0.0:
        pulse_ring.visible = false
        return
    var progress: float = 1.0-pulse_remaining/PULSE_VISUAL_DURATION
    # The torus mesh extends to 1.03 in local space. Its outer edge,
    # rather than its centerline, represents the actual impulse limit.
    var radius: float = lerpf(0.36,PULSE_RANGE,progress)/1.03
    pulse_ring.scale = Vector3(radius,1.0,radius)
    var fade: Color = COLORS[2]
    # Confirmed hits get a brighter initial shockwave without changing
    # its actual physical radius or creating additional effects.
    fade = fade.lightened(0.20 if pulse_hit_mask != 0 else 0.0)
    fade.a = 0.88*pow(1.0-progress,1.4)
    pulse_material.albedo_color = fade

func clear_activation() -> void:
    aegis_until = 0.0
    aegis_forward = 0.0
    if is_instance_valid(aegis_mesh):
        aegis_mesh.hide()
    pulse_remaining = 0.0
    pulse_hit_mask = 0
    activation_remaining = 0.0
    activation_kind = ""
    if is_instance_valid(pulse_ring):
        pulse_ring.hide()
    if is_instance_valid(activation_mesh):
        activation_mesh.hide()

static func pulse_impulse(offset: Vector3) -> Vector3:
    # Zero means no hit; also makes distance falloff deterministic enough
    # to validate independently of rendering and multiplayer state.
    if not offset.is_finite() or absf(offset.y) > PULSE_VERTICAL_LIMIT:
        return Vector3.ZERO
    var lateral := Vector2(offset.x,offset.z)
    var distance: float = lateral.length()
    # Godot stores Vector3 positions as 32-bit floats. A query at exactly
    # the advertised radius can round a few nanometres *inside* the edge;
    # reject that invisible remnant instead of giving an unfair micro-push.
    if distance < PULSE_MIN_DISTANCE or distance >= PULSE_RANGE-0.001:
        return Vector3.ZERO
    var intensity: float = 1.0-smoothstep(
        PULSE_MIN_DISTANCE,PULSE_RANGE,distance)
    var direction := Vector3(offset.x,0.0,offset.z)/distance
    return direction*(PULSE_HORIZONTAL_IMPULSE*intensity)+(
        Vector3.UP*PULSE_LIFT_IMPULSE*intensity)

func reset_round() -> void:
    clock = 0.0
    used.clear()
    collector_previous.clear()
    collector_segments.clear()
    collector_next.clear()
    confirmed_pulses = 0
    last_dash_charge = 0.0
    last_slingshot_strength = 0.0
    clear_activation()
    for i in range(items.size()):
        var item := items[i]
        item.position = placement_at(i,game.selected_track,game.built_variation,
            not game.net.is_active())
        _refresh_pickup_identity(i)
        item.rotation.y = 0.0
        var shell := item.get_node("EffectCrystal") as MeshInstance3D
        shell.position = Vector3.ZERO
        shell.rotation = Vector3.ZERO
        item.visible = true

func _is_human(marble: RigidBody3D, net: Node) -> bool:
    if net.role == "server":
        return marble.network_controlled and net.joined_slots.values().has(marble.racer_id)
    return net.role == "offline" and marble.is_player

func _animate_pickup(pickup: Node3D, index: int, seconds: float) -> void:
    if not is_finite(seconds):
        return
    # The physical collection sphere is fixed at the authored position.
    # Only the existing crystal mesh floats and turns; HUD, map and
    # authority use the same center, independent of clock or frame rate.
    var shell := pickup.get_node("EffectCrystal") as MeshInstance3D
    shell.rotation.y = sin(seconds*1.65+index)*0.52
    shell.position.y = sin(seconds*2.5+index)*0.16

func tick(delta: float, racers: Array[RigidBody3D], net: Node) -> void:
    if net.role == "client" or not is_finite(delta) or delta <= 0.0:
        collector_previous.clear()
        collector_segments.clear()
        collector_next.clear()
        eligible_collectors.clear()
        return
    clock += delta
    if has_aegis() and game.player.linear_velocity.is_finite():
        aegis_forward = maxf(0.0,-game.player.linear_velocity.z)
    eligible_collectors.clear()
    collector_segments.clear()
    collector_next.clear()
    var offline: bool = net.role == "offline"
    for marble in racers:
        if not is_instance_valid(marble) or marble.finished or (
                marble.eliminated) or not _is_human(marble,net):
            continue
        var at := marble.global_position
        if not at.is_finite() or not marble.linear_velocity.is_finite():
            continue
        var id: int = marble.racer_id
        var previous: Vector3 = collector_previous.get(id,at)
        # Only bridge consecutive, physically plausible samples. A respawn,
        # network discontinuity or long frame must not collect items en route.
        var max_step := maxf(0.35,minf(marble.linear_velocity.length(),80.0)*delta*1.8)
        if not previous.is_finite() or delta > 0.10 or marble.freeze or previous.distance_to(at) > max_step:
            previous = at
        collector_segments[id] = previous
        collector_next[id] = at
        eligible_collectors.append(marble)
    # Swap the two scratch dictionaries rather than allocate one per tick.
    var old_previous := collector_previous
    collector_previous = collector_next
    collector_next = old_previous
    for i in range(items.size()):
        var pickup := items[i]
        if not is_instance_valid(pickup) or (offline and not pickup.visible):
            continue
        var center := pickup.global_position
        for marble in eligible_collectors:
            var at := marble.global_position
            var previous: Vector3 = collector_segments.get(marble.racer_id,at)
            # If the entire sampled segment is in front or behind this
            # conservative slab it cannot enter the actual pickup sphere.
            if minf(previous.z,at.z) > center.z+PICKUP_SEARCH_HALF_LENGTH or (
                    maxf(previous.z,at.z) < center.z-PICKUP_SEARCH_HALF_LENGTH):
                continue
            var key := "%d:%d" % [i,marble.racer_id]
            if used.has(key):
                continue
            var closest := at
            if previous.distance_squared_to(at) > 0.000001:
                closest = Geometry3D.get_closest_point_to_segment(center,previous,at)
            if closest.distance_squared_to(center) > PICKUP_RADIUS_SQUARED:
                continue
            used[key] = true
            var kind: String = ITEM_KINDS[current_effect(i)]
            var hit_mask := _activate(kind,marble,racers)
            if net.role == "server":
                net.notify_item_collected(marble.racer_id,i,kind,hit_mask)
            if net.role == "offline":
                pickup.visible = false
                _present_pickup(kind,marble.global_position,hit_mask)
                break
            # Online claims are independent per authenticated human.
            # Do not stop at the first peer: another marble may also enter
            # the collection radius this tick and leave before the next.

func mark_local_pickup(index: int, hit_mask := 0) -> void:
    # Client display only: the dedicated server already applied the effect.
    if index < 0 or index >= items.size() or not is_instance_valid(items[index]) or not items[index].visible:
        return
    var pickup := items[index]
    pickup.hide()
    var at := pickup.global_position
    if is_instance_valid(game.player) and game.player.global_position.distance_squared_to(at) < 9.0:
        at = game.player.global_position
    else:
        at.y = game.height_at(at.z)+0.39
    last_dash_charge = 0.0
    last_slingshot_strength = 0.0
    _present_pickup(kind_at(index,game.selected_track),at,hit_mask)

func _activate(kind: String, racer: RigidBody3D, racers: Array[RigidBody3D]) -> int:
    var hit_mask := 0
    last_dash_charge = 0.0
    last_slingshot_strength = 0.0
    var solo: bool = game.net.role == "offline" and racer == game.player
    if kind == "turbo":
        racer.apply_central_impulse(Vector3(0.0,0.8,-9.5)*racer.mass)
    elif kind == "spring":
        racer.apply_central_impulse(Vector3(0.0,5.0,-3.4)*racer.mass)
    elif kind == "pulse":
        # Every close rival receives a bounded impulse proportional to its
        # actual distance, provided both spheres are on the same 3D deck.
        # No effects through raised shortcuts, on frozen/finished bodies
        # or outside the visible wave's exact horizontal radius.
        for opponent in racers:
            if opponent == racer or not is_instance_valid(opponent) or (
                opponent.finished or opponent.eliminated or opponent.freeze):
                continue
            var impulse: Vector3 = pulse_impulse(
                opponent.global_position-racer.global_position)
            if impulse == Vector3.ZERO:
                continue
            opponent.apply_central_impulse(impulse*opponent.mass)
            hit_mask |= 1 << opponent.racer_id
        # A rare collectible should never feel wasted on an empty track.
        # The solo fallback remains much weaker than a true turbo pickup.
        var escape_speed := EMPTY_PULSE_ESCAPE_SPEED if solo and hit_mask == 0 else 2.4
        racer.apply_central_impulse(Vector3(0.0,0.5,-escape_speed)*racer.mass)
    elif kind == "aegis" and solo:
        aegis_until = clock+AEGIS_DURATION
        aegis_forward = maxf(0.0,-racer.linear_velocity.z)
        racer.apply_central_impulse(Vector3(0.0,0.10,-1.2)*racer.mass)
    elif kind == "slingshot" and solo:
        # A nearby same-deck rival ahead gives a stronger launch.
        # No rival is moved or debuffed; isolated riders still get a dash.
        var strength := 0.0
        for opponent in racers:
            if opponent == racer or not is_instance_valid(opponent) or (
                    opponent.finished or opponent.eliminated or opponent.freeze):
                continue
            var offset := opponent.global_position-racer.global_position
            if not offset.is_finite() or absf(offset.y) > 0.85 or absf(offset.x) > 2.0:
                continue
            var gap := -offset.z
            if gap < 0.8 or gap > 8.0:
                continue
            strength = maxf(strength,(1.0-smoothstep(2.0,8.0,gap))*(
                1.0-smoothstep(0.5,2.0,absf(offset.x))))
        last_slingshot_strength = strength
        racer.apply_central_impulse(Vector3(0.0,0.18,-lerpf(2.8,6.8,strength))*racer.mass)
    elif kind == "stabilizer":
        racer.linear_velocity.x *= 0.25
        racer.angular_velocity *= 0.35
        racer.apply_central_impulse(Vector3(0.0,0.35,-4.0)*racer.mass)
        # Refill only the local authoritative energy meter; the server's
        # input protocol and existing multiplayer powers are unchanged.
        if solo and is_finite(game.boost_energy):
            var before: float = clampf(game.boost_energy,0.0,1.0)
            game.boost_energy = minf(1.0,before+DASH_CHARGE)
            last_dash_charge = game.boost_energy-before
    return hit_mask
