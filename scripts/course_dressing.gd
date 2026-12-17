extends Node3D
## Offline-designed dressing layer for v0.7. Everything here is decorative: no colliders.
## Shared material/MultiMesh reduces draw calls on low-power GLES Android devices.

const FLAG_SHADER = preload("res://shaders/race_flag.gdshader")
const TrackWorld = preload("res://scripts/track_universes.gd")
const MACHINE_FINISH = preload("res://shaders/station_fabrication.gdshader")
const STATION_PATHS := [
    ["res://assets/models/station_glacier_0.glb","res://assets/models/station_glacier_1.glb",
     "res://assets/models/station_glacier_2.glb"],
    ["res://assets/models/station_forge_0.glb","res://assets/models/station_forge_1.glb",
     "res://assets/models/station_forge_2.glb"]
]
static var _sculpted_stations: Dictionary = {}
static var _sculpted_materials: Dictionary = {}
const STATION_Z := [-22.0,-118.0,-154.0]
const STATION_LIFT := [[1.27,1.18,1.38],[1.36,1.40,1.23]]
const STATION_NAMES := [
    ["GlacierSurveyStation","GlacierPrismRig","GlacierCoolantManifold"],
    ["ForgeTippingCrucible","ForgeQuenchRadiator","ForgeRiserStacks"]
]
const STATION_RADIUS := 1.95
static var _station_assets: Dictionary = {}
var station_batches: Array[MultiMeshInstance3D] = []
var station_roots: Array[Transform3D] = []
var _station_finish: StandardMaterial3D
const SLOPE := 0.085
const SEGMENTS := 18
const LEN := 12.0
const PALETTES := [
    [Color("#b9473a"),Color("#e5b969"),Color("#39765f"),Color("#795843")],
    [Color("#387c9c"),Color("#c1e4ee"),Color("#4966a3"),Color("#427c82")],
    [Color("#a74731"),Color("#f0a449"),Color("#5e566d"),Color("#84483b")]
]
const TRIMS := [Color("#f4d79a"),Color("#d9f6ff"),Color("#ffd19a")]
var theme := 0
var _gold: StandardMaterial3D
var _dark: StandardMaterial3D
var _wood: StandardMaterial3D
var _flag_materials: Array[ShaderMaterial] = []
# Keep exact original box positions, dimensions and shared materials while
# combining the small *static* ornaments into distance-cullable GPU batches.
var static_boxes: Array[Dictionary] = []
var static_batches: Array[MultiMeshInstance3D] = []

func _ready() -> void:
    var stage := get_parent().get_parent() as Node3D
    theme = clampi(int(stage.selected_track),0,2)
    _gold = _material([Color("#d4a86a"),Color("#a8d1df"),Color("#c98a50")][theme],0.26,0.65)
    _dark = _material([Color("#393b3c"),Color("#354b60"),Color("#3b3033")][theme],0.43,0.38)
    _wood = _material([Color("#7a5238"),Color("#4b7284"),Color("#57433d")][theme],
        [0.68,0.48,0.56][theme],[0.0,0.22,0.32][theme])
    _modular_bracing()
    _flags_and_plates()
    _batch_static_boxes()
    if theme > 0:
        _biome_stations(stage)
        set_station_quality(stage.graphics_quality)

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _decor_box(name_text: String, position: Vector3, size: Vector3,
    material: Material, tilt := false) -> void:
    # Legacy geometry was one MeshInstance3D per box, including rail bracing
    # and flags. Record an identical transform; never make 44 draw objects.
    static_boxes.append({
        "label":name_text, "position":position, "size":size,
        "material":material, "tilt":tilt
    })

