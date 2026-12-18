extends Node3D
## Three lightweight track worlds. Decoration never owns collisions or alters lap physics.
## MultiMesh keeps the Android draw-call budget bounded across 18 track sections.
const Bridge = preload("res://scripts/shortcut_route.gd")
const THEMES := ["WOODLAND WORKSHOP", "GLACIER PASS", "EMBER FORGE"]
const THEME_FOG := [Color("#333c39"),Color("#142c42"),Color("#39201c")]
const THEME_SKY := [Color("#202923"),Color("#12283f"),Color("#2f1b1b")]
const THEME_SUN := [Color("#ffe4b8"),Color("#c9ecff"),Color("#ffae78")]
const THEME_TINT := [Color("#6fa38b"),Color("#81cbe5"),Color("#ce7560")]
const SEGMENTS := 18
const LEN := 12.0
const SLOPE := 0.085
# Three original silhouettes with near/mid/far depth. World dressing is
# 100% static and NON-COLLIDING, even along the elevated shortcut.
const RIDGE_STATIONS := [1,4,7,10,13,16]
## Blender-authored near-track silhouettes (tools/blender_hero_models.py,
## baked by tools/bake_authored_heroes.gd). The 36-instance spire and accent
## batches use these when present; the original primitives stay as fallback.
const AUTHORED_SPIRES := [
    "res://assets/models/spire_woodworks.res",
    "res://assets/models/spire_glacier.res",
    "res://assets/models/spire_forge.res"
]
const AUTHORED_ACCENTS := [
    "res://assets/models/shrub_woodworks.res",
    "res://assets/models/shrub_glacier.res",
    "res://assets/models/crown_forge.res"
]
const FAR_SHOULDER := 28.0
const NEAR_SHOULDER := 17.8
const GLOW_SHOULDER := 19.5
var depth_ridges: MultiMeshInstance3D
var near_forms: MultiMeshInstance3D
var accent_lights: MultiMeshInstance3D
var course_beacons: MultiMeshInstance3D
var signature_landmarks: MultiMeshInstance3D
var landmark_positions: Array[Vector3] = []
var distant_positions: Array[Vector3] = []
var near_positions: Array[Vector3] = []
var glow_positions: Array[Vector3] = []
var visual_quality := 1
static var _skyline_meshes: Dictionary = {}
static var _foreground_meshes: Dictionary = {}

static func apply_atmosphere(env: Environment, sun: DirectionalLight3D, track: int) -> void:
    if not is_instance_valid(env):
        return
    var theme: int = clampi(track,0,2)
    env.background_color = THEME_SKY[theme]
    env.fog_light_color = THEME_FOG[theme]
    # Separate cool ambient fill from the direct key light: using the sun
    # tint for both flattens metallic obstacles and loses track readability.
    env.ambient_light_color = [Color("#c5d9cc"),
        Color("#b6d7ec"),Color("#d8b9a9")][theme]
    env.ambient_light_energy = [0.48,0.53,0.49][theme]
    if is_instance_valid(sun):
        sun.light_color = THEME_SUN[theme]
        sun.light_energy = [1.10,1.18,1.23][theme]

