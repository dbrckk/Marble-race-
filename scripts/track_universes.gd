extends Node3D
## Three lightweight track worlds. Decoration never owns collisions or alters lap physics.
## MultiMesh keeps the Android draw-call budget bounded across 18 track sections.
const Bridge = preload("res://scripts/shortcut_route.gd")
const CORNER_FURNITURE = preload("res://shaders/corner_furniture.gdshader")
const SCENIC_PAINT = preload("res://shaders/sector_paint.gdshader")
const SCENIC_MODELS := [
    "res://assets/models/vignettes/vignette_woodworks.glb",
    "res://assets/models/vignettes/vignette_glacier.glb",
    "res://assets/models/vignettes/vignette_forge.glb",
]
const SCENIC_Z := -71.50
const SCENIC_X := 11.85
const SCENIC_CLEAR_SPAN := 10.4
const SCENIC_SEAT := 3.36
var scenic: MultiMeshInstance3D
var woodworks_water_material: ShaderMaterial
var forge_molten_material: ShaderMaterial
var scenic_pose := Transform3D.IDENTITY
var scenic_side := 0.0
var scenic_cleared: Dictionary = {}
static var _scenic_meshes: Dictionary = {}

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
const FAR_SHOULDER := 28.0
# Visible inside the opaque showroom; bypass clearance takes precedence.
const NEAR_SHOULDER := 13.35
const GLOW_SHOULDER := 19.5
var depth_ridges: MultiMeshInstance3D
var near_forms: MultiMeshInstance3D
var _foreground_stage: Node3D
var _foreground_poses: Array[Transform3D] = []
var _foreground_ink: PackedColorArray = []
var _foreground_corners: Array[AABB] = []
var _foreground_mask := -1
var _foreground_limit := 0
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
static var _palisade_meshes: Dictionary = {}
var near_biome := 0
static var _shoulder_meshes: Dictionary = {}
static var _beacon_meshes: Dictionary = {}
var beacon_directions: PackedInt32Array = []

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
    # Open a calm window away from the raised bypass and the active lane.
    # No need to reserve or relocate anything if this import is unavailable.
    var scene := _scenic_mesh(theme)
    if scene != null:
        scenic_side = -float(stage.shortcut_route.side)
        var at := SCENIC_Z+0.38*float(int(stage.built_variation)-1)
        var seat := Vector3(scenic_side*SCENIC_X,stage.height_at(at)-SCENIC_SEAT,at)
        # Turn the ice face and the furnace pour toward the chase view.
        var yaw := 0.21 if theme == 0 else 0.52
        scenic_pose = Transform3D(Basis(Vector3.UP,-scenic_side*yaw),seat)
    var bank := shoulder_mesh(theme,0)
    var pillar := shoulder_mesh(theme,1)
    var secondary := shoulder_mesh(theme,2)
    var bases: Array[Transform3D] = []
    var spires: Array[Transform3D] = []
    var tops: Array[Transform3D] = []
    for section in range(SEGMENTS):
        var z := 8.0 - float(section)*LEN
        for side in [-1.0,1.0]:
            var jitter := sin(float(section)*2.83+side)*1.4
            var x: float = float(side)*(11.0 + float(section%3)*0.65) + stage.track_center_at(z)
            var floor_y: float = stage.height_at(z)
            var yaw := cos(float(section)*2.77+side)*0.20
            var bank_basis := Basis(Vector3.UP,yaw).scaled(Vector3(
                3.7,1.6+0.3*(section%3),4.3))
            # The sculpted silhouettes are authored within a unit footprint
            # and scaled by at most 4.3m; keep the entire footprint off deck.
            var bank_x := bridge_safe_prop_x(stage.shortcut_route,x,z,side,4.3)
            var bed_y := floor_y-1.7
            bases.append(Transform3D(bank_basis,Vector3(bank_x,bed_y,z)))
            var high := 0.78+float(section%4)*0.11
            # Root the tall piece into the bank's own bed rather than the
            # independent course height: it stays planted as the road dips.
            var spire_z := z-0.83
            var spire_x := bridge_safe_prop_x(stage.shortcut_route,
                bank_x+clampf(jitter*0.55,-0.75,0.75),spire_z,side,high)
            spires.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.87+side*0.8).scaled(
                    Vector3(high,high*1.12,high)),
                Vector3(spire_x,bed_y+0.18,spire_z)))
            # The smaller cluster roots into the near-facing slope.
            var accent_z := z+1.36+sin(float(section)*1.37+side)*0.41
            var accent_x := bridge_safe_prop_x(stage.shortcut_route,
                bank_x-side*(1.15+cos(float(section)*1.7)*0.27),accent_z,side,0.84)
            tops.append(Transform3D(
                Basis(Vector3.UP,float(section)*1.73+side*0.8),
                Vector3(accent_x,bed_y+0.15,accent_z)))
    _scenic_partition("RollingSideTerrain",bank,bases,stage)
    _scenic_partition("SignatureWorldSpires",pillar,spires,stage)
    _scenic_partition("WorldAccentForms",secondary,tops,stage)
    _landscape_depth(theme,stage)
    _signature_landmarks(theme,stage)
    _course_beacons(theme,stage)
    if scene != null:
        var pose: Array[Transform3D] = [scenic_pose]
        scenic = _batch("SignatureScenery",scene,pose)
        var paint := ShaderMaterial.new()
        paint.shader = SCENIC_PAINT
        paint.set_shader_parameter("baked_roughness",[0.57,0.28,0.43][theme])
        paint.set_shader_parameter("baked_metallic",[0.095,0.14,0.35][theme])
        scenic.material_override = paint
        if theme == 0:
            paint.set_shader_parameter("mill_water",true)
            woodworks_water_material = paint
        elif theme == 2:
            paint.set_shader_parameter("forge_molten",true)
            forge_molten_material = paint
    set_quality(stage.graphics_quality)