func _batch_static_boxes() -> void:
    # Three ~72m chunks preserve frustum/distance culling. One huge multimesh
    # over the whole 216m course would defeat the camera's distance clipping.
    var groups: Dictionary = {}
    var ordered_keys: Array[String] = []
    var unit_cube := BoxMesh.new()
    unit_cube.size = Vector3.ONE
    for box in static_boxes:
        var material: Material = box["material"]
        var location: Vector3 = box["position"]
        var section: int = clampi(int(floor((8.0-location.z)/72.0)),0,2)
        var key: String = "%d:%d" % [material.get_instance_id(),section]
        if not groups.has(key):
            groups[key] = {"material":material,"transforms":[]}
            ordered_keys.append(key)
        var axis := Basis(Vector3.RIGHT,-atan(_grade(location.z))) if bool(box["tilt"]) else Basis()
        var basis: Basis = axis.scaled(box["size"])
        var entries: Array = groups[key]["transforms"]
        entries.append(Transform3D(basis,location))
    for key in ordered_keys:
        var group: Dictionary = groups[key]
        var transforms: Array = group["transforms"]
        var mesh := MultiMesh.new()
        mesh.transform_format = MultiMesh.TRANSFORM_3D
        mesh.mesh = unit_cube
        mesh.instance_count = transforms.size()
        for i in range(transforms.size()):
            mesh.set_instance_transform(i,transforms[i])
        var batch := MultiMeshInstance3D.new()
        batch.name = "StaticDecorBatch_%02d" % static_batches.size()
        batch.multimesh = mesh
        batch.material_override = group["material"]
        batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(batch)
        static_batches.append(batch)

func static_batch_instance_count() -> int:
    var total := 0
    for batch in static_batches:
        total += batch.multimesh.instance_count
    return total

func _center(z: float) -> float:
    var stage := get_parent().get_parent() as Node3D
    return stage.track_center_at(z) if is_instance_valid(stage) else 0.0

func _height(z: float) -> float:
    var stage := get_parent().get_parent() as Node3D
    return stage.height_at(z)

func _grade(z: float) -> float:
    var stage := get_parent().get_parent() as Node3D
    return stage.track_grade_at(z)

func _modular_bracing() -> void:
    # No extra geometry on the racing surface: all decoration is underneath / outside.
    for section in range(0,SEGMENTS,2):
        var z := 7.0 - section*LEN
        var y: float = _height(z)
        _decor_box("WalnutCrossBeam_%02d"%section,
            Vector3(_center(z),y-1.6,z),Vector3(15.7,0.30,0.43),_wood)
        for side in [-1.0,1.0]:
            _decor_box("AngledCornerSupport_%d_%02d"%[int(side),section],
                Vector3(side*7.38+_center(z),y-0.81,z),Vector3(0.19,1.6,0.36),_dark)
        # 5mm-like runners below the wood structure.
        _decor_box("UndersideGoldRivetRail_%02d"%section,
            Vector3(_center(z),y-1.36,z),Vector3(14.9,0.045,0.13),_gold)
    for section in range(2,SEGMENTS,3):
        var z := 8.0 - section*LEN
        var y: float = _height(z)
        # Side module numbers add navigational texture at a distance.
        var label := Label3D.new()
        label.name = "SectionMarker_%02d" % section
        label.text = "%02d  /  %02d" % [section+1,SEGMENTS]
        label.font_size = 48
        label.pixel_size = 0.010
        label.modulate = TRIMS[theme]
        label.outline_size = 5
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.position = Vector3(-7.84+_center(z),y+1.82,z)
        add_child(label)