func setup(track: int, stage: Node3D) -> void:
    var theme := clampi(track,0,2)
    name = "World_%s" % THEMES[theme].replace(" ","_")
    var base := StandardMaterial3D.new()
    base.albedo_color = [Color("#315544"),Color("#6098b4"),Color("#272d35")][theme]
    base.roughness = 0.75
    var accent := StandardMaterial3D.new()
    accent.albedo_color = [Color("#81b68b"),Color("#9de9fb"),Color("#f18d4b")][theme]
    accent.roughness = [0.64,0.26,0.43][theme]
    accent.metallic = [0.0,0.08,0.58][theme]
    accent.emission_enabled = theme > 0
    accent.emission = accent.albedo_color
    accent.emission_energy_multiplier = 0.55 if theme > 0 else 0.0
    var slope_mesh := SphereMesh.new()
    slope_mesh.radius = 1.0
    slope_mesh.height = 2.0
    slope_mesh.radial_segments = 12
    slope_mesh.rings = 6
    slope_mesh.material = base
    var pillar_mesh := CylinderMesh.new()
    pillar_mesh.top_radius = 0.0 if theme < 2 else 0.38
    pillar_mesh.bottom_radius = 0.82
    pillar_mesh.height = 3.8
    pillar_mesh.radial_segments = 5 if theme == 1 else (7 if theme == 2 else 9)
    pillar_mesh.material = accent
    var secondary := CylinderMesh.new()
    secondary.top_radius = 0.0 if theme != 2 else 0.32
    secondary.bottom_radius = 0.45
    secondary.height = 2.2
    secondary.radial_segments = 5 if theme == 1 else 7
    secondary.material = base if theme == 0 else accent
    var spire_authored := _authored_silhouette(AUTHORED_SPIRES[theme])
    var accent_authored := _authored_silhouette(AUTHORED_ACCENTS[theme])
    var bases: Array[Transform3D] = []
    var spires: Array[Transform3D] = []
    var tops: Array[Transform3D] = []
    for section in range(SEGMENTS):
        var z := 8.0 - float(section)*LEN
        for side in [-1.0,1.0]:
            var jitter := sin(float(section)*2.83+side)*1.4
            var x: float = float(side)*(11.0 + float(section%3)*0.65) + stage.track_center_at(z)
            var floor_y: float = stage.height_at(z)
            var bank_basis := Basis().scaled(Vector3(3.7,1.6+0.3*(section%3),4.3))
            # The entire terrain footprint must clear the elevated road,
            # not only its center point. The largest horizontal radius is 4.3m.
            var bank_x := bridge_safe_prop_x(stage.shortcut_route,x,z,side,4.3)
            bases.append(Transform3D(bank_basis,Vector3(bank_x,floor_y-1.7,z)))
            var high := 0.78+float(section%4)*0.11
            var spire_z := z-2.0
            var spire_x := bridge_safe_prop_x(stage.shortcut_route,x+side*0.5+jitter,
                spire_z,side,pillar_mesh.bottom_radius*high)
            var spire_floor: float = stage.height_at(spire_z)
            spires.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.4).scaled(Vector3(high,high,high)),
                Vector3(spire_x,spire_floor+0.25+1.9*high,spire_z)))
            if theme == 0:
                # Evergreen canopy above short trunk, preserving the race sightline.
                # The authored understory shrub uses a fuller footprint (still
                # inside the 0.82 m bridge clearance of the tall spire).
                var canopy_scale := Vector3(0.55,1.0,0.55)
                if accent_authored != null:
                    canopy_scale = Vector3(0.95,0.90,0.95)
                tops.append(Transform3D(Basis().scaled(canopy_scale),
                    Vector3(spire_x,spire_floor+0.3,spire_z)))
            elif theme == 1:
                var crystal_z := z+2.8
                var crystal_x := bridge_safe_prop_x(stage.shortcut_route,x+side*2.0,crystal_z,side,0.25)
                tops.append(Transform3D(Basis(Vector3.UP,1.0).scaled(Vector3(0.53,0.8,0.53)),
                    Vector3(crystal_x,stage.height_at(crystal_z)+0.9,crystal_z)))
            else:
                tops.append(Transform3D(Basis().scaled(Vector3(0.8,0.42,0.8)),
                    Vector3(spire_x,spire_floor+4.1,spire_z)))
    _batch("RollingSideTerrain",slope_mesh,bases)
    var spire_batch := _batch("SignatureWorldSpires",
        spire_authored if spire_authored != null else pillar_mesh,spires)
    var accent_batch := _batch("WorldAccentForms",
        accent_authored if accent_authored != null else secondary,tops)
    if spire_authored != null or accent_authored != null:
        # Authored vertex paint needs one shared opaque material per biome;
        # a soft emission keeps the glacier/forge silhouette glow without
        # flattening the painted shading.
        var painted := StandardMaterial3D.new()
        painted.albedo_color = Color.WHITE
        painted.vertex_color_use_as_albedo = true
        painted.vertex_color_is_srgb = true
        painted.roughness = [0.72,0.30,0.50][theme]
        painted.metallic = [0.0,0.10,0.42][theme]
        if theme > 0:
            painted.emission_enabled = true
            painted.emission = accent.albedo_color
            painted.emission_energy_multiplier = 0.22
        if spire_authored != null:
            spire_batch.material_override = painted
        if accent_authored != null:
            accent_batch.material_override = painted
    _landscape_depth(theme,stage)
    _signature_landmarks(theme,stage)
    _course_beacons(theme,stage)
    set_quality(stage.graphics_quality)