static func _scenic_mesh(theme: int) -> ArrayMesh:
    if _scenic_meshes.has(theme):
        return _scenic_meshes[theme] as ArrayMesh
    if not ResourceLoader.exists(SCENIC_MODELS[theme],"PackedScene"):
        return null
    var packed := load(SCENIC_MODELS[theme]) as PackedScene
    if packed == null:
        return null
    var root := packed.instantiate()
    var model := root as MeshInstance3D
    if model == null:
        var children := root.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            model = children[0] as MeshInstance3D
    var sculpt: ArrayMesh
    if model != null and model.transform == Transform3D.IDENTITY and model.mesh is ArrayMesh:
        var candidate := model.mesh as ArrayMesh
        if candidate.get_surface_count() == 1:
            sculpt = candidate
    root.free()
    _scenic_meshes[theme] = sculpt
    return sculpt

func _scenic_partition(label: String, mesh: Mesh, transforms: Array[Transform3D],
        stage: Node3D, source_order: Array[int] = [], only_neutral := false) -> MultiMeshInstance3D:
    # MultiMesh uses prefix visibility: leave slots for the original
    # scenery, but put the few visual obstructions last in the buffer.
    var quiet: Array[int] = []
    var foreground: Array[int] = []
    for i in transforms.size():
        var point: Vector3 = transforms[i].origin
        if scenic_side != 0.0 and absf(point.z-scenic_pose.origin.z) <= SCENIC_CLEAR_SPAN and (
                signf(point.x-stage.track_center_at(point.z)) == scenic_side) and (
                not only_neutral or beacon_directions[i] == 0):
            foreground.append(i)
        else:
            quiet.append(i)
    var visible_count := quiet.size()
    quiet.append_array(foreground)
    source_order.append_array(quiet)
    var ordered: Array[Transform3D] = []
    for i in quiet:
        ordered.append(transforms[i])
    var node := _batch(label,mesh,ordered)
    if not foreground.is_empty():
        scenic_cleared[node] = visible_count
    return node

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
    # Their complete footprints stay out of both playable routes.
    var far_mesh := shoulder_mesh(theme,3)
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

    near_biome = theme
    var prop_mesh := foreground_mesh(theme)
    var prop_material := StandardMaterial3D.new()
    prop_material.albedo_color = Color.WHITE
    prop_material.vertex_color_is_srgb = true
    prop_material.metallic = [0.0,0.13,0.46][theme]
    prop_material.roughness = [0.75,0.31,0.45][theme]
    # Individual variation in the existing instanced props avoids identical
    # repeated silhouettes without extra geometry or draw calls.
    prop_material.vertex_color_use_as_albedo = true
    var near_transforms: Array[Transform3D] = []
    for section in range(SEGMENTS):
        for side in [-1.0,1.0]:
            # Offset the taller structures from the existing banks and keep
            # their complete roots on the real section's showroom footing.
            var floor_z: float = 8.0-float(section)*LEN
            var z: float = floor_z+4.62+float(variation-1)*0.63+side*0.52
            var x: float = stage.track_center_at(z)+side*(
                NEAR_SHOULDER+float((section+variation)%3)*0.51)
            var vertical := 1.38+float((section+int(side)+3)%4)*0.095
            var root: float = stage.height_at(floor_z)-3.36
            var y: float = root+[1.9,2.6,2.55][theme]*vertical
            x = bridge_safe_prop_x(stage.shortcut_route,x,z,side,1.65)
            var place := Vector3(x,y,z)
            near_positions.append(place)
            near_transforms.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.31+side*0.48).scaled(
                    Vector3(0.82+float(section%3)*0.13,vertical,
                        0.80+float((section+variation)%3)*0.072)),place))
    var original_order: Array[int] = []
    near_forms = _scenic_partition("BiomeSpecificForeground_36",prop_mesh,
        near_transforms,stage,original_order)
    near_forms.material_override = prop_material
    _foreground_stage = stage
    _foreground_poses.clear()
    _foreground_ink.clear()
    _foreground_corners.clear()
    _foreground_mask = -1
    # Match the established road culling policy when render poses can be
    # interpolated between successive camera transforms.
    set_process(DisplayServer.get_name() != "headless" and not
        ProjectSettings.get_setting("physics/common/physics_interpolation",false))
    for index in range(near_transforms.size()):
        var variation_tint: float = 0.5+0.5*sin(
            float(original_order[index])*2.39996+float(theme)*1.31)
        var shade: Color = [Color("#bfd4b5"),Color("#c1def2"),
            Color("#e2c0a7")][theme]
        var pose := near_transforms[original_order[index]]
        var tint := shade.lerp(Color.WHITE,variation_tint)
        _foreground_poses.append(pose)
        _foreground_ink.append(tint)
        near_forms.multimesh.set_instance_color(index,tint)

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

