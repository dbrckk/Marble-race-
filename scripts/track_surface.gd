extends Node3D
## GPU-instanced track art independent of the physical track colliders.
const LEN := 12.0
const SLOPE := 0.085
const PLANK := Vector3(1.315, 0.65, LEN + 0.08)
const RAIL := Vector3(0.57, 1.26, 4.04)
const GROOVE := Vector3(0.018, 0.012, 5.0)
const ROAD_FLOOR := &"race_road_floor"
const Visuals = preload("res://scripts/visuals.gd")
# Half-width and height from foot to cap. The upright beside a marble spans
# the full collision width. Only the plinth, shoulder and crown recede.
const RAIL_PROFILES := [
    [Vector2(0.21,-0.63), Vector2(0.285,-0.54), Vector2(0.285,-0.27),
     Vector2(0.255,-0.23), Vector2(0.285,-0.18), Vector2(0.285,0.37),
     Vector2(0.27,0.56), Vector2(0.205,0.63)],
    [Vector2(0.22,-0.63), Vector2(0.285,-0.47), Vector2(0.285,-0.25),
     Vector2(0.23,-0.20), Vector2(0.285,-0.13), Vector2(0.285,0.31),
     Vector2(0.235,0.50), Vector2(0.125,0.63)],
    [Vector2(0.23,-0.63), Vector2(0.285,-0.56), Vector2(0.285,-0.29),
     Vector2(0.24,-0.24), Vector2(0.285,-0.17), Vector2(0.285,0.38),
     Vector2(0.23,0.46), Vector2(0.23,0.63)]
]
# Plinth, base, recessed inlay, lower bevel, panel, shoulder, crown and top.
const RAIL_COLORS := [
    [Color("#57392c"), Color("#875740"), Color("#3a2923"), Color("#a4724e"),
     Color("#986044"), Color("#68412d"), Color("#d4a76b"), Color("#e4c38c")],
    [Color("#253e58"), Color("#365573"), Color("#152e48"), Color("#74bacb"),
     Color("#4d859f"), Color("#76bdcc"), Color("#c0e8ed"), Color("#e1f4f3")],
    [Color("#302629"), Color("#534347"), Color("#271c22"), Color("#9b4f3a"),
     Color("#61515a"), Color("#342a31"), Color("#ab654c"), Color("#d58a65")]
]
const SUPPORT_PAINT := [
    [Color("#48362b"),Color("#c79b61"),Color("#926949")],
    [Color("#314b62"),Color("#a1d6e5"),Color("#608da6")],
    [Color("#352e37"),Color("#bc8661"),Color("#7a5656")]
]
static var _support_meshes: Dictionary = {}
static var _rail_meshes: Dictionary = {}
static var _rail_materials: Dictionary = {}
static var _trim_materials: Dictionary = {}

var _rail_biome := 0
var _rail_batch: MultiMeshInstance3D


var planks: Array[Dictionary] = []
var rails: Array[Transform3D] = []
var grooves: Array[Transform3D] = []
var batches: Array[MultiMeshInstance3D] = []
var original_mesh_count := 0
var _grid_materials: Array[ShaderMaterial] = []
var _chase_stage: Node3D
var _section_bounds: Array[AABB] = []
var _section_has_bounds := PackedByteArray()
var _rear_bounds: Array[AABB] = []
var _far_bounds: Array[AABB] = []
var _section_counts: Array[PackedInt32Array] = []
var _culled_through := -1
var _far_section := -1
var _batch_sources: Array[PackedFloat32Array] = []
var _batch_strides := PackedInt32Array()
var _batch_buffer_starts := PackedInt32Array()
var _support_batch: MultiMeshInstance3D
var _support_rear_bounds: Array[AABB] = []

func _basis(grade: float) -> Basis:
    return Basis(Vector3.RIGHT,-atan(grade))

func register_plank(at: Vector3, material_index: int, grade: float = SLOPE) -> void:
    planks.append({"at":at, "material":material_index, "grade":grade})
    original_mesh_count += 1