func _flags_and_plates() -> void:
    # Six flags share the same two immutable mesh resources.
    var globe := SphereMesh.new()
    globe.radius = 0.115
    globe.height = 0.23
    globe.radial_segments = 12
    globe.rings = 5
    var cloth_plane := PlaneMesh.new()
    cloth_plane.size = Vector2(1.16,0.68)
    cloth_plane.subdivide_width = 12
    cloth_plane.subdivide_depth = 6
    for i in range(3):
        var z: float = 8.0 - float([4,9,14][i])*LEN
        var y: float = _height(z)
        for side in [-1.0,1.0]:
            var x: float = side*7.45+_center(z)
            _decor_box("FlagStaff",Vector3(x,y+2.82,z),
                Vector3(0.063,3.0,0.072),_dark)
            # The cooler/furnace tracks trade the six old single-draw
            # finials for three two-instance landmark batches.
            if theme == 0:
                var pin := MeshInstance3D.new()
                pin.mesh = globe
                pin.position = Vector3(x,y+4.38,z)
                pin.material_override = _gold
                pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                add_child(pin)
            var cloth := MeshInstance3D.new()
            cloth.name = "AnimatedSilkPennant_%d_%s" % [i, "L" if side < 0.0 else "R"]
            cloth.mesh = cloth_plane
            var mat := ShaderMaterial.new()
            mat.shader = FLAG_SHADER
            mat.set_shader_parameter("cloth_color",PALETTES[theme][(i+(0 if side>0 else 2))%4])
            mat.set_shader_parameter("trim_color",TRIMS[theme])
            mat.set_shader_parameter("biome",float(theme))
            mat.set_shader_parameter("wind_strength",[0.74,1.0,0.87][theme])
            mat.set_shader_parameter("phase_offset",float(i)*1.29+side*0.6)
            cloth.material_override = mat
            cloth.position = Vector3(x+side*0.61,y+3.73,z)
            cloth.rotation.x = -PI*0.5
            if side<0.0:
                cloth.rotation.y = PI
            cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(cloth)
            _flag_materials.append(mat)
    # Distinct lacquer plate on start and finish; keeps tracks readable from camera.
    for n in range(2):
        var z := 2.25 if n==0 else -195.1
        var y: float = _height(z)
        var color: Color = PALETTES[theme][0] if n==0 else TRIMS[theme]
        var plate := _material(color,0.31,0.20)
        _decor_box("RaceLogoPlate",Vector3(_center(z),y+2.95,z-0.03),
            Vector3(3.9,0.13,0.33),plate)

func _biome_stations(stage: Node3D) -> void:
    var metal := StandardMaterial3D.new()
    metal.vertex_color_use_as_albedo = true
    metal.vertex_color_is_srgb = true
    metal.roughness = 0.39 if theme == 1 else 0.52
    metal.metallic = 0.20 if theme == 1 else 0.40
    _station_finish = metal
    for station in range(STATION_Z.size()):
        var z: float = STATION_Z[station]
        var instance := MultiMesh.new()
        instance.transform_format = MultiMesh.TRANSFORM_3D
        instance.mesh = station_mesh(theme,station)
        instance.instance_count = 2
        for flank in range(2):
            var side := -1.0 if flank == 0 else 1.0
            var proposed := _center(z)+side*(9.63+float(station%2)*0.37)
            var x := TrackWorld.bridge_safe_prop_x(
                stage.shortcut_route,proposed,z,side,STATION_RADIUS)
            var facing := Basis(Vector3.UP,-side*0.26+float(station-1)*0.07)
            # Stretch only the height from each ground anchor. All the upper
            # silhouettes clear the verge in chase view without widening.
            facing = facing.scaled_local(Vector3(1,STATION_LIFT[theme-1][station],1))
            var pose := Transform3D(facing,Vector3(x,_height(z)-3.36,z))
            station_roots.append(pose)
            instance.set_instance_transform(flank,pose)
        var art := MultiMeshInstance3D.new()
        art.name = STATION_NAMES[theme-1][station]
        art.multimesh = instance
        art.material_override = metal
        art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(art)
        station_batches.append(art)

func set_station_quality(quality: int) -> void:
    for station in station_batches.size():
        var batch: MultiMeshInstance3D = station_batches[station]
        var mesh: ArrayMesh = _authored_station(theme,station) if quality > 0 else null
        var authored := mesh != null
        if not authored:
            mesh = station_mesh(theme,station)
        if batch.multimesh.mesh == mesh:
            continue
        batch.multimesh.mesh = mesh
        batch.material_override = _machine_finish(theme,station) if authored else _station_finish

static func _machine_finish(biome: int, station: int) -> ShaderMaterial:
    var key := biome*10+station
    if not _sculpted_materials.has(key):
        var paint := ShaderMaterial.new()
        paint.shader = MACHINE_FINISH
        paint.set_shader_parameter("accent",Color("#9fe8ff") if biome == 1 else Color("#ffb47b"))
        paint.set_shader_parameter("furnace",biome == 2)
        paint.set_shader_parameter("station",station)
        _sculpted_materials[key] = paint
    return _sculpted_materials[key]

