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


static func install_footings_and_sills(parent: Node3D, stage: Node3D, floor_paint: Material,
        sill_paint: Material) -> Array[GeometryInstance3D]:
    var section_length: float = stage.SEGMENT_LENGTH
    # Preserve the beveled box's object-space coordinates, which are also
    # the footing wood shader's texture coordinates.
    var footing := VISUALS.rounded_box(Vector3(35.0,0.75,section_length+0.12),0.09)
    var sill := VISUALS.rounded_box(Vector3(0.2,0.28,section_length-0.6),0.024)
    var floor_positions: Array[Vector3] = []
    var left: Array[Vector3] = []
    var right: Array[Vector3] = []
    for section in range(stage.SEGMENTS):
        var z := 8.0-float(section)*section_length
        var y: float = stage.height_at(z)
        floor_positions.append(Vector3(0.0,y-3.7,z))
        if section%2 == 0:
            left.append(Vector3(-16.27,y+0.5,z))
            right.append(Vector3(16.27,y+0.5,z))
    var batches: Array[GeometryInstance3D] = []
    # Small longitudinal groups retain individual-side culling and avoid
    # submitting long stretches of the room to nearby directional lights.
    for family in [[floor_positions,footing,floor_paint,"Footings"],
            [left,sill,sill_paint,"SillsLeft"],[right,sill,sill_paint,"SillsRight"]]:
        var points: Array[Vector3] = family[0]
        for first in range(0,points.size(),2):
            var group := MultiMesh.new()
            group.transform_format = MultiMesh.TRANSFORM_3D
            group.mesh = family[1]
            group.instance_count = mini(2,points.size()-first)
            for slot in range(group.instance_count):
                var point := points[first+slot]
                var basis := Basis.IDENTITY
                if family[3] == "Footings":
                    basis = Basis.from_euler(Vector3(-atan(stage.track_grade_at(point.z)),0.0,0.0))
                group.set_instance_transform(slot,Transform3D(basis,point))
            var node := MultiMeshInstance3D.new()
            node.name = "Showroom%s_%02d" % [family[3],first]
            node.multimesh = group
            node.material_override = family[2]
            parent.add_child(node)
            batches.append(node)
    return batches
