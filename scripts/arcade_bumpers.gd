extends Node3D
## Six genuine springy pinball posts: three race stations, two edge approaches.
## They use static physics colliders and shared GPU-instanced art. A marble
## bounces through ordinary Godot contacts; no hidden impulse, scripted boost,
## teleport or client-authoritative effect can distort the championship.
const SHELL_SHADER = preload("res://shaders/spring_shell.gdshader")
const SHELLS := [
    "res://assets/models/bumper_shell_woodworks.glb",
    "res://assets/models/bumper_shell_glacier.glb",
    "res://assets/models/bumper_shell_forge.glb"
]
static var _shells: Dictionary = {}
static var _shell_materials: Dictionary = {}
const TRACK_PATH = preload("res://scripts/track_path.gd")
const STATION_Z := [-10.0,-130.0,-178.0]
const SIDES := [-1,1]
const RADIUS := 0.67
const HEIGHT := 1.34
const EDGE_X := 4.65
const BOUNCE := [0.76,0.87,0.98]
const COLORS := [Color("#f5bf71"),Color("#8feeff"),Color("#ff9a72")]

var biome := 0
var layout := 0
var solo := false
var bodies: Array[StaticBody3D] = []
var cylinders: MultiMeshInstance3D
var _column_mesh: Mesh
var _column_material: Material
var _authored_active := false
var waistbands: MultiMeshInstance3D
var approach_markers: MultiMeshInstance3D
var glow_rings: MultiMeshInstance3D
# Reuse the 12 instanced rings already drawn on mobile. A physical
# body_entered event refreshes only its own pair of rings; no new meshes,
# shaders, lights, colliders, timers, signals or audio channels are created.
const PULSE_DECAY := 2.2
const PULSE_REARM := 0.14
var ring_origins: Array[Transform3D] = []
var collar_origins: Array[Transform3D] = []
var marker_rest: Array[float] = []
var marker_tiers: Array[int] = []
var pulse_strength: Array[float] = []
var pulse_cooldowns: Array[float] = []
var pulse_events := 0
var quality_level := 1

static func station_z(index: int, next_layout: int) -> float:
    # At real module seams, away from peg gardens, moving gates and fork exits.
    # The ±0.55 m rematch offset remains inside each 2.8 m overlapping floor.
    return STATION_Z[index]+[-0.55,0.0,0.55][posmod(next_layout+index,3)]

static func side_offset(index: int, side: int, track: int,
        next_layout: int) -> float:
    var phase: int = posmod(index+next_layout+clampi(track,0,2),3)
    return float(side)*(EDGE_X+[-0.36,0.0,0.36][phase])

static func placement_at(index: int, side: int, track: int,
        next_layout: int, solo: bool) -> Vector3:
    var z: float = station_z(index,next_layout)
    if solo and track == 0 and next_layout == 2 and index == 1 and side == -1:
        # Space the spring post away from the rail seam and next baffle.
        z += 2.6
    return Vector3(TRACK_PATH.center_at(z,track)+side_offset(
        index,side,track,next_layout),TRACK_PATH.height_at(z,track)+HEIGHT*0.5,z)

func location_at(index: int, side: int) -> Vector3:
    return placement_at(index,side,biome,layout,solo)