static func _authored_silhouette(path: String) -> ArrayMesh:
    if not ResourceLoader.exists(path):
        return null
    var res: Resource = load(path)
    if res is ArrayMesh:
        var mesh := res as ArrayMesh
        if mesh.get_surface_count() == 1:
            var arrays: Array = mesh.surface_get_arrays(0)
            var valid: bool = arrays[Mesh.ARRAY_VERTEX] != null and arrays[Mesh.ARRAY_NORMAL] != null and arrays[Mesh.ARRAY_COLOR] != null
            if valid:
                return mesh
    return null

static func bridge_safe_prop_x(route: Node3D, x: float, z: float, side: float, radius: float) -> float:
    if side != route.side or z-radius > Bridge.ENTRY_Z or z+radius < Bridge.EXIT_Z:
        return x
    # Measure across the prop footprint so decorations clear the curving
    # guard rail and leave a margin in the chase view.
    var edge := side*x
    for sample_z in [z-radius,z,z+radius]:
        var deck: Vector3 = route.point_at(sample_z)
        edge = maxf(edge,side*deck.x+Bridge.WIDTH*0.5+radius+0.78)
    return side*edge

func _landscape_depth(theme: int, stage: Node3D) -> void:
    # Avoid a flat 2D skybox: 12 large geological silhouettes create real
    # camera parallax, 36 biome-specific props create a middle distance and
    # 36 tiny lit accents outline the world without realtime light sources.
    # Every position remains 5m+ outside the furthest bypass guard rail.
    var far_color := StandardMaterial3D.new()
    far_color.albedo_color = [
        Color("#244333"),Color("#426e82"),Color("#302e36")][theme]
    far_color.roughness = [0.96,0.44,0.78][theme]
    far_color.metallic = [0.0,0.12,0.24][theme]
    var far_mesh: Mesh
    if theme == 1:
        var ice_peak := CylinderMesh.new()
        ice_peak.top_radius = 0.0
        ice_peak.bottom_radius = 1.0
        ice_peak.height = 2.0
        ice_peak.radial_segments = 5
        far_mesh = ice_peak
    elif theme == 2:
        var forge_tower := BoxMesh.new()
        forge_tower.size = Vector3.ONE
        far_mesh = forge_tower
    else:
        var hills := SphereMesh.new()
        hills.radius = 1.0
        hills.height = 2.0
        hills.radial_segments = 12
        hills.rings = 6
        far_mesh = hills
    var far_transforms: Array[Transform3D] = []
    var variation: int = posmod(int(stage.built_variation),3)
    for section in RIDGE_STATIONS:
        for side in [-1.0,1.0]:
            var z: float = 8.0-float(section)*LEN+float(variation-1)*3.3
            var x: float = stage.track_center_at(z)+side*(
                FAR_SHOULDER+float(section%3)*2.3)
            var ground: float = stage.height_at(z)
            var height: float = [6.9,11.5,9.6][theme]+float(section%4)*1.15
            var location := Vector3(x,ground+height*0.28-2.6,z)
            distant_positions.append(location)
            var dimensions := Vector3(
                [7.6,3.9,4.6][theme],height*0.53,
                [9.3,4.8,6.7][theme])
            far_transforms.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.37).scaled(dimensions),
                location))
    depth_ridges = _batch("BiomesDepthLandscape_12",far_mesh,
        far_transforms)
    depth_ridges.material_override = far_color

    var prop_mesh := foreground_mesh(theme)
    var prop_material := StandardMaterial3D.new()
    prop_material.albedo_color = Color.WHITE
    prop_material.vertex_color_is_srgb = true
    prop_material.metallic = [0.0,0.17,0.69][theme]
    prop_material.roughness = [0.82,0.24,0.43][theme]
    # Individual variation in the existing instanced props avoids identical
    # repeated silhouettes without extra geometry or draw calls.
    prop_material.vertex_color_use_as_albedo = true
    var near_transforms: Array[Transform3D] = []
    for section in range(SEGMENTS):
        var z: float = 8.0-float(section)*LEN+float(variation-1)*1.8
        for side in [-1.0,1.0]:
            var x: float = stage.track_center_at(z)+side*(
                NEAR_SHOULDER+float((section+variation)%4)*0.84)
            var ground: float = stage.height_at(z)
            var y: float = ground+[1.65,2.15,1.98][theme]
            # Reserve the complete footprint, including the authored
            # branch/shard silhouettes, under every nonuniform scale.
            x = bridge_safe_prop_x(stage.shortcut_route,x,z,side,1.40)
            var place := Vector3(x,y,z)
            near_positions.append(place)
            near_transforms.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.29+side*0.30).scaled(
                    Vector3(0.72+float(section%3)*0.18,
                        0.82+float(section%4)*0.16,0.75)),
                place))
    near_forms = _batch("BiomeSpecificForeground_36",prop_mesh,
        near_transforms)
    near_forms.material_override = prop_material
    for index in range(near_transforms.size()):
        var variation_tint: float = 0.5+0.5*sin(
            float(index)*2.39996+float(theme)*1.31)
        var shade: Color = [Color("#bfd4b5"),Color("#c1def2"),
            Color("#e2c0a7")][theme]
        near_forms.multimesh.set_instance_color(index,
            shade.lerp(Color.WHITE,variation_tint))

    var accent := BoxMesh.new()
    accent.size = Vector3.ONE
    var glass := StandardMaterial3D.new()
    glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    glass.albedo_color = [Color("#f2d09e"),
        Color("#a6eaff"),Color("#ffab5c")][theme]
    glass.emission_enabled = true
    glass.emission = glass.albedo_color
    glass.emission_energy_multiplier = [0.30,0.58,1.02][theme]
    var glow_transforms: Array[Transform3D] = []
    for section in range(SEGMENTS):
        var z: float = 8.0-float(section)*LEN+float(variation-1)*1.8
        for side in [-1.0,1.0]:
            var x: float = stage.track_center_at(z)+side*(
                GLOW_SHOULDER+float(section%3)*0.85)
            var y: float = stage.height_at(z)+[2.9,3.8,3.3][theme]
            var place := Vector3(x,y,z)
            glow_positions.append(place)
            var dimensions := Vector3(
                [0.23,0.22,0.47][theme],
                [0.11,0.31,0.27][theme],0.17)
            glow_transforms.append(Transform3D(Basis().scaled(
                dimensions),place))
    accent_lights = _batch("BiomeAccentGlints_36",accent,glow_transforms)
    accent_lights.material_override = glass

