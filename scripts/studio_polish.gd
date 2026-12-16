extends Node3D
## v1.6: photographic-track visual language, GPU-instanced and collision-free.
## Pale lane guides and pre-obstacle warnings are rendering hints only.
const TrackPath = preload("res://scripts/track_path.gd")
const CourseSculptures = preload("res://scripts/course_sculptures.gd")
const ShortcutRoute = preload("res://scripts/shortcut_route.gd")
const SHOULDER := 4.17
const PAINT_LIFT := 0.021
const PAINT_TINTS := [Color("#efc990"),Color("#c1dbec"),Color("#d3a18a")]
const COLORS := [
    Color("#eac48f"), Color("#8ddad4"), Color("#f4a798")
]
var quality := 1
var guide_nodes: Array[GeometryInstance3D] = []

func _ready() -> void:
    var stage := get_parent().get_parent()
    var tint: Color = COLORS[clampi(int(stage.selected_track),0,2)]
    _shoulder_inlays(stage)
    _checkpoint_stripes(tint)
    _warning_stripes(stage,tint)
    set_quality(stage.graphics_quality)

func _batch(name_text: String, size: Vector3, positions: Array[Vector3],
    color: Color, emission: float) -> MultiMeshInstance3D:
    var shape := BoxMesh.new()
    shape.size = size
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.34
    mat.metallic = 0.20
    mat.emission_enabled = emission > 0.0
    mat.emission = color
    mat.emission_energy_multiplier = emission
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = shape
    multi.instance_count = positions.size()
    var stage := get_parent().get_parent() as Node3D
    for i in range(positions.size()):
        # Marking orientation follows the same physical rolling slope.
        var basis := Basis(Vector3.RIGHT,-atan(
            stage.track_grade_at(positions[i].z)))
        multi.set_instance_transform(i,Transform3D(basis,positions[i]))
    var node := MultiMeshInstance3D.new()
    node.name = name_text
    node.multimesh = multi
    node.material_override = mat
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    guide_nodes.append(node)
    return node

func _track_center(z: float) -> float:
    var stage := get_parent().get_parent() as Node3D
    return stage.track_center_at(z) if is_instance_valid(stage) else 0.0

func _height(z: float) -> float:
    return (get_parent().get_parent() as Node3D).height_at(z)

func _shoulder_inlays(stage: Node3D) -> void:
    # Replace the eighty independent stitch boxes with one opaque paint
    # surface. Parallel shoulders frame the road, not a recommended line.
    var biome: int = stage.selected_track
    var variation: int = stage.built_variation
    var ink: Color = PAINT_TINTS[biome]
    var protected := _protected_paint_areas()
    var paint := SurfaceTool.new()
    paint.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.0,1.0]:
        for section in range(2,15):
            var middle: float = 8.0-float(section)*12.0
            var start: float = middle+4.62
            var end: float = middle-4.62
            for sample in range(8):
                var z0: float = lerpf(start,end,float(sample)/8.0)
                var z1: float = lerpf(start,end,float(sample+1)/8.0)
                if _reserved_shoulder(z0,z1,side,biome,variation) or (
                        _paint_overlaps(stage,z0,z1,side,protected)):
                    continue
                var width0 := _paint_width(stage,z0,sample,biome)
                var width1 := _paint_width(stage,z1,sample+1,biome)
                var luminous: Color = ink if biome != 1 or sample in [0,1,6,7] else ink.darkened(0.13)
                _paint_quad(paint,stage,z0,z1,side,0.0,width0,width1,luminous)
                # Timber's thin marquetry pin line and Forge's longer
                # parallel rolled-metal bead. Ice instead has cut ends.
                if (biome == 0 and sample in [2,3,4,5]) or (biome == 2 and sample in [1,2,3,4,5,6]):
                    _paint_quad(paint,stage,z0,z1,side,0.21,0.053,0.053,ink.darkened(0.19))
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 0.65
    mat.emission_enabled = true
    mat.emission = ink
    mat.emission_energy_multiplier = 0.11
    var strip := MeshInstance3D.new()
    strip.name = "CurveShoulderInlays"
    strip.mesh = paint.commit()
    strip.material_override = mat
    strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(strip)
    guide_nodes.append(strip)

func _protected_paint_areas() -> Array[Rect2]:
    # The shoulder is almost always clear. Let the occasional hazard that
    # actually extends across it cut the decorative paint at its real edge.
    var areas: Array[Rect2] = []
    for shape: CollisionShape3D in get_parent().find_children("*","CollisionShape3D",true,false):
        var label_text := str(shape.get_parent().name)
        if not (label_text.begins_with("AntiEdgeBaffle_") or
                label_text.begins_with("SlalomBlock_") or label_text == "LowFrictionIce"):
            continue
        if not shape.shape is BoxShape3D:
            continue
        var half: Vector3 = shape.shape.size*0.5
        var basis := shape.global_basis
        var x := absf(basis.x.x)*half.x+absf(basis.y.x)*half.y+absf(basis.z.x)*half.z
        var z := absf(basis.x.z)*half.x+absf(basis.y.z)*half.y+absf(basis.z.z)*half.z
        var center := Vector2(shape.global_position.x,shape.global_position.z)
        var span := Vector2(x,z)
        areas.append(Rect2(center-span,span*2.0).grow(0.13))
    return areas

