extends Node3D
## Single batched transparent ground shadows for all rigidbody racers.
## Purely visual: contact shadows follow the inclined wooden planks.
const SHADOW_SHADER = preload("res://shaders/contact_shadow.gdshader")
const RACE_CAPACITY := 30

var racers: Array[RigidBody3D] = []
var pool: MultiMesh
var shadows: MultiMeshInstance3D
var ink: ShaderMaterial
var player_slot := -1
var shadow_interval := 1.0 / 30.0
var shadow_elapsed := 0.0

func set_update_rate(hertz: int) -> void:
    shadow_interval = 1.0 / float(maxi(1,hertz))
    shadow_elapsed = shadow_interval

func set_key_direction(direction: Vector3) -> void:
    if is_instance_valid(ink) and direction.is_finite() and direction.length_squared() > 0.01:
        ink.set_shader_parameter("key_direction",direction.normalized())

func _ready() -> void:
    var quad := QuadMesh.new()
    quad.size = Vector2(1.50,1.50)
    ink = ShaderMaterial.new()
    ink.shader = SHADOW_SHADER
    quad.material = ink
    pool = MultiMesh.new()
    pool.transform_format = MultiMesh.TRANSFORM_3D
    # Per-marble alpha fades the ground contact as a marble takes flight.
    # Keep all thirty shadows in a single MultiMesh draw call.
    pool.use_custom_data = true
    pool.instance_count = RACE_CAPACITY
    pool.mesh = quad
    pool.visible_instance_count = 0
    shadows = MultiMeshInstance3D.new()
    shadows.name = "ThirtySoftContactShadows"
    shadows.multimesh = pool
    shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(shadows)

func bind_racers(current: Array[RigidBody3D]) -> void:
    racers = current.duplicate()
    shadow_elapsed = 0.0
    var stage := get_parent() as Node3D
    ink.set_shader_parameter("tint",[
        Color("#251a19"),Color("#132638"),Color("#2b141b")][stage.selected_track])
    update_shadows()

func clear_racers() -> void:
    racers.clear()
    player_slot = -1
    pool.visible_instance_count = 0

func update_shadows() -> void:
    if not is_instance_valid(pool):
        return
    var stage := get_parent() as Node3D
    var count := 0
    player_slot = -1
    var bridge: Node3D = stage.shortcut_route
    for marble in racers:
        if count >= RACE_CAPACITY:
            break
        if not is_instance_valid(marble) or marble.eliminated or not marble.is_visible_in_tree():
            continue
        var p := marble.global_position
        if not p.is_finite():
            continue
        var pose := shadow_pose(stage,bridge,p)
        if not pose.origin.is_finite():
            continue
        var local: bool = marble == stage.player
        _write_contact(count,pose,p,local)
        if local:
            player_slot = count
        count += 1
    if pool.visible_instance_count != count:
        pool.visible_instance_count = count

func _write_contact(slot: int, pose: Transform3D, p: Vector3, local: bool) -> void:
    if not pose.origin.is_finite():
        # Keep the last finite transform; hidden instances are repacked
        # on the next batch sample instead of uploading an infinite matrix.
        pool.set_instance_custom_data(slot,Color(0.0,0.0,0.0,0.0))
        return
    var gap := maxf(0.0,p.y-pose.origin.y+0.065-0.39)
    var alpha := 1.0-smoothstep(0.0,2.8,gap)
    var contact := 1.0-smoothstep(0.025,0.62,gap)
    pool.set_instance_transform(slot,pose)
    pool.set_instance_custom_data(slot,Color(contact,float(local),clampf(gap/2.8,0.0,1.0),alpha))

# CPU-side pose is shared by the renderer and headless geometry regression.
# The dummy rendering backend does not guarantee MultiMesh transform readback.
static func shadow_pose(stage: Node3D, bridge: Node3D, p: Vector3) -> Transform3D:
    if not p.is_finite():
        return Transform3D(Basis.IDENTITY,Vector3.INF)
    var road_height: float = stage.height_at(p.z)
    var road_normal := Vector3.ZERO
    # The bypass uses its actual banked collision planes, not the
    # lower main road. Only inspect the one relevant deck segment.
    if is_instance_valid(bridge) and p.z <= bridge.ENTRY_Z and p.z >= bridge.EXIT_Z:
        var index := clampi(int((bridge.ENTRY_Z-p.z)/(
            bridge.ENTRY_Z-bridge.EXIT_Z)*bridge.SEGMENTS),0,bridge.SEGMENTS-1)
        if index < bridge.decks.size():
            var deck: Node3D = bridge.decks[index]
            var local := deck.to_local(p)
            var normal := deck.global_basis.y
            if absf(local.x) <= bridge.WIDTH*0.5 and local.y >= 0.20 and normal.y > 0.7:
                road_height = deck.global_position.y+(
                    0.28-normal.x*(p.x-deck.global_position.x)-
                    normal.z*(p.z-deck.global_position.z))/normal.y
                road_normal = normal
    var gap := maxf(0.0,p.y-road_height-0.39)
    if gap >= 2.8 or p.y < road_height+0.12:
        return Transform3D(Basis.IDENTITY,Vector3.INF)
    var radius := clampf(1.0 + gap*0.14,0.8,1.55)
    # A high marble must not look glued to the board. The soft disc
    # expands and fades continuously without extra lights or meshes.
    var location := Vector3(p.x,road_height+0.065,p.z)
    var axis: Basis
    if road_normal == Vector3.ZERO:
        axis = Basis(Vector3.RIGHT,-PI*0.5-atan(stage.track_grade_at(p.z)))
    else:
        axis = Basis(Quaternion(Vector3.UP,road_normal))*Basis(Vector3.RIGHT,-PI*0.5)
    var basis := axis.scaled(Vector3(radius,radius,radius))
    return Transform3D(basis,location)

func _process(delta: float) -> void:
    if not visible or racers.is_empty() or not is_finite(delta) or delta <= 0.0:
        return
    var stage := get_parent() as Node3D
    # The first AI can finish or freeze long before the rest of the pack.
    # Do not let that racer stop all other shadows from following physics.
    if stage.race_state != "RACING" or stage.net.role == "server":
        return
    shadow_elapsed += delta
    if shadow_elapsed >= shadow_interval:
        shadow_elapsed = fmod(shadow_elapsed,shadow_interval)
        update_shadows()
    elif player_slot >= 0:
        # Keep the local marble grounded at display cadence: only one
        # slot refreshes between the existing pack-wide 30 Hz updates.
        var marble: Node3D = stage.player
        if is_instance_valid(marble) and not marble.eliminated and marble.is_visible_in_tree():
            var p := marble.global_position
            _write_contact(player_slot,shadow_pose(stage,stage.shortcut_route,p),p,true)
