extends Node3D
## Decorative geometry only. One MultiMesh for hundreds of track rivets.
## No extra rigid bodies or expensive realtime shadow maps.
const GOLD := Color("#d9b67b")
const TRACK_LENGTH := 18
const SCULPTURES = preload("res://scripts/course_sculptures.gd")
const ZONE_FINISH = preload("res://shaders/track_zone_finish.gdshader")
const ZONE_HARDWARE = preload("res://shaders/zone_hardware.gdshader")
const ZONE_MODELS := [
    "res://assets/models/zone_hardware/zone_body_woodworks.glb",
    "res://assets/models/zone_hardware/zone_body_glacier.glb",
    "res://assets/models/zone_hardware/zone_body_forge.glb",
]
static var _hardware_meshes: Dictionary = {}
var hardware_finishes: Array[ShaderMaterial] = []
var beacons: Array[Node3D] = []
var pulsing_materials: Array[StandardMaterial3D] = []
const RIVETS_PER_SECTION := 18
const RIVET_BUFFER_STRIDE := 16 # 3x4 transform rows + RGBA; no custom data.
const RIVET_CULL_MARGIN := 1.0
var _rivet_art: MultiMeshInstance3D
var _rivet_source: PackedFloat32Array = []
var _rivet_rear: Array[AABB] = []
var _rivet_far: Array[AABB] = []
var _rivet_range := Vector2i(0,TRACK_LENGTH)
# Lane paint groups share the same conservative depth test as the rivets.
# The two ordered source buffers remain immutable for exact restoration.
var _paint_batches: Array[Dictionary] = []
var _paint_sections: Array[AABB] = []
var _paint_present: PackedByteArray = []
var _paint_rear: Array[AABB] = []
var _paint_far: Array[AABB] = []
var _paint_range := Vector2i(0,TRACK_LENGTH)

var clock := 0.0
var checkpoint_flashes := [0.0,0.0,0.0]
const CHECKPOINT_FLASH_DURATION := 1.4
var line_details: Array[Dictionary] = []
var theme := 0
var zone_finishes: Array[Dictionary] = []
var finish_quality := -1
static var _forge_jet_mesh: ArrayMesh
static var _sector_lenses: Dictionary = {}

func _ready() -> void:
    var stage := get_parent().get_parent() as Node3D
    theme = clampi(int(stage.selected_track),0,2)
    _rivet_instancing()
    _road_markings()
    _biome_route_signatures()
    _checkpoint_approach_markings()
    _speed_readability_markings()
    _build_line_batches()
    _waypoint_lanterns()
    _register_zone_finishes(stage.course_mechanics)
    _apply_zone_quality(int(stage.graphics_quality))

func _register_zone_finishes(mechanics: Node3D) -> void:
    if not is_instance_valid(mechanics):
        return
    for index in range(mechanics.zones.size()):
        var zone: Node3D = mechanics.zones[index]
        if theme == 2:
            _bind_zone_finish(zone.get_node_or_null("VentFootprint"),2,index)
            _bind_zone_finish(zone.get_node_or_null("FlameWarning"),3,index)
        elif theme == 1:
            _bind_zone_finish(zone.get_node_or_null("GlacierIceSurface"),1,index)
        else:
            # Child zero is the speed surface, before its chevron batch.
            _bind_zone_finish(zone.get_child(0) as MeshInstance3D,0,index)
    if theme == 1:
        _bind_zone_finish(mechanics.get_node_or_null("GlacierGripApproach"),4,0)