# Hand-painted miniature geology on the immediate shoulder and the backdrop.
# Each asset is closed, opaque and built once; each layer is one instanced
# surface and uses neither texture samples, extra lights nor shadow passes.
static func shoulder_mesh(theme: int, layer: int) -> ArrayMesh:
    var key := theme*4+layer
    if _shoulder_meshes.has(key):
        return _shoulder_meshes[key]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match layer:
        0,3:
            # One layered rocky island per section, overlapping the tree or shard
            # at its base. The smaller background version shares its color language.
            var palettes := [
                ["303126","514336","66604b","4c6245","8f9b68"],
                ["213f59","376683","598fb0","79b3cf","c6e8ed"],
                ["241f27","463039","713f38","4d3e45","80584b"]]
            var palette: Array = palettes[theme]
            var ridge := 0.82 if layer == 0 else 0.98
            _skyline_profile(surface,PackedVector2Array([
                Vector2(0,-0.79),Vector2(0.65,-0.79),Vector2(0.93,-0.27),
                Vector2(0.88,0.09),Vector2(0.55,ridge*0.69),
                Vector2(0,ridge)]),PackedColorArray([
                    Color("#"+palette[0]),Color("#"+palette[1]),
                    Color("#"+palette[2]),Color("#"+palette[3]),
                    Color("#"+palette[4])]),7,Vector3.ZERO,Vector2(0.06,0.02),0.38)
            if theme != 0:
                # The outer strata are sharper, with a second lean along the bank.
                var shelf_paint := PackedColorArray([
                    Color("#"+palette[1]),Color("#"+palette[2]),Color("#"+palette[4])])
                _skyline_profile(surface,PackedVector2Array([
                    Vector2(0,-0.43),Vector2(0.30,-0.43),
                    Vector2(0.42,0.16),Vector2(0,0.68)]),shelf_paint,5,
                    Vector3(-0.49,0.03,0.05),Vector2(-0.06,0.14),0.20)
        1:
            match theme:
                0:
                    # Auburn trunk and distinct, overlapping boughs, with
                    # mossy underside and young growth catching the key light.
                    _skyline_profile(surface,PackedVector2Array([
                        Vector2(0,0),Vector2(0.23,0),Vector2(0.12,2.52),
                        Vector2(0,2.52)]),PackedColorArray([
                        Color("#43352d"),Color("#866145"),Color("#5c452f")]),6)
                    for tier in range(3):
                        var base := 0.92+float(tier)*0.67
                        var width := 0.93-float(tier)*0.19
                        _skyline_profile(surface,PackedVector2Array([
                            Vector2(0,base),Vector2(width,base),
                            Vector2(width*0.75,base+0.36),
                            Vector2(0,base+1.32)]),PackedColorArray([
                                Color("#2d4938"),Color("#54764d"),
                                Color("#749457").lightened(float(tier)*0.06)]),7,
                                Vector3.ZERO,Vector2(0.018,-0.013),float(tier)*0.41)
                1:
                    # Tall fractured wedge and a smaller opalescent offshoot.
                    _skyline_profile(surface,PackedVector2Array([
                        Vector2(0,0),Vector2(0.48,0),Vector2(0.56,0.8),
                        Vector2(0.47,2.42),Vector2(0.30,2.97),
                        Vector2(0,3.8)]),PackedColorArray([
                            Color("#304e6c"),Color("#396584"),Color("#639ab8"),
                            Color("#98d0e3"),Color("#cfedf4")]),6,
                        Vector3.ZERO,Vector2(0.14,-0.03),0.4)
                    _skyline_profile(surface,PackedVector2Array([
                        Vector2(0,-0.03),Vector2(0.29,-0.03),Vector2(0.29,1.14),
                        Vector2(0,2.35)]),PackedColorArray([
                        Color("#305574"),Color("#467d9a"),Color("#ace5ef")]),5,
                        Vector3(-0.40,0,0.21),Vector2(-0.07,0.07),0.2)
                _:
                    # Broken, dark hexagonal basalt with mineral seams breaking
                    # through the top. Dense amber is eye-readable but not emissive.
                    for stack in range(3):
                        var angle := float(stack)*TAU/3.0
                        var rise: float = [3.65,2.56,1.83][stack]
                        var width: float = [0.46,0.30,0.26][stack]
                        var offset := Vector3.ZERO if stack == 0 else Vector3(
                            cos(angle)*0.49,0,sin(angle)*0.49)
                        _skyline_profile(surface,PackedVector2Array([
                            Vector2(0,0),Vector2(width,0),Vector2(width,0.52),
                            Vector2(width*0.87,rise*0.77),Vector2(width*0.85,rise*0.82),
                            Vector2(width*0.73,rise*0.90),Vector2(width*0.47,rise),
                            Vector2(0,rise)]),PackedColorArray([
                            Color("#261e24"),Color("#44313a"),Color("#54414a"),
                            Color("#a75a3b"),Color("#62433c"),Color("#bd744f"),
                            Color("#774635")]),6,offset,
                            Vector2(0.04,-0.03),angle+0.22)
        _:
            var colors := [
                [Color("#463f2e"),Color("#696e49"),Color("#a3a774")],
                [Color("#285779"),Color("#65a6bc"),Color("#aee7ee")],
                [Color("#422832"),Color("#743c32"),Color("#ec9252")]]
            var accents: Array = colors[theme]
            # Three small ground details share the same batch and one footprint:
            # green boulders, split ice fans or hot slag shards.
            for chunk in range(3):
                var angle := float(chunk)*TAU/3.0
                var rise: float = [0.82,1.22,0.63][chunk]
                var offset := Vector3(cos(angle)*0.37,0,sin(angle)*0.37)
                _skyline_profile(surface,PackedVector2Array([
                    Vector2(0,0),Vector2(0.33,0),Vector2(0.29,rise*0.58),
                    Vector2(0,rise)]),PackedColorArray(accents),5,offset,
                    Vector2(cos(angle),sin(angle))*(0.02 if theme == 0 else 0.18),angle)
    var mesh := surface.commit()
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.roughness = [0.91,0.47,0.81][theme]
    paint.metallic = 0.08 if theme == 1 else 0.0
    mesh.surface_set_material(0,paint)
    _shoulder_meshes[key] = mesh
    return mesh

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
            _foreground_fir(surface)
        1:
            _foreground_glacier(surface)
        _:
            _foreground_foundry(surface)
    var mesh := surface.commit()
    _foreground_meshes[theme] = mesh
    return mesh

