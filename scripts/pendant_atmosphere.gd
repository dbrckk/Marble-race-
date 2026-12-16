extends MultiMeshInstance3D
## Eight small light volumes baked on a single forward-facing strip batch.
## No lighting, shadow, screen copy, physics body or per-frame CPU upload.
const HAZE_SHADER := preload("res://shaders/pendant_atmosphere.gdshader")
const MASKS := [
    "res://assets/textures/pendant_haze/pendant_haze_woodworks.png",
    "res://assets/textures/pendant_haze/pendant_haze_glacier.png",
    "res://assets/textures/pendant_haze/pendant_haze_forge.png",
]
const SPAN := Vector2(8.8,5.2)
const LENS_DROP := 0.17
const TINTS := [Color("#ffe4a8"),Color("#c1ebff"),Color("#ffc399")]
var origins: Array[Vector3] = []
var paint: ShaderMaterial
var quality := 0
var below_lamps := true

func setup(lamps: Array[OmniLight3D],theme: int,level: int) -> bool:
    if lamps.is_empty() or not ResourceLoader.exists(MASKS[theme],"Texture2D"):
        return false
    var mask := load(MASKS[theme]) as Texture2D
    if mask == null:
        return false
    name = "PendantAtmosphere"
    var beam := QuadMesh.new()
    beam.size = SPAN
    var batch := MultiMesh.new()
    batch.mesh = beam
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.instance_count = lamps.size()
    for i in lamps.size():
        var center := lamps[i].position-Vector3.UP*(LENS_DROP+SPAN.y*0.5)
        origins.append(center)
        batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,center))
    multimesh = batch
    # Covers the full axis-facing rotation in the vertex program.
    var extents := Vector3(SPAN.x,SPAN.y,SPAN.x)*0.5
    var bounds := AABB(origins[0]-extents,extents*2.0)
    for center in origins:
        bounds = bounds.merge(AABB(center-extents,extents*2.0))
    custom_aabb = bounds
    paint = ShaderMaterial.new()
    paint.shader = HAZE_SHADER
    paint.set_shader_parameter("beam_mask",mask)
    paint.set_shader_parameter("haze_tint",TINTS[theme])
    material_override = paint
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    set_quality(level)
    return true

func set_quality(level: int) -> void:
    quality = clampi(level,0,2)
    if is_instance_valid(paint):
        paint.set_shader_parameter("strength",[0.0,0.245,0.33][quality])
        paint.set_shader_parameter("range_far",[0.0,63.0,83.0][quality])
    visible = quality > 0 and below_lamps

func set_ceiling_cutaway(lower_view: bool) -> void:
    below_lamps = lower_view
    visible = quality > 0 and below_lamps