func _bind_zone_finish(node: GeometryInstance3D, kind: int, station: int) -> void:
    if not is_instance_valid(node):
        return
    var original := node.material_override as StandardMaterial3D
    if original == null:
        return
    var lacquer := ShaderMaterial.new()
    lacquer.shader = ZONE_FINISH
    lacquer.set_shader_parameter("finish_kind",kind)
    lacquer.set_shader_parameter("foundation",original.albedo_color)
    lacquer.set_shader_parameter("station_phase",float(station)*1.31)
    var entry := {"node":node,"original":original,"finish":lacquer}
    if kind <= 2:
        var premium := _zone_hardware(kind)
        if premium != null:
            var finish := ShaderMaterial.new()
            finish.shader = ZONE_HARDWARE
            finish.set_shader_parameter("kind",kind)
            finish.set_shader_parameter("highlight",[Color("#ffe3a2"),Color("#c1efff"),Color("#ff8b48")][kind])
            entry["finish"] = finish
            entry["original_mesh"] = (node as MeshInstance3D).mesh
            entry["finish_mesh"] = premium
            hardware_finishes.append(finish)
    if kind == 3:
        var plume := node as MeshInstance3D
        entry["original_mesh"] = plume.mesh
        entry["finish_mesh"] = _vent_jet_asset()
    zone_finishes.append(entry)

func _apply_zone_quality(quality: int) -> void:
    if finish_quality == quality:
        return
    finish_quality = quality
    for entry in zone_finishes:
        var node := entry["node"] as GeometryInstance3D
        if not is_instance_valid(node):
            continue
        if quality > 0:
            var finish := entry["finish"] as ShaderMaterial
            finish.set_shader_parameter("detail_tier",float(quality))
            node.material_override = finish
        else:
            node.material_override = entry["original"]
        if entry.has("finish_mesh"):
            (node as MeshInstance3D).mesh = (
                entry["finish_mesh"] if quality > 0 else entry["original_mesh"])

static func _zone_hardware(kind: int) -> ArrayMesh:
    if _hardware_meshes.has(kind):
        return _hardware_meshes[kind] as ArrayMesh
    if not ResourceLoader.exists(ZONE_MODELS[kind],"PackedScene"):
        return null
    var packed := load(ZONE_MODELS[kind]) as PackedScene
    if packed == null:
        return null
    var source := packed.instantiate()
    var model := source as MeshInstance3D
    if model == null:
        var children := source.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            model = children[0] as MeshInstance3D
    var sculpt: ArrayMesh
    if model != null and model.transform == Transform3D.IDENTITY and model.mesh is ArrayMesh:
        var candidate := model.mesh as ArrayMesh
        if candidate.get_surface_count() == 1:
            sculpt = candidate
    source.free()
    _hardware_meshes[kind] = sculpt
    return sculpt

func _sync_hardware(stage: Node3D, delta: float) -> void:
    if hardware_finishes.is_empty() or not is_instance_valid(stage.course_mechanics):
        return
    var zones: Node3D = stage.course_mechanics
    if theme == 0:
        for i in hardware_finishes.size():
            var previous: float = zones.speed_pulses[i]
            if previous <= 0.0:
                continue
            var after := maxf(0.0,previous-delta)
            zones.speed_pulses[i] = after
            hardware_finishes[i].set_shader_parameter("surface_event",after/zones.PAD_VISUAL_LENGTH)
    elif theme == 2 and finish_quality > 0:
        var t: float = zones.vent_display_clock()
        for i in hardware_finishes.size():
            hardware_finishes[i].set_shader_parameter("surface_event",zones.vent_charge(i,t))
            hardware_finishes[i].set_shader_parameter("vent_is_hot",t >= 0.0 and zones.vent_active(i,t))

static func _vent_jet_asset() -> ArrayMesh:
    if is_instance_valid(_forge_jet_mesh):
        return _forge_jet_mesh
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Three asymmetrical short tongues fit inside the old sphere's maximum
    # footprint. One opaque surface replaces the sphere, not an added pass.
    _vent_jet(surface,Vector2.ZERO,0.42,0.52,Vector2(0.09,-0.05),1.0)
    _vent_jet(surface,Vector2(-0.31,0.16),0.25,0.30,Vector2(-0.13,0.09),0.72)
    _vent_jet(surface,Vector2(0.29,-0.19),0.24,0.19,Vector2(0.14,-0.13),0.61)
    surface.index()
    _forge_jet_mesh = surface.commit()
    return _forge_jet_mesh