func setup(track: int, next_layout: int, is_solo: bool) -> void:
    biome = clampi(track,0,2)
    layout = posmod(next_layout,3)
    solo = is_solo
    name = "PhysicalPinballKickers"
    # Three predictable spring strengths per rematch layout. Every post
    # still uses real Godot rigid-body collision response; no scripted
    # velocity changes or hidden impulses are introduced.
    var posts: Array[Transform3D] = []
    var spring_tints: Array[Color] = []
    var spring_levels: Array[int] = []
    var rings: Array[Transform3D] = []
    for station in range(STATION_Z.size()):
        for side in SIDES:
            var where: Vector3 = location_at(station,side)
            var post := StaticBody3D.new()
            post.name = "PinballKicker_%d_%s" % [
                station,"L" if side < 0 else "R"]
            post.position = where
            var phase: int = posmod(station+layout+(1 if side > 0 else 0),3)
            spring_levels.append(phase)
            marker_tiers.append(phase)
            var spring_factor: float = [0.86,0.94,1.0][phase]
            var spring_bounce: float = clampf(BOUNCE[biome]*spring_factor,
                0.0,0.98)
            var surface := PhysicsMaterial.new()
            surface.friction = 0.08
            surface.bounce = spring_bounce
            post.physics_material_override = surface
            post.set_meta("spring_bounce",spring_bounce)
            # Strength is communicated visually before the marble hits.
            spring_tints.append(Color(0.72,0.72,0.72,1.0).lerp(
                Color(1.0,1.0,1.0,1.0),float(phase)/2.0))
            post.set_meta("station",station)
            post.set_meta("side",side)
            var hit := CollisionShape3D.new()
            hit.name = "RealSpringCollider"
            var column := CylinderShape3D.new()
            column.radius = RADIUS
            column.height = HEIGHT
            hit.shape = column
            post.add_child(hit)
            add_child(post)
            bodies.append(post)
            posts.append(Transform3D(Basis(),where))
            for rim_height in [-HEIGHT*0.5+0.14,HEIGHT*0.5-0.12]:
                rings.append(Transform3D(Basis(),
                    where+Vector3(0.0,rim_height,0.0)))
    var barrel := CylinderMesh.new()
    barrel.top_radius = RADIUS
    barrel.bottom_radius = RADIUS
    barrel.height = HEIGHT
    barrel.radial_segments = 16
    barrel.rings = 1
    var metal := StandardMaterial3D.new()
    metal.albedo_color = COLORS[biome].darkened(0.24)
    metal.metallic = 0.55
    metal.roughness = 0.24
    metal.emission_enabled = true
    metal.emission = COLORS[biome]
    metal.emission_energy_multiplier = 0.27
    metal.vertex_color_use_as_albedo = true
    _column_mesh = barrel
    _column_material = metal
    cylinders = _batch("BouncyLacquerColumns",barrel,metal,posts)
    for index in range(spring_tints.size()):
        cylinders.multimesh.set_instance_color(index,spring_tints[index])
    # Distinctive recessed metallic waistbands, shared across all six posts.
    # GPU-instanced, non-colliding and shadowless: no additional physics cost.
    var trim_mesh := TorusMesh.new()
    # Keep the visible trim outside the 0.67 m barrel rather than
    # burying half of its torus inside the opaque metal surface.
    trim_mesh.inner_radius = 0.675
    trim_mesh.outer_radius = 0.735
    trim_mesh.rings = 14
    trim_mesh.ring_segments = 5
    var trim_material := StandardMaterial3D.new()
    trim_material.albedo_color = [Color("#e2c99a"),
        Color("#c1e6f4"),Color("#d9a78c")][biome]
    trim_material.metallic = 0.82
    trim_material.roughness = 0.28
    trim_material.emission_enabled = true
    trim_material.emission = COLORS[biome]
    trim_material.emission_energy_multiplier = 0.08
    var trim_transforms: Array[Transform3D] = []
    for post_transform in posts:
        # Two restrained collars make the post read as an engineered
        # spring mechanism rather than a plain cylinder at racing speed.
        for collar_height in [-HEIGHT*0.27,HEIGHT*0.27]:
            trim_transforms.append(Transform3D(Basis(),
                post_transform.origin+Vector3(0.0,collar_height,0.0)))
    waistbands = _batch("SpringMachinedWaistbands",trim_mesh,trim_material,
        trim_transforms)
    collar_origins = trim_transforms
    # Forward warning geometry: visible before contact, no physics cost.
    var marker_mesh := PrismMesh.new()
    marker_mesh.size = Vector3(0.64,0.09,0.46)
    var marker_paint := StandardMaterial3D.new()
    marker_paint.albedo_color = COLORS[biome].lightened(0.22)
    marker_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    marker_paint.emission_enabled = true
    marker_paint.emission = COLORS[biome]
    marker_paint.emission_energy_multiplier = 0.30
    marker_paint.vertex_color_use_as_albedo = true
    var marker_transforms: Array[Transform3D] = []
    for post_transform in posts:
        var position: Vector3 = post_transform.origin
        marker_transforms.append(Transform3D(Basis(),Vector3(
            position.x,position.y-HEIGHT*0.5+0.065,position.z+1.12)))
    approach_markers = _batch("SpringApproachChevrons",marker_mesh,
        marker_paint,marker_transforms)
    for index in range(marker_transforms.size()):
        # Match the marker's resting brightness to its actual spring tier.
        var rest: float = 0.66+float(spring_levels[index])*0.11
        marker_rest.append(rest)
        approach_markers.multimesh.set_instance_color(index,
            _marker_tint(index,rest))
    var torus := TorusMesh.new()
    # A thin halo remains legible without obscuring the track edge.
    torus.inner_radius = 0.73
    torus.outer_radius = 0.83
    torus.rings = 18
    torus.ring_segments = 6
    var glow := StandardMaterial3D.new()
    glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    # White base lets instance tint control the visible halo brightness.
    glow.albedo_color = Color.WHITE
    glow.emission_enabled = true
    glow.emission = COLORS[biome]
    glow.emission_energy_multiplier = 0.48
    # Per-instance contact highlights reuse the same twelve ring meshes.
    glow.vertex_color_use_as_albedo = true
    glow_rings = _batch("SpringContactHalos",torus,glow,rings)
    for slot in range(rings.size()):
        glow_rings.multimesh.set_instance_color(slot,Color(0.50,0.50,0.50))
    ring_origins = rings.duplicate()
    pulse_strength.resize(bodies.size())
    pulse_cooldowns.resize(bodies.size())
    reset_pulses()