# Profiles are in the original normalized landmark envelope: radius <= 1,
# height -0.5..0.5. Build each biome once, with flat facets and vertex paint.
# The resulting ArrayMesh has one surface and replaces the old cylinder
# inside the same MultiMesh, preserving the existing eight world batches.
static func _skyline_triangle(surface: SurfaceTool, a: Vector3, b: Vector3,
        c: Vector3, paint: Color) -> void:
    var normal := (c-a).cross(b-a)
    if normal.length_squared() < 0.00000001:
        return
    normal = normal.normalized()
    for vertex in [a,b,c]:
        surface.set_color(paint)
        surface.set_normal(normal)
        surface.add_vertex(vertex)

static func _skyline_point(profile: Vector2, angle: float, offset: Vector3,
        lean: Vector2) -> Vector3:
    return offset+Vector3(cos(angle)*profile.x+lean.x*profile.y,
        profile.y,sin(angle)*profile.x+lean.y*profile.y)

static func _skyline_profile(surface: SurfaceTool, rings: PackedVector2Array,
        colors: PackedColorArray, sides: int, offset := Vector3.ZERO,
        lean := Vector2.ZERO, rotation := 0.0) -> void:
    for band in range(rings.size()-1):
        for side in range(sides):
            var angle := rotation+TAU*float(side)/float(sides)
            var next_angle := rotation+TAU*float(side+1)/float(sides)
            var a := _skyline_point(rings[band],angle,offset,lean)
            var b := _skyline_point(rings[band],next_angle,offset,lean)
            var c := _skyline_point(rings[band+1],next_angle,offset,lean)
            var d := _skyline_point(rings[band+1],angle,offset,lean)
            var shade := 0.88+0.12*(0.5+0.5*cos(angle+0.6))
            var color := colors[band]
            var paint := Color(color.r*shade,color.g*shade,color.b*shade)
            _skyline_triangle(surface,a,b,c,paint)
            _skyline_triangle(surface,a,c,d,paint)