# One baked Blender surface per biome. Re-encode glTF's linear paint to
# match the existing sRGB procedural vertex material and instance tints.
static func palisade_mesh(theme: int) -> ArrayMesh:
    if _palisade_meshes.has(theme):
        return _palisade_meshes[theme]
    var asset_path: String = [
        "res://assets/models/palisade_woodworks.glb",
        "res://assets/models/palisade_glacier.glb",
        "res://assets/models/palisade_forge.glb"
    ][theme]
    var scene := load(asset_path) as PackedScene
    if scene == null:
        return foreground_mesh(theme)
    var root := scene.instantiate()
    var instance := root as MeshInstance3D
    if instance == null:
        var geometry_nodes := root.find_children("*","MeshInstance3D",true,false)
        if geometry_nodes.size() == 1:
            instance = geometry_nodes.front() as MeshInstance3D
    if instance == null or instance.mesh == null or instance.mesh.get_surface_count() != 1:
        root.free()
        return foreground_mesh(theme)
    var geometry: Array = instance.mesh.surface_get_arrays(0)
    root.free()
    var paint: PackedColorArray = geometry[Mesh.ARRAY_COLOR]
    for i in paint.size():
        paint[i] = paint[i].linear_to_srgb()
    geometry[Mesh.ARRAY_COLOR] = paint
    var result := ArrayMesh.new()
    result.resource_name = "Palisade_%s" % THEMES[theme].replace(" ","_")
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,geometry)
    _palisade_meshes[theme] = result
    return result