func register_rail(at: Vector3, grade: float = SLOPE) -> void:
    rails.append(Transform3D(_basis(grade),at))
    original_mesh_count += 1

func register_groove(at: Vector3, grade: float = SLOPE) -> void:
    grooves.append(Transform3D(_basis(grade),at))
    original_mesh_count += 1

func _batch(label_text: String, mesh: Mesh, material: Material,
        transforms: Array[Transform3D], plank_codes: Array[Color] = []) -> void:
    if transforms.is_empty():
        return
    var geometry := MultiMesh.new()
    geometry.transform_format = MultiMesh.TRANSFORM_3D
    geometry.mesh = mesh
    var has_codes := plank_codes.size() == transforms.size()
    geometry.use_custom_data = has_codes
    geometry.instance_count = transforms.size()
    # A MultiMesh can draw one prefix only. Group sections from far to near
    # without changing the order of neighbours or authored plank metadata.
    var section_counts := PackedInt32Array()
    section_counts.resize(_section_bounds.size())
    var buckets: Array[Array] = []
    for section in range(_section_bounds.size()):
        buckets.append([])
    for i in range(transforms.size()):
        var at := transforms[i].origin.z
        var bin := clampi(roundi((8.0-at)/LEN),0,_section_bounds.size()-1)
        buckets[bin].append(i)
    var slot := 0
    var bounds := mesh.get_aabb()
    for section in range(_section_bounds.size()-1,-1,-1):
        section_counts[section] = slot
        for i: int in buckets[section]:
            geometry.set_instance_transform(slot,transforms[i])
            if has_codes:
                geometry.set_instance_custom_data(slot,plank_codes[i])
            var aabb := transforms[i]*bounds
            if _section_has_bounds[section] > 0:
                _section_bounds[section] = _section_bounds[section].merge(aabb)
            else:
                _section_bounds[section] = aabb
                _section_has_bounds[section] = 1
            slot += 1
    _section_counts.append(section_counts)
    _batch_sources.append(geometry.buffer)
    _batch_strides.append(16 if has_codes else 12)
    _batch_buffer_starts.append(0)
    var art := MultiMeshInstance3D.new()
    art.name = label_text
    art.multimesh = geometry
    art.material_override = material
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(art)
    batches.append(art)

func _build_group(items: Array[Dictionary], materials: Array, mesh: Mesh, prefix: String) -> void:
    var stage := get_parent().get_parent() as Node3D
    var lane_count := int(stage.PLANK_COUNT)
    for index in range(materials.size()):
        var transforms: Array[Transform3D] = []
        var codes: Array[Color] = []
        for slot in range(items.size()):
            var item := items[slot]
            if int(item["material"]) != index:
                continue
            transforms.append(Transform3D(_basis(float(item["grade"])),item["at"]))
            var lane := slot%lane_count
            var section: int = slot/lane_count
            # Deck metadata travels with the existing instances. Neither
            # ordinary showroom meshes nor any rail use the unique tag.
            codes.append(Color(float(lane)/float(lane_count-1),
                float(section)/18.0,float((section+lane*2)%4)*0.25,0.625))
        _batch("%s_%02d" % [prefix,index],mesh,materials[index],transforms,codes)

static func _rail_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
        d: Vector3, color: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for position in [a,b,c,a,c,d]:
        surface.set_normal(normal)
        surface.set_color(color)
        surface.add_vertex(position)