static func _paint_overlaps(stage: Node3D,z0: float,z1: float,
        side: float,areas: Array[Rect2]) -> bool:
    var left: float = stage.track_center_at(z0)+side*SHOULDER
    var right: float = stage.track_center_at(z1)+side*SHOULDER
    var span := Rect2(Vector2(minf(left,right)-0.25,z1),
        Vector2(absf(right-left)+0.50,z0-z1))
    for area in areas:
        if area.intersects(span):
            return true
    return false

static func _reserved_shoulder(z0: float,z1: float,side: float,biome: int,variation: int) -> bool:
    # Yield the surface to real split paint, banked apexes and bridge
    # portals. Symmetrical shoulders have no lane priority or green arrows.
    for split in [-46.0,-106.0,-166.0]:
        if z0 >= split-0.8 and z1 <= split+0.8:
            return true
    if side == ShortcutRoute.side_for(biome) and (
            (z0 >= -59.0 and z1 <= -43.0) or (z0 >= -116.0 and z1 <= -98.0)):
        return true
    for section in CourseSculptures.BANK_SECTIONS:
        var bank: float = CourseSculptures.bank_z(section,variation)
        if side == CourseSculptures.bank_side(section,biome,variation) and (
                z0 >= bank-CourseSculptures.BANK_HALF_LENGTH-0.8 and
                z1 <= bank+CourseSculptures.BANK_HALF_LENGTH+0.8):
            return true
    return false

static func _paint_width(stage: Node3D,z: float,sample: int,biome: int) -> float:
    # Thicken across tighter bends, taper into gaps so the end doesn't
    # resemble a blocking line. No change to the centerline or physics.
    var curve: float = absf(stage.track_center_at(z+2.0)-2.0*
        stage.track_center_at(z)+stage.track_center_at(z-2.0))
    var width: float = [0.20,0.23,0.19][biome]
    if sample in [0,8]:
        return width*(0.30 if biome != 1 else 0.62)
    return width+clampf(curve*2.7,0.0,0.075)

static func _paint_point(stage: Node3D,z: float,x: float) -> Vector3:
    # Each span lives wholly inside one real 12m tilted road module, past
    # its rounded ends and the seam connector. Match its visible top plane.
    var center_z := 8.0-roundf((8.0-z)/12.0)*12.0
    var slope: float = stage.track_grade_at(center_z)
    var y: float = (stage.height_at(center_z)-0.34+0.325*sqrt(1.0+slope*slope)+
        slope*(z-center_z)+PAINT_LIFT)
    return Vector3(stage.track_center_at(z)+x,y,z)

static func _paint_quad(paint: SurfaceTool,stage: Node3D,z0: float,z1: float,
        side: float,offset: float,width0: float,width1: float,ink: Color) -> void:
    var center := side*(SHOULDER+offset)
    var a := _paint_point(stage,z0,center-width0*0.5)
    var b := _paint_point(stage,z0,center+width0*0.5)
    var c := _paint_point(stage,z1,center+width1*0.5)
    var d := _paint_point(stage,z1,center-width1*0.5)
    var normal := (b-a).cross(c-a).normalized()
    for vertex in [a,c,b,a,d,c]:
        paint.set_color(ink)
        paint.set_normal(normal)
        paint.add_vertex(vertex)

func _checkpoint_stripes(tint: Color) -> void:
    var points: Array[Vector3] = []
    for z in [-46.0,-106.0,-166.0]:
        points.append(Vector3(_track_center(z),_height(z)+0.05,z))
    _batch("PrecisionSplitStripe_3",Vector3(10.8,0.02,0.17),
        points,tint,0.37)

func _warning_stripes(stage: Node3D, tint: Color) -> void:
    var points: Array[Vector3] = []
    # Both end modules have collision-aligned paint in their obstacle meshes.
    for warning in stage.hazard_beacons.slice(2,-2):
        var z: float = float(warning["z"])+2.6
        var x := -5.18 if warning["side"] == "LEFT" else 5.18
        for i in range(3):
            var ahead := z+float(i)*0.48
            points.append(Vector3(x+_track_center(ahead),_height(ahead)+0.052,ahead))
    _batch("WarningTactileApproach",Vector3(1.22,0.018,0.16),
        points,tint.lightened(0.2),0.24)

func set_quality(value: int) -> void:
    quality = clampi(value,0,2)
    # Keep checkpoint stripes always. No decorative marking costs in economy.
    for node in guide_nodes:
        if node.name == "PrecisionSplitStripe_3":
            node.visible = true
        else:
            node.visible = quality >= 1