# Solid fittings sharing the body surface and vertex paint.
static func _foreground_box(surface: SurfaceTool, at: Vector3,
        size: Vector3, yaw: float, color: Color) -> void:
    var basis := Basis(Vector3.UP,yaw)
    var half := size*0.5
    var corners: Array[Vector3] = []
    for yy in [-1.0,1.0]:
        for zz in [-1.0,1.0]:
            for xx in [-1.0,1.0]:
                corners.append(at+basis*Vector3(half.x*xx,half.y*yy,half.z*zz))
    var faces := [[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]]
    for i in range(faces.size()):
        var f: Array = faces[i]
        var tint := color.lightened(0.13) if i == 1 else color.darkened(0.075*float(i%3))
        _skyline_triangle(surface,corners[f[0]],corners[f[1]],corners[f[2]],tint)
        _skyline_triangle(surface,corners[f[0]],corners[f[2]],corners[f[3]],tint)

static func _foreground_fir(surface: SurfaceTool) -> void:
    # Amber heartwood, mature evergreen boughs and moss at the roots.
    _skyline_profile(surface,PackedVector2Array([
        Vector2(0,-1.90),Vector2(0.43,-1.90),Vector2(0.26,-1.65),
        Vector2(0.18,1.22),Vector2(0,1.22)]),PackedColorArray([
        Color("#4b3127"),Color("#7f5238"),Color("#af7951"),Color("#62402c")]),
        7,Vector3.ZERO,Vector2(0.026,-0.011))
    for root in range(3):
        var angle := TAU*float(root)/3.0
        var feet := Vector3(cos(angle)*0.38,0,sin(angle)*0.38)
        _skyline_profile(surface,PackedVector2Array([
            Vector2(0,-1.9),Vector2(0.26,-1.9),Vector2(0.17,-1.74),
            Vector2(0,-1.47)]),PackedColorArray([
            Color("#383b2d"),Color("#677846"),Color("#8d9854")]),5,feet)
    for tier in range(4):
        var stem: float = [-1.19,-0.52,0.13,0.73][tier]
        var width: float = [1.08,0.91,0.68,0.49][tier]
        _skyline_profile(surface,PackedVector2Array([
            Vector2(0.14,stem+0.14),Vector2(width,stem),
            Vector2(width*0.91,stem+0.21),Vector2(width*0.65,stem+0.48),
            Vector2(0,stem+1.15)]),PackedColorArray([
            Color("#193a2f"),Color("#2e5b3e"),Color("#57744a"),
            Color("#8dab61").lightened(float(tier)*0.043)]),
            7,Vector3.ZERO,Vector2(0.020,-0.016),float(tier)*0.41)
    for i in range(3):
        var yaw := TAU*float(i)/3.0
        _foreground_box(surface,Vector3(cos(yaw)*0.207,-1.42,sin(yaw)*0.207),
            Vector3(0.08,0.68,0.075),yaw,Color("#996c46"))

