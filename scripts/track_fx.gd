extends Node3D
## Decorative geometry only. One MultiMesh for hundreds of track rivets.
## No extra rigid bodies or expensive realtime shadow maps.
const GOLD := Color("#d9b67b")
const TRACK_LENGTH := 18
const SCULPTURES = preload("res://scripts/course_sculptures.gd")
var beacons: Array[Node3D] = []
var pulsing_materials: Array[StandardMaterial3D] = []
var clock := 0.0
var checkpoint_flashes := [0.0,0.0,0.0]
const CHECKPOINT_FLASH_DURATION := 1.4
var line_details: Array[Dictionary] = []
var theme := 0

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

func _thin_line(location: Vector3, size: Vector3, color: Color, emission := 0.0, angle := 0.0) -> void:
    line_details.append({
        "position":location, "size":size, "color":color, "emission":emission, "angle":angle
    })

func _build_line_batches() -> void:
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
        for i in range(details.size()):
            var item: Dictionary = details[i]
            var stage := get_parent().get_parent() as Node3D
            var location: Vector3 = item["position"]
            var pitch := Basis(Vector3.RIGHT,-atan(float(stage.track_grade_at(location.z))))
            var basis := pitch * Basis(Vector3.UP,float(item["angle"])) * Basis.from_scale(item["size"])
            mm.set_instance_transform(i,Transform3D(basis,location))
            mm.set_instance_color(i,item["color"])
        var instance := MultiMeshInstance3D.new()
        instance.name = "LanePaintInstanced_%d" % int(emission*100)
        instance.multimesh = mm
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(instance)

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
                var x: float = _center(zz)+side*5.45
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
            m.emission_energy_multiplier=1.25
            m.metallic=0.18
            m.roughness=0.25
            var bulb=MeshInstance3D.new()
            bulb.name="CheckpointBeacon_%d" % n
            var lens := CylinderMesh.new()
            lens.top_radius = 0.09
            lens.bottom_radius = 0.15
            lens.height = 0.30
            lens.radial_segments = 8 if theme == 1 else 12
            bulb.mesh = lens
            bulb.material_override=m
            bulb.position=Vector3(pole_x+_center(z),y,z)
            bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(bulb)
            beacons.append(bulb)
            pulsing_materials.append(m)

func reset_round() -> void:
    clock = 0.0
    for i in range(checkpoint_flashes.size()):
        checkpoint_flashes[i] = 0.0
    for i in range(pulsing_materials.size()):
        pulsing_materials[i].emission_energy_multiplier = 1.25
        beacons[i].scale = Vector3.ONE

func pulse_checkpoint(index: int) -> void:
    if index >= 0 and index < checkpoint_flashes.size():
        checkpoint_flashes[index] = CHECKPOINT_FLASH_DURATION

func _process(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    clock = fposmod(clock+delta,TAU/3.2)
    for i in range(checkpoint_flashes.size()):
        checkpoint_flashes[i] = maxf(0.0,checkpoint_flashes[i]-delta)
    for idx in range(pulsing_materials.size()):
        var pair: int = idx / 2
        var wave := 0.45+0.45*sin(clock*3.2+float(pair)*1.9)
        var remaining: float = float(checkpoint_flashes[pair])/CHECKPOINT_FLASH_DURATION
        var celebration := smoothstep(0.0,0.82,remaining)
        var flash := celebration*(0.78+0.22*cos(remaining*TAU*2.0))
        pulsing_materials[idx].emission_energy_multiplier=0.85+wave*1.05+flash*2.3
        beacons[idx].scale=Vector3.ONE*(0.88+wave*0.15+celebration*0.17)