static func _vent_jet(surface: SurfaceTool, center: Vector2, width: float,
        tip_height: float, lean: Vector2, pigment: float) -> void:
    var origin := Vector3(center.x,-0.52,center.y)
    var summit := Vector3(center.x+lean.x,tip_height,center.y+lean.y)
    var rings := PackedVector2Array([Vector2(width,0.0),
        Vector2(width*0.82,0.35),Vector2(width*0.52,0.69)])
    var sides := 7
    for side in range(sides):
        var a := TAU*float(side)/float(sides)
        var b := TAU*float(side+1)/float(sides)
        var d1 := Vector3(cos(a),0,sin(a))
        var d2 := Vector3(cos(b),0,sin(b))
        _vent_face(surface,origin,origin+d2*width,origin+d1*width,pigment)
        for band in range(rings.size()-1):
            var lower := origin.lerp(summit,rings[band].y)
            var upper := origin.lerp(summit,rings[band+1].y)
            var p := lower+d1*rings[band].x
            var q := lower+d2*rings[band].x
            var r := upper+d2*rings[band+1].x
            var t := upper+d1*rings[band+1].x
            _vent_face(surface,p,q,r,pigment)
            _vent_face(surface,p,r,t,pigment)
        var shoulder := origin.lerp(summit,rings[2].y)
        _vent_face(surface,shoulder+d1*rings[2].x,
            shoulder+d2*rings[2].x,summit,pigment*0.82)

static func _vent_face(surface: SurfaceTool, a: Vector3,
        b: Vector3, c: Vector3, pigment: float) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for point in [a,b,c]:
        surface.set_color(Color(pigment,0.46,0.20))
        surface.set_normal(normal)
        surface.add_vertex(point)

func _center(z: float) -> float:
    var stage := get_parent().get_parent() as Node3D
    return stage.track_center_at(z) if is_instance_valid(stage) else 0.0

func _height(z: float) -> float:
    return (get_parent().get_parent() as Node3D).height_at(z)

func _rivet_instancing() -> void:
    var material=StandardMaterial3D.new()
    material.albedo_color=Color.WHITE
    material.metallic=0.73
    material.roughness=0.29
    material.vertex_color_use_as_albedo=true
    var mesh=SphereMesh.new()
    mesh.radius=0.090
    mesh.height=0.047
    mesh.radial_segments=8
    mesh.rings=3
    mesh.material=material
    var positions: Array[Vector3]=[]
    for section in range(TRACK_LENGTH):
        for unit in range(6):
            var z = 8.0-section*12.0+(unit-2.5)*1.87
            for side in [-1.0,1.0]:
                # Along the colorful outer rails.
                positions.append(Vector3(side*6.85+_center(z), _height(z)+1.245,z))
            if unit%2==0:
                positions.append(Vector3(-6.15+_center(z),_height(z)+0.032,z))
                positions.append(Vector3(6.15+_center(z),_height(z)+0.032,z))
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_colors=true
    mm.mesh=mesh
    mm.instance_count=positions.size()
    for i in range(positions.size()):
        mm.set_instance_transform(i,Transform3D(Basis(),positions[i]))
        mm.set_instance_color(i,[Color("#f9deaa"),Color("#d0effc"),Color("#ffcc95")][theme] if i%7==0 else
            [Color("#9f9da3"),Color("#94afc2"),Color("#9d7970")][theme])
    var node=MultiMeshInstance3D.new()
    node.name="GoldFastenersInstanced"
    node.multimesh=mm
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    if DisplayServer.get_name() == "headless" or ProjectSettings.get_setting(
            "physics/common/physics_interpolation",false):
        return
    if positions.size() != TRACK_LENGTH*RIVETS_PER_SECTION:
        return
    # Keep the engine's exact packed transform/tint bytes. Future changes
    # to the layout or renderer must fall back rather than guess a stride.
    _rivet_source = mm.buffer
    if _rivet_source.size() != positions.size()*RIVET_BUFFER_STRIDE:
        return
    _rivet_art = node
    var bounds := mesh.get_aabb()
    var sections: Array[AABB] = []
    for section in TRACK_LENGTH:
        var start := section*RIVETS_PER_SECTION
        var piece := AABB(bounds.position+positions[start],bounds.size)
        for i in range(start+1,start+RIVETS_PER_SECTION):
            piece = piece.merge(AABB(bounds.position+positions[i],bounds.size))
        sections.append(piece)
    for section in TRACK_LENGTH:
        var rear := sections[section]
        var far := sections[TRACK_LENGTH-1-section]
        if section > 0:
            rear = rear.merge(_rivet_rear[section-1])
            far = far.merge(_rivet_far[section-1])
        _rivet_rear.append(rear)
        _rivet_far.append(far)
    # Padded (unrendered) slots in clipped buffers cannot change this
    # exact original spatial registration of the single existing batch.
    mm.custom_aabb = _rivet_rear.back()