static func _authored_station(biome: int, station: int) -> ArrayMesh:
    var key := biome*10+station
    if _sculpted_stations.has(key):
        return _sculpted_stations[key]
    var scene := load(STATION_PATHS[biome-1][station]) as PackedScene
    if scene == null:
        return null
    var shell := scene.instantiate()
    var model := shell as MeshInstance3D
    if model == null:
        var models := shell.find_children("*","MeshInstance3D",true,false)
        if models.size() == 1:
            model = models.front() as MeshInstance3D
    var art: ArrayMesh
    if model != null and model.mesh is ArrayMesh and model.mesh.get_surface_count() == 1:
        art = model.mesh
    shell.free()
    _sculpted_stations[key] = art
    return art

static func station_mesh(biome: int, station: int) -> ArrayMesh:
    var key := biome*10+station
    if _station_assets.has(key):
        return _station_assets[key]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ice := biome == 1
    var shell := Color("#315369") if ice else Color("#392c34")
    var mid := Color("#507f97") if ice else Color("#66515a")
    var trim := Color("#a4cbd9") if ice else Color("#c37c4b")
    var light := Color("#c1f3fc") if ice else Color("#ffb268")
    _station_box(surface,Vector3(2.62,0.27,1.66),Vector3(0,0.12,0),shell)
    _station_box(surface,Vector3(2.27,0.17,1.42),Vector3(0,0.30,0),trim.darkened(0.13))
    if ice:
        match station:
            0:
                # A mountain survey theodolite: distinct head, open tripod,
                # bronze-like nickel signal rings, no animation needed.
                for side in [-1.0,1.0]:
                    _station_beam(surface,Vector3(side*0.97,0.36,0.13),
                        Vector3(side*0.17,3.54,0.02),Vector2(0.24,0.34),mid)
                    _station_box(surface,Vector3(0.42,0.39,0.45),
                        Vector3(side*0.90,0.48,0.16),shell)
                _station_beam(surface,Vector3(0,0.40,-0.58),
                    Vector3(0,3.34,0.06),Vector2(0.30,0.30),shell)
                _station_box(surface,Vector3(0.29,1.55,0.34),Vector3(0,3.05,0),trim)
                _station_profile(surface,Vector3(0,4.23,0.14),Basis(Vector3.RIGHT,PI*0.5),
                    [Vector2(0,-0.38),Vector2(0.82,-0.38),Vector2(1.02,-0.15),
                     Vector2(1.00,0.24),Vector2(0.78,0.39),Vector2(0,0.39)],
                    [shell,mid,trim,mid,shell],10)
                _station_profile(surface,Vector3(0,4.23,0.57),Basis(Vector3.RIGHT,PI*0.5),
                    [Vector2(0,-0.07),Vector2(0.69,-0.07),Vector2(0.74,0.04),
                     Vector2(0.55,0.11),Vector2(0,0.11)],[trim,mid,trim,light],10)
                _station_box(surface,Vector3(0.17,1.04,0.048),Vector3(0,4.23,0.715),shell)
                _station_box(surface,Vector3(1.04,0.16,0.048),Vector3(0,4.23,0.714),shell)
            1:
                # Thick beveled transparent-looking crystal facets held
                # inside open triangular sampling jigs.
                _station_profile(surface,Vector3(0.04,0,0.04),Basis.IDENTITY,
                    [Vector2(0,0.30),Vector2(0.56,0.34),Vector2(0.73,2.50),
                     Vector2(0.58,4.38),Vector2(0.27,5.05),Vector2(0,5.79)],
                     [shell,mid,Color("#5aabd0"),trim,light],6,Vector2(0.13,0.0))
                _station_profile(surface,Vector3(-0.57,0,-0.12),Basis.IDENTITY,
                    [Vector2(0,0.36),Vector2(0.35,0.36),Vector2(0.37,2.13),
                     Vector2(0.20,3.45),Vector2(0,3.98)],[shell,mid,trim,light],5,
                    Vector2(-0.097,0.034))
                for side in [-1.0,1.0]:
                    _station_beam(surface,Vector3(side*1.03,0.38,0.57),
                        Vector3(side*0.38,3.65,0.52),Vector2(0.12,0.23),trim)
                    _station_beam(surface,Vector3(side*0.89,0.50,-0.46),
                        Vector3(side*0.38,3.65,0.38),Vector2(0.17,0.22),shell)
                _station_box(surface,Vector3(1.77,0.17,0.23),Vector3(0,1.57,0.58),trim)
            _:
                # Twin cooled cylinders under a service manifold and
                # triangular feet. Broad pale bands are readable far away.
                for side in [-1.0,1.0]:
                    _station_beam(surface,Vector3(side*1.02,0.36,0.37),
                        Vector3(side*0.47,1.66,0.29),Vector2(0.25,0.37),shell)
                    _station_profile(surface,Vector3(side*0.63,0,0),
                        Basis(Vector3.BACK,side*0.10),
                        [Vector2(0,0.54),Vector2(0.43,0.59),Vector2(0.53,0.92),
                         Vector2(0.52,3.91),Vector2(0.36,4.32),Vector2(0.17,4.55),
                         Vector2(0,4.55)],[shell,trim,mid,trim,light,shell],9)
                    for band in [1.32,2.04,2.77]:
                        _station_box(surface,Vector3(0.71,0.084,0.22),
                            Vector3(side*0.50,band,0.47),light)
                _station_box(surface,Vector3(1.63,0.19,0.34),Vector3(0,4.44,0.01),trim)
                _station_box(surface,Vector3(0.28,0.37,0.46),Vector3(0,4.57,0.01),mid)
    else:
        match station:
            0:
                # Suspended crucible and warm copper mouth.
                for side in [-1.0,1.0]:
                    _station_beam(surface,Vector3(side*1.09,0.34,0.26),
                        Vector3(side*0.77,4.38,-0.11),Vector2(0.27,0.36),mid)
                    _station_beam(surface,Vector3(side*0.76,3.66,-0.11),
                        Vector3(side*0.48,4.75,-0.05),Vector2(0.21,0.43),trim)
                _station_box(surface,Vector3(1.72,0.24,0.42),Vector3(0,4.72,-0.05),trim)
                _station_profile(surface,Vector3(0,0,-0.02),Basis.IDENTITY,
                    [Vector2(0,1.66),Vector2(0.43,1.73),Vector2(0.89,2.24),
                     Vector2(1.07,3.36),Vector2(1.04,3.54),Vector2(0.82,3.54),
                     Vector2(0.72,3.14),Vector2(0,3.14)],
                    [shell,mid,shell,trim,light,trim,mid],12)
                _station_box(surface,Vector3(0.96,0.15,0.27),Vector3(0,2.65,0.91),trim)
            1:
                # A boxy quench radiator framed by a return-pipe arch.
                _station_box(surface,Vector3(1.51,2.47,0.77),Vector3(0,1.92,-0.021),mid)
                _station_box(surface,Vector3(1.40,1.90,0.112),Vector3(0,1.94,0.40),shell)
                for side in [-1.0,1.0]:
                    _station_beam(surface,Vector3(side*1.09,0.39,0.07),
                        Vector3(side*1.07,3.99,0.07),Vector2(0.24,0.37),trim)
                    _station_beam(surface,Vector3(side*1.07,3.99,0.07),
                        Vector3(side*0.60,4.59,0.07),Vector2(0.23,0.34),trim)
                _station_box(surface,Vector3(1.24,0.22,0.35),Vector3(0,4.59,0.07),trim)
                for louver in range(5):
                    _station_box(surface,Vector3(1.14,0.092,0.23),
                        Vector3(0,1.22+float(louver)*0.34,0.50),light.darkened(0.14))
            _:
                # Unequal tall exhaust towers with flanged lips and
                # permanently dark open interiors.
                for side in [-1.0,1.0]:
                    var top := 5.53 if side > 0 else 4.32
                    _station_profile(surface,Vector3(side*0.64,0,0),Basis.IDENTITY,
                        [Vector2(0,0.39),Vector2(0.55,0.39),Vector2(0.52,0.71),
                         Vector2(0.34,top-0.64),Vector2(0.48,top-0.56),
                         Vector2(0.47,top-0.35),Vector2(0.43,top),
                         Vector2(0.29,top),Vector2(0.28,top-0.33),Vector2(0,top-0.33)],
                         [shell,trim,mid,trim,light,shell,trim,shell,Color("#1a1519")],10)
                _station_box(surface,Vector3(1.56,0.30,0.42),Vector3(0,2.45,0.28),trim)
                _station_box(surface,Vector3(1.24,0.11,0.31),Vector3(0,2.47,0.51),shell)
    surface.index()
    var asset := surface.commit()
    _station_assets[key] = asset
    return asset