static func _foreground_glacier(surface: SurfaceTool) -> void:
    # Broad staggered fracture strata read from a chase camera without an
    # emissive glow or tiny texture-dependent cracks.
    _skyline_profile(surface,PackedVector2Array([
        Vector2(0,-2.6),Vector2(0.84,-2.6),Vector2(0.80,-2.40),
        Vector2(0.67,-2.06),Vector2(0,-2.06)]),PackedColorArray([
        Color("#23394f"),Color("#3a5b74"),Color("#6b93a6"),Color("#83b9cc")]),6)
    _skyline_profile(surface,PackedVector2Array([
        Vector2(0,-2.12),Vector2(0.44,-2.12),Vector2(0.58,-0.32),
        Vector2(0.55,-0.25),Vector2(0.51,0.61),Vector2(0.42,1.34),
        Vector2(0.48,1.56),Vector2(0.27,2.10),Vector2(0,2.60)]),
        PackedColorArray([Color("#50768d"),Color("#5a9fbf"),Color("#b7edf7"),
        Color("#518ba8"),Color("#75bdce"),Color("#ceeaf0"),Color("#91d8eb"),
        Color("#d5fcf9")]),6,Vector3.ZERO,Vector2(0.082,-0.061),0.17)
    for side in [-1.0,1.0]:
        var lift: float = 0.42 if side > 0 else 0.95
        _skyline_profile(surface,PackedVector2Array([
            Vector2(0,-2.17),Vector2(0.23,-2.17),Vector2(0.28,-1.31),
            Vector2(0.28,-1.21),Vector2(0.22,-0.25),Vector2(0,lift)]),
            PackedColorArray([Color("#3d6588"),Color("#518cab"),Color("#a8e7f2"),
                Color("#5d99bc"),Color("#b7eef5")]),5,
            Vector3(side*0.44,0,0.11),Vector2(side*0.042,-0.032),side*0.4)
    _skyline_profile(surface,PackedVector2Array([
        Vector2(0,-2.48),Vector2(0.19,-2.48),Vector2(0.24,-1.96),
        Vector2(0,-1.18)]),PackedColorArray([
        Color("#527b93"),Color("#78adca"),Color("#ccf3f6")]),
        5,Vector3(0.13,0,-0.49),Vector2(-0.023,0.022),0.3)

static func _foreground_foundry(surface: SurfaceTool) -> void:
    # Hollow crown, split supports and copper fins on a heat exchanger.
    _skyline_profile(surface,PackedVector2Array([
        Vector2(0,-2.55),Vector2(0.91,-2.55),Vector2(0.91,-2.36),
        Vector2(0.76,-2.20),Vector2(0.67,-1.69),Vector2(0.58,-1.55),
        Vector2(0.54,0.67),Vector2(0.66,0.75),Vector2(0.66,1.01),
        Vector2(0.49,1.16),Vector2(0.52,1.89),Vector2(0.77,2.02),
        Vector2(0.77,2.36),Vector2(0.66,2.55),Vector2(0.45,2.55),
        Vector2(0.40,2.12),Vector2(0,2.12)]),PackedColorArray([
        Color("#272a32"),Color("#4f525a"),Color("#776157"),Color("#604d47"),
        Color("#905d44"),Color("#3d4851"),Color("#4d535a"),Color("#d78b55"),
        Color("#87533b"),Color("#697780"),Color("#586469"),Color("#9a6249"),
        Color("#c99672"),Color("#59616b"),Color("#2c333b"),Color("#111820")]),8)
    for i in range(4):
        var yaw := PI*0.5*float(i)+0.31
        var arm := Vector3(cos(yaw)*0.58,0,sin(yaw)*0.58)
        _foreground_box(surface,arm+Vector3(0,-0.61,0),
            Vector3(0.18,1.76,0.20),-yaw,Color("#c58355"))
        _foreground_box(surface,arm+Vector3(0,-1.32,0),
            Vector3(0.28,0.26,0.23),-yaw,Color("#f1ba7d"))
    for rib in range(2):
        var y := -0.65+float(rib)*0.57
        _skyline_profile(surface,PackedVector2Array([
            Vector2(0.543,y-0.06),Vector2(0.61,y-0.048),
            Vector2(0.61,y+0.058),Vector2(0.53,y+0.08)]),
            PackedColorArray([Color("#996342"),Color("#bd895f"),Color("#623f34")]),6)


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

# Handcrafted wooden/brass, glazed alloy and copper/steel plate walls.
# Only the rear-facing (camera-facing during descent) card has a glyph.
static func _beacon_prism(surface: SurfaceTool, profile: PackedVector2Array,
        near: float, far: float, face: Color, rim: Color, back: Color) -> void:
    for i in range(1,profile.size()-1):
        var a := profile[0]
        var b := profile[i]
        var c := profile[i+1]
        _skyline_triangle(surface,Vector3(a.x,a.y,near),Vector3(b.x,b.y,near),Vector3(c.x,c.y,near),face)
        _skyline_triangle(surface,Vector3(a.x,a.y,far),Vector3(c.x,c.y,far),Vector3(b.x,b.y,far),back)
    for i in profile.size():
        var a := profile[i]
        var b := profile[(i+1)%profile.size()]
        _skyline_triangle(surface,Vector3(a.x,a.y,near),Vector3(a.x,a.y,far),Vector3(b.x,b.y,far),rim)
        _skyline_triangle(surface,Vector3(a.x,a.y,near),Vector3(b.x,b.y,far),Vector3(b.x,b.y,near),rim)