static func skyline_mesh(theme: int) -> ArrayMesh:
    if _skyline_meshes.has(theme):
        return _skyline_meshes[theme]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match theme:
        0:
            # Carved timber trunk with three overlapping evergreen tiers.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.5),Vector2(0.20,-0.5),Vector2(0.13,0.10),
                Vector2(0,0.10)]),PackedColorArray([
                Color("#5e422c"),Color("#8c6844"),Color("#6c4e35")]),7)
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.24),Vector2(0.88,-0.24),Vector2(0.12,0.14),
                Vector2(0.68,0.04),Vector2(0.08,0.36),
                Vector2(0.43,0.25),Vector2(0,0.5)]),PackedColorArray([
                Color("#294b39"),Color("#497b53"),Color("#31593e"),
                Color("#61956a"),Color("#3a6c49"),Color("#90bd83")]),7)
        1:
            # Large faceted crystal and two asymmetric satellite shards.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.5),Vector2(0.43,-0.5),Vector2(0.52,0.10),
                Vector2(0.31,0.36),Vector2(0,0.5)]),PackedColorArray([
                Color("#396e8a"),Color("#639fbd"),Color("#b1e6f4"),
                Color("#e2f9fa")]),5,Vector3.ZERO,Vector2(0.10,0.02),0.2)
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.5),Vector2(0.30,-0.5),Vector2(0.29,-0.04),
                Vector2(0,0.21)]),PackedColorArray([
                Color("#396c91"),Color("#7ab9d4"),Color("#b5f1fb")]),5,
                Vector3(-0.49,0,0.06),Vector2(-0.16,0.05),0.7)
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.5),Vector2(0.27,-0.5),Vector2(0.29,-0.15),
                Vector2(0,0.13)]),PackedColorArray([
                Color("#315b82"),Color("#549ab5"),Color("#a9e9f4")]),5,
                Vector3(0.48,0,-0.18),Vector2(0.12,-0.10),0.4)
        _:
            # Riveted foundry chimney silhouette: heavy plinth, taper,
            # copper hot collar, dark rim and a recessed black vent mouth.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.5),Vector2(0.81,-0.5),Vector2(0.81,-0.37),
                Vector2(0.60,-0.30),Vector2(0.48,0.14),
                Vector2(0.60,0.17),Vector2(0.60,0.23),
                Vector2(0.47,0.26),Vector2(0.47,0.39),
                Vector2(0.65,0.40),Vector2(0.65,0.5),
                Vector2(0.45,0.5),Vector2(0.39,0.39),Vector2(0,0.39)]),
                PackedColorArray([
                Color("#242d35"),Color("#424952"),Color("#69717a"),
                Color("#414a53"),Color("#9a5c3d"),Color("#f4a35a"),
                Color("#8d543c"),Color("#505a63"),Color("#a37857"),
                Color("#626970"),Color("#32363d"),Color("#272a30"),
                Color("#1b2025")]),8)
    var mesh := surface.commit()
    _skyline_meshes[theme] = mesh
    return mesh