static func _station_beam(surface: SurfaceTool, at: Vector3, end: Vector3,
        cross_section: Vector2, color: Color) -> void:
    var vertical := (end-at).normalized()
    var horizontal := vertical.cross(Vector3.BACK).normalized()
    var depth := horizontal.cross(vertical).normalized()
    _station_box(surface,Vector3(cross_section.x,at.distance_to(end),cross_section.y),
        (at+end)*0.5,color,Basis(horizontal,vertical,depth))

static func _station_box(surface: SurfaceTool, size: Vector3,
        at: Vector3, color: Color, frame := Basis.IDENTITY) -> void:
    var x := frame.x*size.x*0.5
    var y := frame.y*size.y*0.5
    var z := frame.z*size.z*0.5
    var lower := [at-x-y-z,at+x-y-z,at+x-y+z,at-x-y+z]
    var upper := [at-x+y-z,at+x+y-z,at+x+y+z,at-x+y+z]
    for i in range(4):
        var next := (i+1)%4
        var tint := color.darkened(0.07 if i%2 == 0 else 0.17)
        _station_face(surface,lower[i],lower[next],upper[next],tint)
        _station_face(surface,lower[i],upper[next],upper[i],tint)
    _station_face(surface,upper[0],upper[1],upper[2],color.lightened(0.07))
    _station_face(surface,upper[0],upper[2],upper[3],color.lightened(0.07))
    _station_face(surface,lower[0],lower[3],lower[2],color.darkened(0.21))
    _station_face(surface,lower[0],lower[2],lower[1],color.darkened(0.21))