static func _beacon_profile(half_width: float, bottom: float, top: float, cut: float) -> PackedVector2Array:
    var w := half_width
    return PackedVector2Array([Vector2(-w+cut,bottom),Vector2(-w,bottom+cut),
        Vector2(-w,top-cut),Vector2(-w+cut,top),Vector2(w-cut,top),Vector2(w,top-cut),
        Vector2(w,bottom+cut),Vector2(w-cut,bottom)])

static func _beacon_mesh(theme: int) -> ArrayMesh:
    if _beacon_meshes.has(theme):
        return _beacon_meshes[theme]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rim: Color = [Color("#ac703b"),Color("#70a6be"),Color("#ac6150")][theme]
    var case: Color = [Color("#482d20"),Color("#223b50"),Color("#372732")][theme]
    var plate: Color = [Color("#271f22"),Color("#15354b"),Color("#29202a")][theme]
    var cut: float = [0.07,0.18,0.13][theme]
    _beacon_prism(surface,_beacon_profile(0.113,-0.48,0.34,0.018),0.052,-0.09,case,rim,case)
    _beacon_prism(surface,_beacon_profile(0.22,-0.46,-0.33,0.04),0.135,-0.12,rim,case,case)
    _beacon_prism(surface,_beacon_profile(0.67,-0.010,0.64,cut),0.075,-0.16,rim,case,case)
    _beacon_prism(surface,_beacon_profile(0.589,0.043,0.57,cut*0.68),0.105,0.075,
        Color(plate,0.5),case,case)
    # Workshop's capped brass stem, Glacier's twin footings, Forge's
    # asymmetric yellow warning stripes retain distinct silhouettes.
    if theme == 0:
        _beacon_prism(surface,_beacon_profile(0.42,0.636,0.73,0.025),0.065,-0.12,rim,case,case)
    elif theme == 1:
        _beacon_prism(surface,_beacon_profile(0.32,-0.34,-0.21,0.052),0.11,-0.10,rim,case,case)
    else:
        _beacon_prism(surface,_beacon_profile(0.29,-0.17,-0.04,0.045),0.135,-0.10,
            Color("#d79353"),case,case)
    var mesh := surface.commit()
    _beacon_meshes[theme] = mesh
    return mesh

static func beacon_direction(stage: Node3D, z: float) -> int:
    # Main-edge cues are neutral where another actual gate or shortcut
    # decision owns the player's attention, including the full branch.
    if z > -4.0 or z <= float(stage.FINISH_Z)+8.0 or (
        z <= Bridge.ENTRY_Z+8.0 and z >= Bridge.EXIT_Z-8.0):
        return 0
    for gate_z in stage.CHECKPOINT_Z:
        if absf(z-float(gate_z)) <= 8.0:
            return 0
    var nearer: float = stage.track_center_at(z-3.0)-stage.track_center_at(z+2.0)
    var ahead: float = stage.track_center_at(z-15.0)-stage.track_center_at(z-4.0)
    if absf(ahead) < 0.18 or (absf(nearer) >= 0.12 and signf(nearer) != signf(ahead)):
        return 0
    return int(signf(ahead))

# One old GPU batch still covers both edges; neutral stations also provide
# a stable distance cadence. No light, collision, physics or track paint.
func _course_beacons(theme: int, stage: Node3D) -> void:
    var paint := ShaderMaterial.new()
    paint.shader = CORNER_FURNITURE
    paint.set_shader_parameter("ink",[Color("#ffe4aa"),Color("#c4efff"),Color("#ffd2ad")][theme])
    var transforms: Array[Transform3D] = []
    beacon_directions.clear()
    for section in range(SEGMENTS):
        var z: float = 8.0-float(section)*LEN-3.0
        var y: float = stage.height_at(z)+0.48
        var direction := beacon_direction(stage,z)
        for side in [-1.0,1.0]:
            var x: float = stage.track_center_at(z)+side*9.4
            x = bridge_safe_prop_x(stage.shortcut_route,x,z,side,0.72)
            var marker_height: float = 1.12 if section%3 == 0 else 1.0
            var basis := Basis(Vector3.UP,-float(side)*0.20).scaled_local(Vector3(1.0,marker_height,1.0))
            transforms.append(Transform3D(basis,Vector3(x,y+0.48*(marker_height-1.0),z)))
            beacon_directions.append(direction)
    var original_order: Array[int] = []
    # Remove only redundant dash signs in front of the scenery. No sign
    # bearing a directional cue is allowed to be withheld by the layout.
    course_beacons = _scenic_partition("TracksideSpeedReferences_36",
        _beacon_mesh(theme),transforms,stage,original_order,true)
    course_beacons.material_override = paint
    for index in range(transforms.size()):
        var source := original_order[index]
        var section_index := source >> 1
        var brightness := 1.0 if section_index%3 == 0 else 0.87
        course_beacons.multimesh.set_instance_color(index,Color(brightness,brightness,brightness,1.0))
        var code := (float(beacon_directions[source])+1.0)*0.5
        course_beacons.multimesh.set_instance_custom_data(index,Color(code,0.0,0.0,1.0))