func _batch(label_text: String, mesh: Mesh, paint: Material,
        transforms: Array[Transform3D]) -> MultiMeshInstance3D:
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    # Must be configured before instance_count in Godot 4.
    instances.use_colors = label_text == "SpringContactHalos" or (
        label_text == "SpringApproachChevrons") or (
        label_text == "BouncyLacquerColumns")
    instances.use_custom_data = label_text == "BouncyLacquerColumns"
    instances.mesh = mesh
    instances.instance_count = transforms.size()
    for i in range(transforms.size()):
        instances.set_instance_transform(i,transforms[i])
    var art := MultiMeshInstance3D.new()
    art.name = label_text
    art.multimesh = instances
    art.material_override = paint
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(art)
    return art

# CPU pose is shared by the renderer and scene diagnostics; the physical
# cylinder and collision material never compress or move.
func spring_collar_pose(slot: int, strength: float) -> Transform3D:
    var rest: Transform3D = collar_origins[slot]
    var compression := smoothstep(0.0,1.0,clampf(strength,0.0,1.0))
    var direction := 1.0 if slot%2 == 0 else -1.0
    rest.origin.y += direction*0.14*compression
    return rest

func _write_ring_pair(index: int) -> void:
    if not is_instance_valid(glow_rings) or quality_level == 0:
        return
    # Fast attack, soft falloff: the physical strike reads immediately,
    # while the halo settles smoothly instead of shrinking linearly.
    var strength: float = clampf(pulse_strength[index],0.0,1.0)
    var visual_strength: float = strength*strength*(3.0-2.0*strength)
    if _authored_active:
        cylinders.multimesh.set_instance_custom_data(index,
            Color(visual_strength,float(marker_tiers[index])*0.5,0.0,1.0))
    var multiplier: float = 1.0+visual_strength*(0.62 if quality_level == 2 else 0.48)
    for edge in range(2):
        var slot: int = index*2+edge
        var baseline: Transform3D = ring_origins[slot]
        if is_instance_valid(waistbands):
            waistbands.multimesh.set_instance_transform(slot,spring_collar_pose(slot,strength))
        var slightly_offset: float = multiplier if edge == 0 else (
            1.0+(multiplier-1.0)*0.72)
        glow_rings.multimesh.set_instance_transform(slot,Transform3D(
            baseline.basis.scaled(Vector3(slightly_offset,1.0,slightly_offset)),
            baseline.origin))
        # A darker resting rim blooms to a bright warm-white contact flash.
        # Per-instance vertex tint affects albedo; emissive biome identity
        # stays constant without a light, shader or additional draw call.
        var flash: float = visual_strength*(1.0 if edge == 0 else 0.70)
        var rest: Color = COLORS[biome].darkened(0.50)
        glow_rings.multimesh.set_instance_color(slot,rest.lerp(
            Color(1.0,0.96,0.86),flash))

# Hue encodes the physical spring tier in every quality preset. A quick
# glance reveals stronger posts before contact without extra geometry.
func _marker_tint(index: int, brightness: float) -> Color:
    var tier: int = marker_tiers[index]
    var tint: Color = [
        Color("#b4dfcf"),Color("#ffe3a2"),Color("#ffab87")
    ][tier]
    return tint*brightness

func reset_pulses() -> void:
    pulse_events = 0
    for index in range(pulse_strength.size()):
        pulse_strength[index] = 0.0
        pulse_cooldowns[index] = 0.0
        if is_instance_valid(approach_markers):
            var rest: float = marker_rest[index]
            approach_markers.multimesh.set_instance_color(index,
                _marker_tint(index,rest))
        _write_ring_pair(index)