static func _rail_mesh(biome: int) -> ArrayMesh:
    if _rail_meshes.has(biome):
        return _rail_meshes[biome]
    var profile: Array = RAIL_PROFILES[biome]
    var colors: Array = RAIL_COLORS[biome]
    var half_length := RAIL.z * 0.5
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in range(profile.size()-1):
        var lower: Vector2 = profile[index]
        var upper: Vector2 = profile[index+1]
        var near_lower := Vector3(lower.x,lower.y,half_length)
        var near_upper := Vector3(upper.x,upper.y,half_length)
        var far_lower := Vector3(lower.x,lower.y,-half_length)
        var far_upper := Vector3(upper.x,upper.y,-half_length)
        var mirror := Vector3(-1.0,1.0,1.0)
        _rail_quad(surface,near_lower,near_upper,far_upper,far_lower,colors[index])
        _rail_quad(surface,far_lower*mirror,far_upper*mirror,
            near_upper*mirror,near_lower*mirror,colors[index])
        _rail_quad(surface,near_lower,near_lower*mirror,
            near_upper*mirror,near_upper,colors[index].darkened(0.16))
        _rail_quad(surface,far_lower*mirror,far_lower,
            far_upper,far_upper*mirror,colors[index].darkened(0.16))
    var foot: Vector2 = profile.front()
    var crown: Vector2 = profile.back()
    _rail_quad(surface,Vector3(-foot.x,foot.y,-half_length),Vector3(-foot.x,foot.y,half_length),
        Vector3(foot.x,foot.y,half_length),Vector3(foot.x,foot.y,-half_length),colors[0])
    _rail_quad(surface,Vector3(-crown.x,crown.y,half_length),Vector3(-crown.x,crown.y,-half_length),
        Vector3(crown.x,crown.y,-half_length),Vector3(crown.x,crown.y,half_length),colors.back())
    surface.index()
    _rail_meshes[biome] = surface.commit()
    return _rail_meshes[biome]

static func _rail_material(biome: int) -> StandardMaterial3D:
    if not _rail_materials.has(biome):
        var finish := StandardMaterial3D.new()
        finish.vertex_color_use_as_albedo = true
        finish.vertex_color_is_srgb = true
        finish.roughness = [0.54,0.27,0.36][biome]
        finish.metallic = [0.12,0.10,0.42][biome]
        _rail_materials[biome] = finish
    return _rail_materials[biome]

static func _trim_material(biome: int) -> ShaderMaterial:
    if not _trim_materials.has(biome):
        var finish := ShaderMaterial.new()
        finish.shader = preload("res://shaders/guardrail_trim.gdshader")
        finish.set_shader_parameter("biome",biome)
        # Android exports all project resources. Load just this circuit's
        # texture on first use; a cold Economy session need not read it.
        var atlas_path: String = [
            "res://assets/textures/rail_trim_woodworks.png",
            "res://assets/textures/rail_trim_glacier.png",
            "res://assets/textures/rail_trim_forge.png"
        ][biome]
        finish.set_shader_parameter("finish_map",load(atlas_path) as Texture2D)
        finish.set_shader_parameter("hardware_color",[
            Color("#cda261"),Color("#acd2db"),Color("#b77557")
        ][biome])
        finish.set_shader_parameter("metalness",[0.18,0.28,0.49][biome])
        finish.set_shader_parameter("satin",[0.53,0.39,0.43][biome])
        _trim_materials[biome] = finish
    return _trim_materials[biome]

# One shadow-free draw replaces the paired generic pedestal meshes. This
# batch belongs beside (not inside) the ten closed-budget road/rail batches.
func install_supports(stage: Node3D, board: Node3D) -> void:
    var biome := clampi(int(stage.selected_track),0,2)
    var assembly := MultiMesh.new()
    assembly.transform_format = MultiMesh.TRANSFORM_3D
    assembly.mesh = support_mesh(biome)
    assembly.instance_count = 12
    var mesh_bounds := assembly.mesh.get_aabb()
    _support_rear_bounds.clear()
    for station in range(assembly.instance_count):
        var z := 5.0-float(station)*17.0
        # The footing remains vertical while the bearing joins the true deck.
        var location := Vector3(stage.track_center_at(z),stage.height_at(z),z)
        # Far-to-near order leaves a drawable prefix as solid trestles pass
        # completely behind the moving eye. Board and road share local space.
        assembly.set_instance_transform(assembly.instance_count-1-station,
            Transform3D(Basis.IDENTITY,location))
        var bounds := AABB(mesh_bounds.position+location,mesh_bounds.size)
        if station > 0:
            bounds = _support_rear_bounds[station-1].merge(bounds)
        _support_rear_bounds.append(bounds)
    var art := MultiMeshInstance3D.new()
    art.name = "DeckTrestles_Instanced"
    art.multimesh = assembly
    art.material_override = _rail_material(biome)
    art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    board.add_child(art)
    _support_batch = art