func _process(_delta: float) -> void:
    if not is_instance_valid(near_forms):
        return
    var full := (1 << _foreground_limit)-1
    var stage := _foreground_stage
    if not is_instance_valid(stage) or stage.race_state != "RACING" or (
            stage.cam_mode != 0 or stage.net.role == "server") or near_forms.cast_shadow != (
                GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
        _pack_foreground(full)
        return
    var camera := stage.camera as Camera3D
    var player := stage.player as RigidBody3D
    if not is_instance_valid(camera) or not is_instance_valid(player) or (
            player.finished or player.eliminated or not camera.current or (
            camera.projection != Camera3D.PROJECTION_PERSPECTIVE)):
        _pack_foreground(full)
        return
    var eye := camera.get_camera_transform()
    var origin := near_forms.to_local(eye.origin)
    var axis := near_forms.global_basis.transposed()*(-eye.basis.z)
    if not origin.is_finite() or not axis.is_finite() or axis.z >= -0.5:
        _pack_foreground(full)
        return
    _pack_foreground(_foreground_depth_mask(origin,axis,camera.far))


func _foreground_depth_mask(origin: Vector3, normal: Vector3, far_plane: float) -> int:
    var allowed := 0
    var absolute_normal := normal.abs()
    var eye_plane := normal.dot(origin)
    for i in range(_foreground_limit):
        var bounds := _foreground_corners[i]
        var center_depth := normal.dot(bounds.get_center())-eye_plane
        var half_depth := absolute_normal.dot(bounds.size)*0.5
        # Both depth planes are exact for the current pinhole camera. Keep
        # an additional world-meter margin against rounding at both ends.
        if center_depth+half_depth >= -1.0 and center_depth-half_depth <= far_plane+1.0:
            allowed |= 1 << i
    return allowed


func _pack_foreground(mask: int) -> void:
    if mask == _foreground_mask:
        return
    var instances := near_forms.multimesh
    var slot := 0
    for i in range(_foreground_poses.size()):
        if mask & (1 << i) == 0:
            continue
        instances.set_instance_transform(slot,_foreground_poses[i])
        instances.set_instance_color(slot,_foreground_ink[i])
        slot += 1
    instances.visible_instance_count = slot
    _foreground_mask = mask


func set_quality(quality: int) -> void:
    visual_quality = clampi(quality,0,2)
    # Physical route and original primary silhouettes stay on all tiers.
    # On a slow Android phone, discard the small distant glints first.
    if is_instance_valid(scenic):
        scenic.visible = visual_quality >= 1
        for batch: MultiMeshInstance3D in scenic_cleared:
            batch.multimesh.visible_instance_count = (int(scenic_cleared[batch])
                if scenic.visible else batch.multimesh.instance_count)
    if is_instance_valid(depth_ridges):
        depth_ridges.visible = visual_quality >= 1
    if is_instance_valid(near_forms):
        near_forms.visible = true
        var sculpt := foreground_mesh(near_biome) if visual_quality == 0 else (
            palisade_mesh(near_biome))
        if near_forms.multimesh.mesh != sculpt:
            near_forms.multimesh.mesh = sculpt
            _foreground_corners.clear()
        if _foreground_corners.is_empty():
            # Use this tier's actual transformed mesh, including overhangs.
            # Do not load the detailed asset merely to get Economy bounds.
            var painted_bounds := sculpt.get_aabb()
            for pose in _foreground_poses:
                _foreground_corners.append(pose*painted_bounds)
        _foreground_limit = int(scenic_cleared.get(
            near_forms,_foreground_poses.size())) if visual_quality > 0 else _foreground_poses.size()
        # Restore the complete transform slots on a mode switch (some
        # native tools inspect these slots even when hidden for the vignette).
        _pack_foreground((1 << _foreground_poses.size())-1)
        near_forms.multimesh.visible_instance_count = _foreground_limit
        _foreground_mask = (1 << _foreground_limit)-1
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
    instances.use_custom_data = label == "TracksideSpeedReferences_36"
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