func _update_rivet_visibility(stage: Node3D) -> void:
    if not is_instance_valid(_rivet_art):
        return
    if stage.race_state != "RACING" or stage.cam_mode != 0 or stage.net.role == "server" or (
            _rivet_art.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
        _set_rivet_range(0,TRACK_LENGTH)
        _set_paint_range(0,TRACK_LENGTH)
        return
    var camera := stage.camera as Camera3D
    var player := stage.player as RigidBody3D
    if not is_instance_valid(camera) or not is_instance_valid(player) or (
            player.finished or player.eliminated or not camera.current or (
            camera.projection != Camera3D.PROJECTION_PERSPECTIVE)):
        _set_rivet_range(0,TRACK_LENGTH)
        _set_paint_range(0,TRACK_LENGTH)
        return
    var eye := camera.get_camera_transform()
    var origin := _rivet_art.to_local(eye.origin)
    var normal := _rivet_art.global_basis.transposed()*(-eye.basis.z)
    if not origin.is_finite() or not normal.is_finite() or normal.z >= -0.5:
        _set_rivet_range(0,TRACK_LENGTH)
        _set_paint_range(0,TRACK_LENGTH)
        return
    var distance := normal.dot(origin)
    var first := _outside_rivet_sections(_rivet_rear,normal,distance-RIVET_CULL_MARGIN)
    var end := TRACK_LENGTH-_outside_rivet_sections(
        _rivet_far,-normal,-distance-camera.far-RIVET_CULL_MARGIN)
    _set_rivet_range(first,maxi(end,first))
    if not _paint_batches.is_empty():
        var paint_first := _outside_rivet_sections(_paint_rear,normal,distance-RIVET_CULL_MARGIN)
        var paint_end := TRACK_LENGTH-_outside_rivet_sections(
            _paint_far,-normal,-distance-camera.far-RIVET_CULL_MARGIN)
        _set_paint_range(paint_first,maxi(paint_end,paint_first))


static func _outside_rivet_sections(groups: Array[AABB], normal: Vector3,
        depth: float) -> int:
    var direction := normal.abs()
    var lo := 0
    var hi := groups.size()
    # Cumulative AABBs make each rejected prefix contiguous and safe even
    # through course curves. Find the longest envelope outside the plane.
    while lo < hi:
        var mid: int = (lo+hi)/2
        var box := groups[mid]
        var edge := normal.dot(box.get_center())+direction.dot(box.size)*0.5
        if edge < depth:
            lo = mid+1
        else:
            hi = mid
    return lo


func _set_rivet_range(first: int, end: int) -> void:
    var next := Vector2i(first,end)
    if next == _rivet_range:
        return
    var mm := _rivet_art.multimesh
    var count := (end-first)*RIVETS_PER_SECTION
    if first == 0 and end == TRACK_LENGTH:
        mm.buffer = _rivet_source
    elif count > 0:
        var stride := RIVETS_PER_SECTION*RIVET_BUFFER_STRIDE
        var visible := _rivet_source.slice(first*stride,end*stride)
        visible.resize(_rivet_source.size())
        mm.buffer = visible
    mm.visible_instance_count = count
    _rivet_range = next


func _thin_line(location: Vector3, size: Vector3, color: Color, emission := 0.0, angle := 0.0) -> void:
    line_details.append({
        "position":location, "size":size, "color":color, "emission":emission, "angle":angle
    })

func _paint_group(z: float) -> int:
    return clampi(roundi((8.0-z)/12.0),0,TRACK_LENGTH-1)


func _build_line_batches() -> void:
    var can_cull := is_instance_valid(_rivet_art)
    if can_cull:
        _paint_sections.resize(TRACK_LENGTH)
        _paint_present.resize(TRACK_LENGTH)
    # All lane symbols share a unit BoxMesh and are scaled with transforms.
    # Color comes from per-instance vertex color, so a few hundred decorations
    # cost only two GPU draw calls instead of one call per colored marking.
    for emission in [0.05,0.20]:
        var details: Array[Dictionary] = []
        for item in line_details:
            if is_equal_approx(float(item["emission"]),emission):
                details.append(item)
        if details.is_empty():
            continue
        var art := BoxMesh.new()
        art.size = Vector3.ONE
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color.WHITE
        mat.vertex_color_use_as_albedo = true
        mat.roughness = 0.45
        mat.emission_enabled = true
        mat.emission = [Color("#e5c893"),Color("#a7dbf1"),Color("#f0a26d")][theme]
        mat.emission_energy_multiplier = emission
        art.material = mat
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.use_colors = true
        mm.mesh = art
        mm.instance_count = details.size()
        var groups := PackedInt32Array()
        var batch_box := AABB()
        if can_cull:
            groups.resize(details.size())
        for i in range(details.size()):
            var item: Dictionary = details[i]
            var stage := get_parent().get_parent() as Node3D
            var location: Vector3 = item["position"]
            var pitch := Basis(Vector3.RIGHT,-atan(float(stage.track_grade_at(location.z))))
            var basis := pitch * Basis(Vector3.UP,float(item["angle"])) * Basis.from_scale(item["size"])
            var pose := Transform3D(basis,location)
            mm.set_instance_transform(i,pose)
            mm.set_instance_color(i,item["color"])
            if can_cull:
                var group := _paint_group(location.z)
                groups[i] = group
                var box := pose * art.get_aabb()
                batch_box = batch_box.merge(box) if i > 0 else box
                _paint_sections[group] = _paint_sections[group].merge(box) if (
                    _paint_present[group] != 0) else box
                _paint_present[group] = 1
        var instance := MultiMeshInstance3D.new()
        instance.name = "LanePaintInstanced_%d" % int(emission*100)
        instance.multimesh = mm
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(instance)
        if can_cull:
            var bytes := mm.buffer
            if bytes.size() == groups.size()*RIVET_BUFFER_STRIDE:
                mm.custom_aabb = batch_box
                _paint_batches.append({"node":instance,"source":bytes,"groups":groups})
    if not _paint_batches.is_empty():
        _make_paint_prefix(_paint_rear,false)
        _make_paint_prefix(_paint_far,true)


func _make_paint_prefix(out: Array[AABB], reverse: bool) -> void:
    var box := AABB()
    var valid := false
    for i in TRACK_LENGTH:
        var group := TRACK_LENGTH-i-1 if reverse else i
        if _paint_present[group] != 0:
            box = box.merge(_paint_sections[group]) if valid else _paint_sections[group]
            valid = true
        # A leading empty bucket must not move the conservative envelope
        # towards the middle of the scene. The next populated bucket is
        # safe to include early; this can only retain extra paint.
        out.append(box)
        if valid:
            for j in i:
                if out[j].size == Vector3.ZERO:
                    out[j] = box
                else:
                    break



func _set_paint_range(first: int, end: int) -> void:
    if _paint_batches.is_empty():
        return
    # Guard the same no-shadow contract if future art changes the policy.
    for entry in _paint_batches:
        if entry.node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            first = 0
            end = TRACK_LENGTH
            break
    var next := Vector2i(first,end)
    if next == _paint_range:
        return
    for entry in _paint_batches:
        var mm: MultiMesh = entry.node.multimesh
        var source: PackedFloat32Array = entry.source
        var groups: PackedInt32Array = entry.groups
        if first == 0 and end == TRACK_LENGTH:
            mm.buffer = source
            mm.visible_instance_count = groups.size()
            continue
        var visible := PackedFloat32Array()
        var start := -1
        # Copy whole contiguous retained runs, never reorder paint or
        # regenerate transforms, colors, or intersections between marks.
        for i in groups.size():
            if groups[i] >= first and groups[i] < end:
                if start < 0:
                    start = i
            elif start >= 0:
                visible.append_array(source.slice(start*RIVET_BUFFER_STRIDE,i*RIVET_BUFFER_STRIDE))
                start = -1
        if start >= 0:
            visible.append_array(source.slice(start*RIVET_BUFFER_STRIDE))
        var count: int = visible.size()/RIVET_BUFFER_STRIDE
        if count > 0:
            visible.resize(source.size())
            mm.buffer = visible
        mm.visible_instance_count = count
    _paint_range = next


func _road_markings() -> void:
    # Real-world toy car/slot-race markings: directional speed chevrons and lane markers.
    for section in range(1,TRACK_LENGTH-1):
        if section == 1 or section%2==0:
            continue
        var z=8.0-section*12.0
        for stripe in range(4):
            var zz=z+(stripe-1.5)*2.1
            for side in [-1.0,1.0]:
                var base_x=side*3.35
                var color: Color = [Color("#eed89a"),Color("#c3eaf8"),Color("#ffc586")][theme] if section%4==1 else [Color("#a7d8c5"),Color("#a2bfdc"),Color("#dda6a2")][theme]
                _thin_line(Vector3(base_x-0.43+_center(zz),_height(zz)+0.07,zz),Vector3(0.74,0.018,0.12),
                    color,0.05,-0.70)
                _thin_line(Vector3(base_x+0.43+_center(zz),_height(zz)+0.07,zz),Vector3(0.74,0.018,0.12),
                    color,0.05,0.70)
        # lane-side marker reflectors
        for side in [-1.0,1.0]:
            var x=side*5.67
            for j in range(3):
                var zz=z+(j-1)*3.3
                _thin_line(Vector3(x+_center(zz),_height(zz)+0.045,zz),
                    Vector3(0.20,0.018,0.64),[Color("#f5e3b0"),Color("#d2f3ff"),Color("#ffcf9c")][theme],0.20)

# Readable biome-specific road language, batched into the existing two
# MultiMeshes. No additional colliders, textures, materials or draw calls.
# Sparse markings avoid hiding hazards or the marble on small screens.
func _biome_route_signatures() -> void:
    var palettes := [
        [Color("#e9c88e"),Color("#7fa88e")],
        [Color("#d5f7ff"),Color("#78b9d6")],
        [Color("#ffc48c"),Color("#d86e53")]
    ]
    for section in range(2,TRACK_LENGTH-2):
        if section % 3 != 0:
            continue
        var z := 8.0-float(section)*12.0
        var color: Color = palettes[theme][0]
        var accent: Color = palettes[theme][1]
        if theme == 0:
            # Joinery-inspired staggered cross ties, outside the racing line.
            for side in [-1.0,1.0]:
                for stripe in range(3):
                    var zz := z+float(stripe-1)*1.25
                    _thin_line(Vector3(_center(zz)+side*4.85,_height(zz)+0.055,zz),
                        Vector3(0.86,0.016,0.13),color,0.05,side*0.22)
                _thin_line(Vector3(_center(z)+side*5.35,_height(z)+0.058,z),
                    Vector3(0.13,0.016,3.2),accent,0.20)
        elif theme == 1:
            # Paired frost chevrons communicate forward travel and slip.
            for side in [-1.0,1.0]:
                for stripe in range(2):
                    var zz := z+float(stripe)*1.55
                    _thin_line(Vector3(_center(zz)+side*4.25,_height(zz)+0.058,zz),
                        Vector3(0.82,0.016,0.12),color,0.20,side*0.72)
                    _thin_line(Vector3(_center(zz)+side*4.75,_height(zz)+0.058,zz),
                        Vector3(0.62,0.016,0.11),accent,0.05,-side*0.72)
        else:
            # Furnace hazard stripes are short, side-mounted and high contrast.
            for side in [-1.0,1.0]:
                for stripe in range(4):
                    var zz := z+float(stripe-1.5)*0.82
                    _thin_line(Vector3(_center(zz)+side*5.1,_height(zz)+0.058,zz),
                        Vector3(0.72,0.016,0.16),
                        color if stripe%2 == 0 else accent,0.20,side*0.55)

# Speed-reading rhythm: paired peripheral bars compress towards each
# sector exit. All geometry joins the existing two instanced paint batches.
# No collision, new material, animation or per-frame CPU cost.
func _speed_readability_markings() -> void:
    var main: Color = [
        Color("#f3d9a8"), Color("#c8f2ff"), Color("#ffcd9b")
    ][theme]
    var accent: Color = [
        Color("#8ab9a0"), Color("#7db7d3"), Color("#e78b70")
    ][theme]
    for section in range(3,TRACK_LENGTH-2):
        if section % 4 != 1:
            continue
        var center_z := 8.0-float(section)*12.0
        for stripe in range(4):
            # Spacing shortens in the direction of travel (-Z).
            var zz := center_z+4.0-float(stripe)*1.12+float(stripe*stripe)*0.065
            for side in [-1.0,1.0]:
                var x := _center(zz)+float(side)*5.45
                var tint: Color = main if stripe%2 == 0 else accent
                _thin_line(Vector3(x,_height(zz)+0.063,zz),
                    Vector3(0.52,0.016,0.095),tint,0.05,side*0.32)

# Checkpoint approach and exit guidance uses the same instanced paint
# batches as the rest of the track. The lane center stays unobstructed.
func _checkpoint_approach_markings() -> void:
    var stage := get_parent().get_parent() as Node3D
    var colors := [
        [Color("#f5d89d"),Color("#7fa88e")],
        [Color("#e2f9ff"),Color("#82c8e6")],
        [Color("#ffcb91"),Color("#dd765b")]
    ]
    for checkpoint in stage.CHECKPOINT_Z:
        var z: float = float(checkpoint)
        for side in [-1.0,1.0]:
            # Three short bars converge towards each checkpoint; players
            # can read the upcoming sector without HUD or new geometry.
            for step in range(3):
                var zz: float = z+3.0+float(step)*1.8
                var width: float = 0.30+float(2-step)*0.14
                _thin_line(Vector3(_center(zz)+side*4.55,_height(zz)+0.062,zz),
                    Vector3(width,0.016,0.18),colors[theme][0],0.20)
            # A restrained exit marker confirms progress but does not
            # masquerade as an item pickup or a collision hazard.
            var exit_z: float = z-2.0
            _thin_line(Vector3(_center(exit_z)+side*5.25,_height(exit_z)+0.062,exit_z),
                Vector3(0.16,0.016,1.20),colors[theme][1],0.05)

static func _sector_lens(theme_id: int) -> ArrayMesh:
    if _sector_lenses.has(theme_id):
        return _sector_lenses[theme_id]
    var lens := CylinderMesh.new()
    lens.top_radius = 0.079
    lens.bottom_radius = 0.137
    lens.height = 0.24
    lens.radial_segments = 8 if theme_id == 1 else 12
    var art := SurfaceTool.new()
    # Seat the original pulse above the modeled crown while retaining
    # the exact sector-anchor transform and timing/scale contract.
    art.append_from(lens,0,Transform3D(Basis(),Vector3(0,0.245,0)))
    var mesh := art.commit()
    _sector_lenses[theme_id] = mesh
    return mesh

func _waypoint_lanterns() -> void:
    # Metallic brass-ringed checkpoint light, glowing but not adding per-pixel light sources.
    var stage := get_parent().get_parent() as Node3D
    for n in range(stage.CHECKPOINT_Z.size()):
        var pole_offset := SCULPTURES.EDGE_SECTOR_POST_OFFSET
        var beacon_height := SCULPTURES.EDGE_SECTOR_BEACON_HEIGHT
        var z: float = stage.CHECKPOINT_Z[n]
        for side in [-1.0,1.0]:
            var pole_x: float = side*pole_offset
            var y: float = _height(z)+beacon_height
            var m=StandardMaterial3D.new()
            var col: Color = [Color("#f5c26e"),Color("#9ce8ff"),Color("#ffad6e")][theme] if n%2==0 else [Color("#9feadc"),Color("#c7dbff"),Color("#ffd18b")][theme]
            m.albedo_color=col
            m.emission_enabled=true
            m.emission=col
            m.emission_energy_multiplier=1.0
            m.metallic=0.18
            m.roughness=0.25
            var bulb=MeshInstance3D.new()
            bulb.name="CheckpointBeacon_%d" % n
            bulb.mesh = _sector_lens(theme)
            bulb.material_override=m
            bulb.position=Vector3(pole_x+_center(z),y,z)
            bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(bulb)
            beacons.append(bulb)
            pulsing_materials.append(m)

func reset_round() -> void:
    clock = 0.0
    for finish in hardware_finishes:
        finish.set_shader_parameter("surface_event",0.0)
        if theme == 2:
            finish.set_shader_parameter("vent_is_hot",false)
    for i in range(checkpoint_flashes.size()):
        checkpoint_flashes[i] = 0.0
    for i in range(pulsing_materials.size()):
        pulsing_materials[i].emission_energy_multiplier = 1.0
        beacons[i].scale = Vector3.ONE

func pulse_checkpoint(index: int) -> void:
    if index >= 0 and index < checkpoint_flashes.size():
        checkpoint_flashes[index] = CHECKPOINT_FLASH_DURATION

func _process(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    var stage := get_parent().get_parent() as Node3D
    _apply_zone_quality(int(stage.graphics_quality))
    _update_rivet_visibility(stage)
    _sync_hardware(stage,delta)
    clock = fposmod(clock+delta,TAU/3.2)
    for i in range(checkpoint_flashes.size()):
        checkpoint_flashes[i] = maxf(0.0,checkpoint_flashes[i]-delta)
    for idx in range(pulsing_materials.size()):
        var pair: int = idx / 2
        var wave := 0.45+0.45*sin(clock*3.2+float(pair)*1.9)
        var remaining: float = float(checkpoint_flashes[pair])/CHECKPOINT_FLASH_DURATION
        var celebration := smoothstep(0.0,0.82,remaining)
        var flash := celebration*(0.78+0.22*cos(remaining*TAU*2.0))
        pulsing_materials[idx].emission_energy_multiplier=0.6+wave*1.0+flash*2.3
        beacons[idx].scale=Vector3.ONE*(0.88+wave*0.15+celebration*0.17)