static func support_mesh(biome: int) -> ArrayMesh:
    if _support_meshes.has(biome):
        return _support_meshes[biome]
    var palette: Array = SUPPORT_PAINT[biome]
    var art := SurfaceTool.new()
    art.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Visible below the guard from bends and side cameras; both outer
    # bearing shoes stay just below the track's physical upper surface.
    _support_box(art,Vector3(12.96,0.44,0.83),Vector3(0,-0.69,0),palette[0])
    _support_box(art,Vector3(12.54,0.10,0.93),Vector3(0,-0.89,0),palette[1])
    for side in [-1.0,1.0]:
        var leg := Vector3(side*5.48,-1.98,0.0)
        var foot := Vector3(side*5.62,-3.34,0.0)
        _support_box(art,Vector3(1.06,0.43,0.85),foot,palette[0])
        _support_box(art,Vector3(0.94,0.34,0.76),Vector3(side*6.11,-0.69,0),palette[2])
        _support_box(art,Vector3(0.59,0.14,0.80),Vector3(side*6.14,-0.52,0),palette[1])
        match biome:
            0:
                # Wooden trestle: half-lap knee, iron shoes, and end grain strip.
                _support_box(art,Vector3(0.50,2.52,0.55),leg,palette[2])
                _support_beam(art,leg+Vector3(0,-0.43,0),
                    Vector3(side*3.79,-0.87,0),0.28,0.48,palette[2])
                _support_box(art,Vector3(0.59,0.25,0.63),
                    leg+Vector3(0,-0.86,0),palette[0])
            1:
                # Split, cold-anodized legs and a wide steel root plate.
                _support_beam(art,foot,Vector3(side*5.04,-0.77,-0.22),
                    0.30,0.30,palette[2])
                _support_beam(art,foot,Vector3(side*5.91,-0.77,0.26),
                    0.30,0.30,palette[1])
                _support_box(art,Vector3(0.82,0.21,0.72),
                    foot+Vector3(0,0.44,0),palette[0])
            _:
                # Black steel column, copper cap, and riveted cross-bracing.
                _support_box(art,Vector3(0.48,2.54,0.51),leg,palette[0])
                _support_beam(art,Vector3(side*5.42,-3.01,side*0.16),
                    Vector3(-side*0.88,-0.89,side*0.16),
                    0.22,0.24,palette[2])
                _support_box(art,Vector3(0.60,0.27,0.64),
                    leg+Vector3(0,0.88,0),palette[1])
    art.index()
    var assembly := art.commit()
    _support_meshes[biome] = assembly
    return assembly

static func _support_beam(surface: SurfaceTool, start: Vector3, finish_at: Vector3,
        width: float, depth: float, tint: Color) -> void:
    var length := start.distance_to(finish_at)
    var vertical := (finish_at-start)/length
    var horizontal := vertical.cross(Vector3.BACK).normalized()
    var transverse := horizontal.cross(vertical).normalized()
    _support_box(surface,Vector3(width,length,depth),(start+finish_at)*0.5,tint,
        Basis(horizontal,vertical,transverse))

static func _support_box(surface: SurfaceTool, size: Vector3, at: Vector3,
        tint: Color, frame := Basis.IDENTITY) -> void:
    var x := frame.x*size.x*0.5
    var y := frame.y*size.y*0.5
    var z := frame.z*size.z*0.5
    var lower := [at-x-y-z,at+x-y-z,at+x-y+z,at-x-y+z]
    var upper := [at-x+y-z,at+x+y-z,at+x+y+z,at-x+y+z]
    for i in range(4):
        var next := (i+1)%4
        _rail_quad(surface,lower[i],lower[next],upper[next],upper[i],
            tint.darkened(0.08 if i%2 == 0 else 0.17))
    _rail_quad(surface,upper[0],upper[1],upper[2],upper[3],tint.lightened(0.10))
    _rail_quad(surface,lower[0],lower[3],lower[2],lower[1],tint.darkened(0.22))