# Replace the original 36 mid-distance cones with authored silhouettes.
# Each profile is contained within the old cylindrical envelope and
# shares one opaque, vertex-painted surface across its entire biome.
static func foreground_mesh(theme: int) -> ArrayMesh:
    theme = clampi(theme,0,2)
    if _foreground_meshes.has(theme):
        return _foreground_meshes[theme]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match theme:
        0:
            # Exposed roots, bark trunk and overlapping evergreen boughs.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-1.9),Vector2(0.40,-1.9),Vector2(0.25,-1.58),
                Vector2(0.18,0.95),Vector2(0,0.95)]),
                PackedColorArray([Color("#64432b"),Color("#906b44"),
                    Color("#775335"),Color("#53382a")]),8)
            for tier in range(3):
                var bottom := -1.02+float(tier)*0.84
                var width: float = [1.12,0.85,0.59][tier]
                _skyline_profile(surface,PackedVector2Array([
                    Vector2(0,bottom),Vector2(width,bottom),
                    Vector2(width*0.77,bottom+0.25),Vector2(0,bottom+1.24)]),
                    PackedColorArray([Color("#254534"),Color("#3e6c46"),
                        Color("#7d9d59")]),8,Vector3.ZERO,Vector2.ZERO,float(tier)*0.39)
        1:
            # Mineral pedestal, tall faceted ice shaft, asymmetric satellites.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-2.6),Vector2(0.85,-2.6),Vector2(0.72,-2.24),
                Vector2(0,-2.24)]),PackedColorArray([
                    Color("#254c6a"),Color("#537d9d"),Color("#92c9e2")]),6)
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-2.24),Vector2(0.47,-2.24),Vector2(0.58,0.55),
                Vector2(0.43,1.52),Vector2(0,2.6)]),PackedColorArray([
                    Color("#497c9d"),Color("#78b4ce"),Color("#b1e6f4"),
                    Color("#e0faff")]),6,Vector3.ZERO,Vector2(0.05,0.0),0.25)
            for side in [-1.0,1.0]:
                _skyline_profile(surface,PackedVector2Array([
                    Vector2(0,-2.24),Vector2(0.22,-2.24),
                    Vector2(0.25,-0.65),Vector2(0,0.35)]),
                    PackedColorArray([Color("#457696"),Color("#70c1df"),
                        Color("#c4eff8")]),5,Vector3(side*0.43,0,0.07),
                    Vector2(side*0.04,0.0),side*0.4)
        _:
            # Foundry cooling stack with ribbed iron, copper bands and a
            # visibly recessed exhaust mouth, rather than a solid cylinder.
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-2.55),Vector2(0.91,-2.55),Vector2(0.91,-2.25),
                Vector2(0.72,-2.10),Vector2(0.62,-0.45),Vector2(0.78,-0.39),
                Vector2(0.78,-0.18),Vector2(0.59,-0.12),Vector2(0.54,1.38),
                Vector2(0.77,1.45),Vector2(0.77,1.68),Vector2(0.63,1.75),
                Vector2(0.70,2.30),Vector2(0.70,2.55),Vector2(0.42,2.55),
                Vector2(0.38,2.15),Vector2(0,2.15)]),PackedColorArray([
                    Color("#202b33"),Color("#515d65"),Color("#8a7061"),
                    Color("#414951"),Color("#ae6e45"),Color("#eeb16f"),
                    Color("#805033"),Color("#505b64"),Color("#a86644"),
                    Color("#f0ad6b"),Color("#784a35"),Color("#424b56"),
                    Color("#859099"),Color("#575e66"),Color("#20252d"),
                    Color("#171c22")]),10)
    var mesh := surface.commit()
    _foreground_meshes[theme] = mesh
    return mesh

