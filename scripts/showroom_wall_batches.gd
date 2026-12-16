extends RefCounted
## Pure rendering: group the original static opaque side walls by three
## modules. Each group can be culled; no physics bodies or extra light pass.
const SECTIONS_PER_BATCH := 3
const WALL_X := 17.0
const WALL_ELEVATION := 4.5
const WALL_LENGTH_OVERLAP := 0.05
const VISUALS := preload("res://scripts/visuals.gd")

static func mesh_for(section_length: float) -> ArrayMesh:
    # Same dimensions and radius as the former _box(..., solid=false).
    return VISUALS.rounded_box(Vector3(1.3,19.0,section_length+WALL_LENGTH_OVERLAP),0.11)

static func install(parent: Node3D, stage: Node3D, paint: Material) -> Node3D:
    var holder := Node3D.new()
    holder.name = "ShowroomWallBatches"
    parent.add_child(holder)
    var section_length: float = stage.SEGMENT_LENGTH
    var segments: int = stage.SEGMENTS
    var surface := mesh_for(section_length)
    for start in range(0,segments,SECTIONS_PER_BATCH):
        var count := mini(SECTIONS_PER_BATCH,segments-start)
        var instances := MultiMesh.new()
        instances.transform_format = MultiMesh.TRANSFORM_3D
        instances.mesh = surface
        instances.instance_count = 2*count
        for slot in range(count):
            var z := 8.0-float(start+slot)*section_length
            var y: float = stage.height_at(z)+WALL_ELEVATION
            for flank in range(2):
                var point := Vector3(-WALL_X if flank == 0 else WALL_X,y,z)
                instances.set_instance_transform(slot*2+flank,Transform3D(Basis.IDENTITY,point))
        var slab := MultiMeshInstance3D.new()
        slab.name = "ShowroomWallSections_%02d" % start
        slab.multimesh = instances
        slab.material_override = paint
        slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        holder.add_child(slab)
    return holder