func _configure_start_grid(materials: Array) -> void:
    var stage := get_parent().get_parent() as Node3D
    # Match the existing eight-column spawn (12.2 - row*1.12).
    # Offsets come from the same authoritative course centerline as spawning.
    var offsets := Vector4.ZERO
    for row in 4:
        offsets[row] = stage.track_center_at(12.2-float(row)*1.12)
    _grid_materials.clear()
    for entry in materials:
        var wood := entry as ShaderMaterial
        if wood != null and not _grid_materials.has(wood):
            _grid_materials.append(wood)
            wood.set_shader_parameter("grid_signal_stage",-1)
            wood.set_shader_parameter("grid_row_centers",offsets)
            wood.set_shader_parameter("grid_line_center",stage.track_center_at(2.25))

func set_start_signal(stage: int) -> void:
    # Called only by the existing countdown edge, never per frame. Materials
    # are reused by the next race, so _configure_start_grid resets them.
    for wood in _grid_materials:
        wood.set_shader_parameter("grid_signal_stage",stage)

func finish(wood_materials: Array, biome: int, groove_material: Material) -> void:
    _chase_stage = get_parent().get_parent() as Node3D
    _section_bounds.resize(int(_chase_stage.SEGMENTS))
    _section_has_bounds.resize(_section_bounds.size())
    var plank_mesh := Visuals.rounded_box(PLANK,0.078)
    var groove_mesh := Visuals.rounded_box(GROOVE,0.00144)
    _configure_start_grid(wood_materials)
    _build_group(planks,wood_materials,plank_mesh,"OakPlank")
    _rail_biome = biome
    _batch("ProfiledSafetyRails",_rail_mesh(biome),_rail_material(biome),rails)
    _rail_batch = get_node_or_null("ProfiledSafetyRails") as MultiMeshInstance3D
    var inlay := groove_material as StandardMaterial3D
    if biome > 0 and is_instance_valid(inlay):
        inlay = inlay.duplicate() as StandardMaterial3D
        inlay.albedo_color = [Color("#82563d"),Color("#567785"),Color("#38444b")][biome]
        inlay.roughness = 0.64
        groove_material = inlay
    _batch("GrooveInlays",groove_mesh,groove_material,grooves)
    _rear_bounds.resize(_section_bounds.size())
    var rear := _section_bounds[0]
    for i in range(_section_bounds.size()):
        if _section_has_bounds[i] > 0:
            rear = rear.merge(_section_bounds[i])
        _rear_bounds[i] = rear
    _far_bounds.resize(_section_bounds.size())
    var far := _section_bounds[-1]
    for i in range(_section_bounds.size()-1,-1,-1):
        if _section_has_bounds[i] > 0:
            far = far.merge(_section_bounds[i])
        _far_bounds[i] = far
    set_process(not ProjectSettings.get_setting("physics/common/physics_interpolation",false))

func _set_visible_sections(rear: int, far: int = -1) -> void:
    if rear == _culled_through and far == _far_section:
        return
    _culled_through = rear
    _far_section = far
    for i in range(batches.size()):
        var art := batches[i]
        var pool := art.multimesh
        var sources := _batch_sources[i]
        var stride := _batch_strides[i]
        var first := 0
        var end := pool.instance_count
        # Only the existing unshadowed deck, rail and groove instances.
        # Keep the entire batch if a renderer cannot supply its buffer.
        if art.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            var offsets := _section_counts[i]
            if far >= 0 and far < offsets.size() and sources.size() == end*stride:
                first = end if far == 0 else offsets[far-1]
            if rear >= 0:
                end = offsets[rear]
        if _batch_buffer_starts[i] != first:
            # Sections run from far to near in the original buffer. Shift
            # one contiguous slice only when crossing a far section, never
            # once per frame. The rear cutoff only changes the draw count.
            if first == 0:
                pool.buffer = sources
            else:
                var retained := sources.slice(first*stride)
                retained.resize(sources.size())
                pool.buffer = retained
            _batch_buffer_starts[i] = first
        var count := maxi(0,end-first)
        if count == pool.instance_count:count = -1
        if pool.visible_instance_count != count:
            pool.visible_instance_count = count