func _signature_landmarks(theme: int, stage: Node3D) -> void:
    # Same instance count, placement and quality gates; richer geometry.
    var mesh := skyline_mesh(theme)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color.WHITE
    material.vertex_color_use_as_albedo = true
    material.vertex_color_is_srgb = true
    material.roughness = [0.83,0.38,0.58][theme]
    material.metallic = [0.0,0.12,0.43][theme]
    var instances: Array[Transform3D] = []
    var variation: int = posmod(int(stage.built_variation),3)
    for station in RIDGE_STATIONS:
        var z: float = 8.0-float(station)*LEN
        for side in [-1.0,1.0]:
            var offset: float = 24.0+float(station%3)*2.1
            var x: float = stage.track_center_at(z)+side*offset
            var floor: float = stage.height_at(z)
            var height: float = [7.0,10.5,8.7][theme]+float(
                (station+variation)%3)*1.4
            var place := Vector3(x,floor+height*0.5-1.0,z)
            landmark_positions.append(place)
            instances.append(Transform3D(
                Basis(Vector3.UP,float(station)*0.41+side*0.2).scaled(
                    Vector3([2.8,2.5,3.1][theme],height,
                        [2.8,2.5,3.1][theme])),place))
    signature_landmarks = _batch("OriginalBiomeLandmarks_12",mesh,instances)
    signature_landmarks.material_override = material

# Low-profile, non-colliding edge references improve speed perception and
# route readability without obscuring actual gates or marble trajectories.
# One GPU batch covers both sides of the course; no dynamic lights.
func _course_beacons(theme: int, stage: Node3D) -> void:
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.20,0.42,0.55)
    var paint := StandardMaterial3D.new()
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.albedo_color = [Color("#e6cf92"),Color("#a4ecff"),
        Color("#ffb274")][theme]
    paint.emission_enabled = true
    paint.emission = paint.albedo_color
    paint.emission_energy_multiplier = 0.36
    # Beacons alternate in brightness to create a stable optical rhythm
    # as the camera advances, without animation or extra lights.
    paint.vertex_color_use_as_albedo = true
    var transforms: Array[Transform3D] = []
    for section in range(SEGMENTS):
        var z: float = 8.0-float(section)*LEN-3.0
        var y: float = stage.height_at(z)+0.32
        for side in [-1.0,1.0]:
            var x: float = stage.track_center_at(z)+side*9.4
            # Keep low-profile markers clear of the actual shortcut rails.
            x = bridge_safe_prop_x(stage.shortcut_route,x,z,side,0.30)
            # Taller every third marker establishes a clear distance
            # cadence without a separate mesh or per-frame updates.
            var marker_height: float = 1.45 if section % 3 == 0 else 1.0
            var marker_basis := Basis().scaled(Vector3(1.0,marker_height,1.0))
            transforms.append(Transform3D(marker_basis,Vector3(x,
                y+0.21*(marker_height-1.0),z)))
    course_beacons = _batch("TracksideSpeedReferences_36",mesh,transforms)
    course_beacons.material_override = paint
    for index in range(transforms.size()):
        var section_index: int = index / 2
        var strength: float = 1.0 if section_index % 3 == 0 else 0.66
        course_beacons.multimesh.set_instance_color(index,Color(
            strength,strength,strength,1.0))

func set_quality(quality: int) -> void:
    visual_quality = clampi(quality,0,2)
    # Physical route and original primary silhouettes stay on all tiers.
    # On a slow Android phone, discard the small distant glints first.
    if is_instance_valid(depth_ridges):
        depth_ridges.visible = visual_quality >= 1
    if is_instance_valid(near_forms):
        near_forms.visible = true
    if is_instance_valid(accent_lights):
        accent_lights.visible = visual_quality >= 2
    if is_instance_valid(course_beacons):
        course_beacons.visible = visual_quality >= 1
    if is_instance_valid(signature_landmarks):
        signature_landmarks.visible = visual_quality >= 1

func _batch(label: String, mesh: Mesh, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.use_colors = label == "BiomeSpecificForeground_36" or (
        label == "TracksideSpeedReferences_36")
    instances.mesh = mesh
    instances.instance_count = transforms.size()
    for i in range(transforms.size()):
        instances.set_instance_transform(i,transforms[i])
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = instances
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node