func notify_contact(body: Node, intensity: float) -> bool:
    # Called by the existing local player's real RigidBody3D body_entered
    # signal. No proximity guesses or invented contact events.
    if not is_instance_valid(body) or not (body is StaticBody3D) or (
        body.get_parent() != self):
        return false
    var index: int = bodies.find(body)
    if index < 0 or not is_finite(intensity) or intensity < 0.16 or (
        pulse_cooldowns[index] > 0.0):
        return false
    pulse_strength[index] = maxf(pulse_strength[index],
        clampf(intensity,0.0,1.0))
    pulse_cooldowns[index] = PULSE_REARM
    pulse_events += 1
    if quality_level > 0 and is_instance_valid(approach_markers):
        approach_markers.multimesh.set_instance_color(index,
            _marker_tint(index,1.0))
    _write_ring_pair(index)
    return true

func advance_visuals(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    # A long Android background/resume frame must not leave the spring
    # warning stuck in its hit state. Cooldowns use elapsed wall-frame time;
    # visual pulses consume the same bounded elapsed time in small steps.
    var decay_time: float = minf(delta,0.50)
    for index in range(pulse_strength.size()):
        pulse_cooldowns[index] = maxf(0.0,pulse_cooldowns[index]-delta)
        if pulse_strength[index] <= 0.0:
            continue
        var previous: float = pulse_strength[index]
        pulse_strength[index] = maxf(0.0,
            previous-decay_time*PULSE_DECAY)
        # Avoid redundant per-frame GPU uploads in economy mode. The warning
        # markers remain visible with their static strength-tier colors.
        if quality_level == 0:
            continue
        _write_ring_pair(index)
        if is_instance_valid(approach_markers):
            var marker_brightness: float = lerpf(marker_rest[index],1.0,
                clampf(pulse_strength[index],0.0,1.0))
            approach_markers.multimesh.set_instance_color(index,
                _marker_tint(index,marker_brightness))

static func _load_shell(biome: int) -> ArrayMesh:
    if _shells.has(biome):
        return _shells[biome]
    var scene := load(SHELLS[biome]) as PackedScene
    if scene == null:
        return null
    var shell := scene.instantiate()
    var model := shell as MeshInstance3D
    if model == null:
        var children := shell.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            model = children.front() as MeshInstance3D
    var art: ArrayMesh
    if model != null and model.mesh is ArrayMesh and model.mesh.get_surface_count() == 1:
        art = model.mesh
    shell.free()
    _shells[biome] = art
    return art

func _set_shell_quality() -> void:
    if not is_instance_valid(cylinders):
        return
    var art := _load_shell(biome) if quality_level > 0 else null
    _authored_active = art != null
    var target: Mesh = art if _authored_active else _column_mesh
    if cylinders.multimesh.mesh == target:
        return
    cylinders.multimesh.mesh = target
    if not _authored_active:
        cylinders.material_override = _column_material
        return
    if not _shell_materials.has(biome):
        var paint := ShaderMaterial.new()
        paint.shader = SHELL_SHADER
        paint.set_shader_parameter("theme",biome)
        paint.set_shader_parameter("resonance",COLORS[biome])
        _shell_materials[biome] = paint
    cylinders.material_override = _shell_materials[biome]

func set_quality(quality: int) -> void:
    # All six real collision posts persist on every mobile tier.
    quality_level = clampi(quality,0,2)
    _set_shell_quality()
    # Economy mode keeps the physical silhouette, dropping decorative
    # trim and animated glow to reduce geometry and fragment workload.
    if is_instance_valid(waistbands):
        waistbands.visible = quality_level > 0
    if is_instance_valid(approach_markers):
        # Gameplay warnings must remain visible even in economy mode:
        # removing them made low-end Android players approach spring posts
        # without the same advance cues as higher-quality devices.
        approach_markers.visible = true
        # Economy must restore the static spring tier, rather than keep
        # a bright impact frozen indefinitely after dropping quality.
        for index in range(pulse_strength.size()):
            var strength: float = clampf(pulse_strength[index],0.0,1.0) if quality_level > 0 else 0.0
            var brightness: float = lerpf(marker_rest[index],1.0,strength)
            approach_markers.multimesh.set_instance_color(index,
                _marker_tint(index,brightness))
    if is_instance_valid(glow_rings):
        glow_rings.visible = quality_level > 0
        if quality_level > 0:
            for index in range(pulse_strength.size()):
                _write_ring_pair(index)