static func _far_cutoff(cumulative: Array[AABB], origin: Vector3,
        normal: Vector3, nearest: Vector3, plane_distance: float) -> int:
    var lo := 0
    var hi := cumulative.size()
    while lo < hi:
        var mid: int = (lo+hi)/2
        var bounds := cumulative[mid]
        var corner := bounds.get_center()+bounds.size*0.5*nearest
        if normal.dot(corner-origin) > plane_distance:
            hi = mid
        else:
            lo = mid+1
    return lo

func _process(_delta: float) -> void:
    if not is_instance_valid(_chase_stage) or _chase_stage.race_state not in ["RACING","COUNTDOWN"] or (
            _chase_stage.cam_mode != 0 or _chase_stage.net.role == "server"):
        _set_visible_sections(-1)
        _set_support_cutoff(0)
        return
    var camera := _chase_stage.camera as Camera3D
    var player := _chase_stage.player as RigidBody3D
    if not is_instance_valid(camera) or not is_instance_valid(player) or (
            player.finished or player.eliminated or not camera.current or (
            camera.projection != Camera3D.PROJECTION_PERSPECTIVE or not is_finite(camera.far))):
        _set_visible_sections(-1)
        _set_support_cutoff(0)
        return
    var eye := camera.get_camera_transform()
    var origin := to_local(eye.origin)
    var normal := global_basis.transposed()*(-eye.basis.z)
    if not origin.is_finite() or not normal.is_finite() or normal.z >= -0.5:
        _set_visible_sections(-1)
        _set_support_cutoff(0)
        return
    # A perspective camera cannot see anything behind its eye plane.
    # Cull only when every corner of all omitted instances is behind it,
    # including bevel, curvature, track slopes and a 1 m safety margin.
    var positive := Vector3(signf(normal.x),signf(normal.y),signf(normal.z))
    var racing: bool = _chase_stage.race_state == "RACING"
    var rear := _rear_cutoff(_rear_bounds,origin,normal,positive)-1 if racing else -1
    var far := _far_cutoff(_far_bounds,origin,normal,-positive,camera.far+1.0)
    _set_visible_sections(rear,far if far < _far_bounds.size() else -1)
    if is_instance_valid(_support_batch):
        _set_support_cutoff(_rear_cutoff(_support_rear_bounds,origin,normal,positive) if racing else 0)

static func _rear_cutoff(cumulative: Array[AABB], origin: Vector3,
        normal: Vector3, positive: Vector3) -> int:
    var lo := 0
    var hi := cumulative.size()
    while lo < hi:
        var mid: int = (lo+hi)/2
        var bounds := cumulative[mid]
        var corner := bounds.get_center()+bounds.size*0.5*positive
        if normal.dot(corner-origin) < -1.0:
            lo = mid+1
        else:
            hi = mid
    return lo

func _set_support_cutoff(behind: int) -> void:
    if is_instance_valid(_support_batch):
        var pool := _support_batch.multimesh
        var count := pool.instance_count-behind if behind > 0 and (
            _support_batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) else -1
        if pool.visible_instance_count != count:
            pool.visible_instance_count = count

func set_detail_quality(quality: int) -> void:
    # Keep the main track visible in every preset, suppress only small etchings.
    # Do not burden Economy with a texture/shader branch. Swap only the rail
    # material; the shared trestle material and the physical rails are untouched.
    if is_instance_valid(_rail_batch):
        var finish: Material = _rail_material(_rail_biome) if quality <= 0 else (
            _trim_material(_rail_biome))
        if _rail_batch.material_override != finish:
            _rail_batch.material_override = finish
    var detail := get_node_or_null("GrooveInlays")
    if is_instance_valid(detail):
        detail.visible = quality > 0

func get_batch_count() -> int:
    return batches.size()