static func _station_profile(surface: SurfaceTool, origin: Vector3,
        basis: Basis, rings: Array, colors: Array, sides: int,
        lean := Vector2.ZERO) -> void:
    for ring in range(rings.size()-1):
        for slot in range(sides):
            var angle := TAU*float(slot)/float(sides)
            var next := TAU*float(slot+1)/float(sides)
            var a := origin+basis*_station_profile_point(rings[ring],angle,lean)
            var b := origin+basis*_station_profile_point(rings[ring],next,lean)
            var c := origin+basis*_station_profile_point(rings[ring+1],next,lean)
            var d := origin+basis*_station_profile_point(rings[ring+1],angle,lean)
            var ink: Color = colors[ring]
            var tint := ink.darkened(0.16*(0.5+0.5*sin(angle+0.4)))
            _station_face(surface,a,b,c,tint)
            _station_face(surface,a,c,d,tint)

static func _station_profile_point(ring: Vector2, angle: float, lean: Vector2) -> Vector3:
    return Vector3(cos(angle)*ring.x+lean.x*ring.y,ring.y,
        sin(angle)*ring.x+lean.y*ring.y)

static func _station_face(surface: SurfaceTool, a: Vector3,
        b: Vector3, c: Vector3, color: Color) -> void:
    var normal := (c-a).cross(b-a)
    if normal.length_squared() < 0.00000001:
        return
    normal = normal.normalized()
    for point in [a,b,c]:
        surface.set_color(color)
        surface.set_normal(normal)
        surface.add_vertex(point)
