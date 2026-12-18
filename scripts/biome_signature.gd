extends Node3D
## Three unmistakable noncolliding landscape silhouettes plus ambient motion.
## Only 3 MultiMesh draws per biome, 12 static monuments + tiny mote batch.
## Everything stays off track. Economy mode retains only big landmarks.
const MOTE_SHADER = preload("res://shaders/biome_motes.gdshader")
const WORLD = preload("res://scripts/track_universes.gd")
const HERO_HEIGHTS := [4.6,5.8,5.0]
## Blender-authored hero landmarks (tools/blender_hero_models.py ->
## tools/bake_authored_heroes.gd): single-surface vertex-coloured ArrayMesh
## resources so the existing 12-instance MultiMesh draw is unchanged.
const AUTHORED_HEROES := [
    "res://assets/models/hero_woodworks.res",
    "res://assets/models/hero_glacier.res",
    "res://assets/models/hero_forge.res"
]
## Blender-authored paired windmill sail rotor (see windmill_sail() script).
const AUTHORED_SAIL := "res://assets/models/sail_woodworks.res"
## Blender-authored animated detail meshes per biome (index = biome).
const AUTHORED_DETAILS := {
    1: "res://assets/models/detail_ice_branch.res",
    2: "res://assets/models/detail_forge_collar.res"
}
static var hero_meshes: Dictionary = {}
static var windmill_blade_mesh: ArrayMesh
const CORE_NAMES := ["TimberWindmills","GlacierCrystalSpires","ForgeChimneys"]
const DETAIL_NAMES := ["CopperWindmillBlades","FacetedIceBranches","HotForgeRings"]
const THEME_NAMES := ["WOODLAND MILL","FROST CRYSTALS","EMBER FURNACE"]
const COLORS := [
    Color("#d3a66c"),Color("#91e8fa"),Color("#ff9d58")]
const MOTES := [
    Color(0.82,1.0,0.66,0.61),Color(0.75,0.93,1.0,0.60),
    Color(1.0,0.55,0.27,0.63)]
const SLOPE := 0.085
const LANDMARK_SECTIONS := [1,4,7,10,13,16]
# Covers the full vertex-shader trajectory, including stretched embers.
const MOTE_MOTION_MARGIN := 1.25

var biome := 0
var layout := 0
var hero: MultiMeshInstance3D
var details: MultiMeshInstance3D
var motes: MultiMeshInstance3D
var signs: Array[Label3D] = []
## Headless RenderingServer does not retain GPU MultiMesh instance transforms;
## preserve small CPU positions for safety regression and editor diagnostics.
var landmark_positions: Array[Vector3] = []
var landmark_tints: Array[Color] = []
var mote_positions: Array[Vector3] = []
var quality := 1
var motion_clock := 0.0
var motion_accumulator := 0.0
var detail_origins: Array[Vector3] = []
var detail_bases: Array[Basis] = []
var detail_material: StandardMaterial3D
var motion_frame_count := 0
const MOTION_STEP := 0.05 # At most 20 low-cost transform uploads per second.

func setup(stage: Node3D, track: int, variation: int) -> void:
    name = "TrackSignatureLandmarks"
    biome = clampi(track,0,2)
    layout = posmod(variation,3)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color.WHITE
    dark.vertex_color_use_as_albedo = true
    dark.vertex_color_is_srgb = true
    dark.roughness = [0.72,0.26,0.39][biome]
    dark.metallic = [0.06,0.10,0.62][biome]
    var accent := StandardMaterial3D.new()
    detail_material = accent
    accent.albedo_color = COLORS[biome]
    accent.roughness = 0.40
    accent.metallic = 0.19 if biome < 2 else 0.42
    accent.emission_enabled = true
    accent.emission = COLORS[biome]
    accent.emission_energy_multiplier = [0.14,0.64,1.04][biome]
    var core_mesh := hero_mesh(biome)
    var detail_mesh: Mesh
    if biome == 0:
        detail_mesh = windmill_blade()
        accent.albedo_color = Color.WHITE
        accent.vertex_color_use_as_albedo = true
        accent.vertex_color_is_srgb = true
    elif biome == 1:
        var ice_branch := _authored_mesh(AUTHORED_DETAILS[1])
        if ice_branch != null:
            # Authored frost branch keeps its multi-tone vertex palette.
            detail_mesh = ice_branch
            accent.albedo_color = Color.WHITE
            accent.vertex_color_use_as_albedo = true
            accent.vertex_color_is_srgb = true
        else:
            var shard := CylinderMesh.new()
            shard.top_radius = 0.0
            shard.bottom_radius = 0.36
            shard.height = 2.9
            shard.radial_segments = 5
            detail_mesh = shard
    else:
        var forge_collar := _authored_mesh(AUTHORED_DETAILS[2])
        if forge_collar != null:
            # Authored layered hot collar keeps its copper/amber palette.
            detail_mesh = forge_collar
            accent.albedo_color = Color.WHITE
            accent.vertex_color_use_as_albedo = true
            accent.vertex_color_is_srgb = true
        else:
            var collar := TorusMesh.new()
            collar.inner_radius = 0.64
            collar.outer_radius = 0.83
            collar.rings = 14
            collar.ring_segments = 7
            detail_mesh = collar
    var core_at: Array[Transform3D] = []
    var detail_at: Array[Transform3D] = []
    var h: float = HERO_HEIGHTS[biome]
    for section in LANDMARK_SECTIONS:
        var index: int = LANDMARK_SECTIONS.find(section)
        var z: float = 8.0-float(section)*12.0
        for side in [-1.0,1.0]:
            var site_z: float = z+float(layout-1)*1.4
            var x: float = stage.track_center_at(site_z)+side*(
                14.4+float((index+layout)%3)*0.8)
            # Reserve the complete animated rotor/crystal footprint,
            # not just the center of the decorative monument.
            x = WORLD.bridge_safe_prop_x(stage.shortcut_route,x,site_z,side,2.7)
            var ground: float = stage.height_at(site_z)
            var origin := Vector3(x,ground+h*0.5-0.35,site_z)
            landmark_positions.append(origin)
            # Subtle deterministic patina per site, not a random color
            # change at rematch or a separate material per monument.
            var patina := float((index*3+int(side>0.0)+layout)%5)/4.0
            landmark_tints.append(Color.WHITE.lerp(
                [Color("#d8c0a3"),Color("#c4deef"),Color("#d5b9a2")][biome],
                patina*0.42))
            core_at.append(Transform3D(
                Basis(Vector3.UP,float(section)*0.21+side*0.19),origin))
            if biome == 0:
                # Cross-shaped wooden windmill mechanism, high and to
                # the side of the course to preserve clean sightlines.
                for blade in range(2):
                    var blade_basis := Basis(Vector3.FORWARD,
                        float(index+layout)*0.41+float(blade)*PI*0.5)
                    detail_at.append(Transform3D(blade_basis,
                        Vector3(x,ground+h-0.18,site_z+0.65)))
            elif biome == 1:
                # Several outward-leaning icy spurs break up the otherwise
                # regular crystalline tower silhouette.
                for spur in range(3):
                    var lean: float = (-0.40+float(spur)*0.39)*side
                    var tilt := Basis(Vector3.FORWARD,lean)
                    detail_at.append(Transform3D(
                        tilt.scaled(Vector3(0.92,1.0+float(spur)*0.13,0.92)),
                        Vector3(x+float(spur-1)*0.82,
                        ground+1.15+float(spur%2)*0.56,site_z)))
            else:
                # Real 3D glowing metal collars around each furnace
                # stack; always outside physics and gameplay.
                for collar_index in range(2):
                    detail_at.append(Transform3D(Basis(),
                        Vector3(x,ground+2.0+float(collar_index)*2.15,site_z)))
            if index % 2 == 0:
                var sign := Label3D.new()
                sign.name = "WorldMarker_%02d_%s" % [
                    section,"L" if side < 0 else "R"]
                sign.text = THEME_NAMES[biome]
                sign.font_size = 33
                sign.pixel_size = 0.010
                sign.outline_size = 7
                sign.modulate = COLORS[biome]
                sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
                sign.position = Vector3(x,ground+h+1.55,site_z)
                add_child(sign)
                signs.append(sign)
    hero = _batch(CORE_NAMES[biome],core_mesh,dark,core_at,landmark_tints)
    details = _batch(DETAIL_NAMES[biome],detail_mesh,accent,detail_at)
    # A conservative fixed bound contains the entire animated silhouette,
    # even when the windmill is diagonal or the furnace collar rises.
    var detail_bounds := AABB(detail_at[0].origin,Vector3.ZERO)
    var local_bounds := detail_mesh.get_aabb()
    var radius := maxf(local_bounds.position.length(),local_bounds.end.length())
    for pose in detail_at:
        var scale := pose.basis.get_scale().abs()
        var extent := radius*maxf(scale.x,maxf(scale.y,scale.z))*1.05+0.18
        var margin := Vector3.ONE*extent
        detail_bounds = detail_bounds.expand(pose.origin-margin).expand(pose.origin+margin)
    details.custom_aabb = detail_bounds
    for transform in detail_at:
        detail_origins.append(transform.origin)
        detail_bases.append(transform.basis)
    var mote_mesh := SphereMesh.new()
    mote_mesh.radius = 0.065 if biome != 1 else 0.045
    mote_mesh.height = mote_mesh.radius*2.0
    mote_mesh.radial_segments = 6
    mote_mesh.rings = 3
    var motes_at: Array[Transform3D] = []
    # 72 instanced sparkles, located off the live racing corridor.
    for section in range(18):
        for side in [-1.0,1.0]:
            for particle in range(2):
                var z: float = 6.0-float(section)*12.0-float(particle)*2.6
                var drift_x: float = float((section+particle+layout)%3)*0.52
                # Keep drifting ambiance beyond the playable bypass rail too.
                var x: float = stage.track_center_at(z)+side*(13.65+drift_x)
                x = WORLD.bridge_safe_prop_x(stage.shortcut_route,x,z,side,MOTE_MOTION_MARGIN)
                var y: float = stage.height_at(z)+1.65+(
                    float((section+particle*3)%5)*0.42)
                var mote_position := Vector3(x,y,z)
                mote_positions.append(mote_position)
                motes_at.append(Transform3D(Basis(),mote_position))
    var motes_material := ShaderMaterial.new()
    motes_material.shader = MOTE_SHADER
    motes_material.set_shader_parameter("mote_color",MOTES[biome])
    motes_material.set_shader_parameter("drift_speed",[0.65,0.34,1.45][biome])
    motes_material.set_shader_parameter("motion_style",biome)
    motes_material.set_shader_parameter("drift_span",[0.28,0.37,0.48][biome])
    motes = _batch("InstancedAmbientMotes",mote_mesh,motes_material,motes_at)
    # The renderer cannot infer shader-driven vertex displacement from
    # the static sphere mesh. Include all authored origins and motion.
    var bounds := AABB(mote_positions[0],Vector3.ZERO)
    for position in mote_positions:
        bounds = bounds.expand(position)
    motes.custom_aabb = bounds.grow(MOTE_MOTION_MARGIN)
    set_quality(stage.graphics_quality)

# One cached, opaque surface per biome. Decorative geometry is assembled
# once, without additional scene nodes, materials or collision shapes.
static func hero_mesh(theme: int) -> ArrayMesh:
    if hero_meshes.has(theme):
        return hero_meshes[theme]
    var authored := _authored_hero(theme)
    if authored != null:
        hero_meshes[theme] = authored
        return authored
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var h: float = HERO_HEIGHTS[theme]
    match theme:
        0:
            # Warm timber, carved stone foot, copper roof and braced walls.
            _append_taper(surface,0.92,0.92,0.30,-h*0.5+0.15,10,Color("#8d8270"))
            _append_taper(surface,0.55,0.73,h-0.65,-0.175,10,Color("#b28a58"))
            _append_taper(surface,0.10,0.86,0.65,h*0.5-0.325,10,Color("#795746"))
            # Copper eaves, stone footing lip and warm roof cap.
            _append_taper(surface,0.84,0.91,0.12,h*0.5-0.66,10,Color("#bc8758"))
            _append_taper(surface,0.77,0.88,0.10,-h*0.5+0.34,10,Color("#b5a48b"))
            _append_taper(surface,0.39,0.39,0.22,1.93,10,Color("#c79e64"))
            _append_taper(surface,0.045,0.14,0.18,h*0.5+0.045,8,Color("#d1a26e"))
            for y in [-1.76,-0.72,0.68,1.50]:
                var radius := lerpf(0.76,0.60,clampf((float(y)+1.76)/3.26,0.0,1.0))
                _append_taper(surface,radius,radius,0.11,y,10,Color("#60452e"))
            for face in range(4):
                var spin := Basis(Vector3.UP,float(face)*PI*0.5)
                _append_box(surface,Vector3(0.44,0.60,0.10),spin,
                    spin*Vector3(0,0.30,0.62),Color("#684b32"))
                _append_box(surface,Vector3(0.30,0.43,0.13),spin,
                    spin*Vector3(0,0.30,0.65),Color("#f5d399"))
                _append_box(surface,Vector3(0.045,0.45,0.15),spin,
                    spin*Vector3(0,0.30,0.66),Color("#775537"))
                _append_box(surface,Vector3(0.33,0.045,0.16),spin,
                    spin*Vector3(0,0.30,0.66),Color("#775537"))
                # Carved timber door with a contrasting foot lintel.
                _append_box(surface,Vector3(0.33,0.64,0.12),spin,
                    spin*Vector3(0,-1.34,0.71),Color("#6b4931"))
        1:
            # Two-tone crystalline facets with a darker mineral foot.
            _append_taper(surface,0.84,1.02,0.55,-h*0.5+0.275,6,Color("#406f8b"))
            _append_taper(surface,0.69,0.84,3.35,-0.675,6,Color("#73c3dc"))
            _append_taper(surface,0.0,0.69,1.90,h*0.5-0.95,6,Color("#c4f4ff"))
            for facet in range(3):
                var angle := float(facet)*TAU/3.0+0.35
                var spin := Basis(Vector3.UP,angle)
                _append_taper(surface,0.0,0.34,1.24,-1.62,5,
                    Color("#a3e6f4") if facet%2 == 0 else Color("#589aba"),
                    spin*Vector3(0,0,0.78),spin*Basis(Vector3.RIGHT,0.32))
            _append_taper(surface,0.85,0.92,0.13,-2.36,6,Color("#d1f6ff"))
            # Smaller mineral shards echo the large six-sided crystal,
            # with offset height and a cool blue mineral base.
            for facet in range(3):
                var spin := Basis(Vector3.UP,float(facet)*TAU/3.0+1.25)
                _append_taper(surface,0.0,0.23,0.94,-2.02,5,
                    Color("#5598bb"),spin*Vector3(0,0,0.98),
                    spin*Basis(Vector3.RIGHT,0.26))
            _append_taper(surface,0.81,0.83,0.11,-1.85,6,Color("#9ad6e6"))
        _:
            # Gunmetal furnace, copper bands, vents and a bolted plinth.
            _append_taper(surface,1.02,1.05,0.46,-h*0.5+0.23,12,Color("#53555c"))
            _append_taper(surface,0.63,0.84,3.80,-0.14,10,Color("#777078"))
            _append_taper(surface,0.84,0.70,0.26,1.85,12,Color("#c78d56"))
            _append_taper(surface,0.84,0.84,0.38,2.17,12,Color("#45464e"))
            # Recessed-looking dark throat and polished upper collar.
            _append_taper(surface,0.65,0.65,0.04,2.38,12,Color("#24262c"))
            _append_taper(surface,0.86,0.87,0.08,2.30,12,Color("#bb8355"))
            for band in range(3):
                var y := -1.65+float(band)*1.12
                var radius := 0.85-float(band)*0.065
                _append_taper(surface,radius,radius,0.12,y,12,Color("#b17c4e"))
            for face in range(4):
                var spin := Basis(Vector3.UP,float(face)*PI*0.5)
                _append_box(surface,Vector3(0.36,0.83,0.14),spin,
                    spin*Vector3(0,-0.72,0.76),Color("#31333b"))
                for slat in range(3):
                    _append_box(surface,Vector3(0.29,0.095,0.16),spin,
                        spin*Vector3(0,-0.96+float(slat)*0.24,0.81),Color("#d3985b"))
                # Exterior rivet heads and dark mounting rails are baked
                # into the same opaque furnace surface.
                for side in [-1.0,1.0]:
                    _append_box(surface,Vector3(0.085,0.085,0.10),spin,
                        spin*Vector3(side*0.24,-1.16,0.87),Color("#b8aa9a"))
    var result := surface.commit()
    hero_meshes[theme] = result
    return result

## Authored Blender monument when the baked resource exists and carries the
## single vertex-coloured surface the MultiMesh material expects; otherwise
## returns null so the original procedural builder below stays as fallback.
static func _authored_hero(theme: int) -> ArrayMesh:
    if theme < 0 or theme >= AUTHORED_HEROES.size():
        return null
    return _authored_mesh(AUTHORED_HEROES[theme])

## Single-surface vertex-coloured baked Blender mesh, or null when the
## resource is missing/malformed (the procedural builders stay as fallback).
static func _authored_mesh(path: String) -> ArrayMesh:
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

static func windmill_blade() -> ArrayMesh:
    if is_instance_valid(windmill_blade_mesh):
        return windmill_blade_mesh
    var authored := _authored_mesh(AUTHORED_SAIL)
    if authored != null:
        windmill_blade_mesh = authored
        return authored
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _append_box(surface,Vector3(0.16,3.4,0.20),Basis(),Vector3.ZERO,Color("#785335"))
    for side in [-1.0,1.0]:
        _append_box(surface,Vector3(0.50,1.18,0.18),Basis(),
            Vector3(0,float(side)*1.08,0),Color("#d6b57d"))
        for brace in range(3):
            _append_box(surface,Vector3(0.52,0.065,0.20),Basis(),
                Vector3(0,float(side)*(0.58+float(brace)*0.47),0),Color("#9a6942"))
    windmill_blade_mesh = surface.commit()
    return windmill_blade_mesh

static func _append_taper(surface: SurfaceTool, top: float, bottom: float,
        height: float, y: float, sides: int, tint: Color,
        offset := Vector3.ZERO, rotation := Basis.IDENTITY) -> void:
    var profile := CylinderMesh.new()
    profile.top_radius = top
    profile.bottom_radius = bottom
    profile.height = height
    profile.radial_segments = sides
    profile.rings = 0
    _append_tinted(surface,profile,Transform3D(rotation,Vector3(0,y,0)+offset),tint)

static func _append_box(surface: SurfaceTool, size: Vector3, basis: Basis,
        origin: Vector3, tint: Color) -> void:
    var box := BoxMesh.new()
    box.size = size
    _append_tinted(surface,box,Transform3D(basis,origin),tint)

static func _append_tinted(surface: SurfaceTool, primitive: PrimitiveMesh,
        pose: Transform3D, tint: Color) -> void:
    # Bake material variation into a single opaque vertex-colored surface.
    var arrays := primitive.surface_get_arrays(0)
    var colors := PackedColorArray()
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    colors.resize(vertices.size())
    # Restrained authored tonal variation on facets and bevels. Baked
    # once at mesh creation; no new shader samples or per-frame work.
    var paint_axis := Vector3(0.48,0.80,0.36).normalized()
    for i in range(vertices.size()):
        var normal := (pose.basis*normals[i]).normalized()
        var tone := clampf(normal.dot(paint_axis),-1.0,1.0)
        colors[i] = tint.lightened(tone*0.07) if tone >= 0.0 else tint.darkened(-tone*0.10)
    arrays[Mesh.ARRAY_COLOR] = colors
    var colored := ArrayMesh.new()
    colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    surface.append_from(colored,0,pose)

func _process(delta: float) -> void:
    # Animate only the 24–36 decorative transforms, not physics objects.
    # The main 30-marble simulation and rail colliders remain unchanged.
    if quality == 0 or not is_instance_valid(details) or not details.visible:
        return
    if not is_finite(delta) or delta <= 0.0:
        return
    var step := minf(delta,0.10)
    motion_accumulator += step
    motion_clock += step
    if motion_accumulator < MOTION_STEP:
        return
    # Keep fractional time instead of discarding it at 30Hz. Upload at
    # most once per frame, averaging the original 20Hz budget.
    motion_accumulator = fposmod(motion_accumulator,MOTION_STEP)
    motion_frame_count += 1
    if biome == 0:
        # The two blades on each of 12 windmills rotate as a paired rotor.
        for i in range(detail_origins.size()):
            # Continue from the exact authored starting pose, rather than
            # snapping the paired rotor to a different phase on frame one.
            var rotor := floori(float(i)*0.5)
            var rate := 1.48+0.12*float(posmod(rotor,5))
            var basis := Basis(Vector3.FORWARD,motion_clock*rate)*detail_bases[i]
            details.multimesh.set_instance_transform(i,
                Transform3D(basis,detail_origins[i]))
    elif biome == 1:
        # Crystal branches breathe at different phases, like icy refraction.
        for i in range(detail_origins.size()):
            var glow: float = 0.92+0.09*sin(motion_clock*1.6+float(i)*0.41)
            details.multimesh.set_instance_transform(i,
                Transform3D(detail_bases[i].scaled(Vector3(glow,glow,glow)),
                    detail_origins[i]))
    else:
        # Forge collars lift and settle with staggered furnace pressure.
        for i in range(detail_origins.size()):
            var bob: float = 0.17*sin(motion_clock*2.5+float(i / 2)*0.73)
            details.multimesh.set_instance_transform(i,
                Transform3D(detail_bases[i],
                    detail_origins[i]+Vector3(0.0,bob,0.0)))
    if is_instance_valid(detail_material):
        detail_material.emission_energy_multiplier = (
            [0.14,0.64,1.04][biome] * (
                0.87+0.13*sin(motion_clock*1.9) if biome > 0 else 1.0))

func _batch(label: String, geometry: Mesh, shader: Material,
    poses: Array[Transform3D], colors: Array[Color] = []) -> MultiMeshInstance3D:
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = geometry
    batch.use_colors = colors.size() == poses.size()
    batch.instance_count = poses.size()
    for i in range(poses.size()):
        batch.set_instance_transform(i,poses[i])
        if batch.use_colors:
            batch.set_instance_color(i,colors[i])
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = batch
    node.material_override = shader
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node

func set_quality(next_quality: int) -> void:
    quality = clampi(next_quality,0,2)
    # Tall biome silhouettes remain on ECONOMY, while subtle embellishment
    # and additive particles drop out first on slower phones.
    if is_instance_valid(hero):
        hero.visible = true
    if is_instance_valid(details):
        details.visible = quality >= 1
    if is_instance_valid(motes):
        motes.visible = quality >= 1
        var atmosphere := motes.material_override as ShaderMaterial
        if atmosphere != null:
            atmosphere.set_shader_parameter("visual_quality",1.0 if quality == 2 else 0.0)
    for sign in signs:
        if is_instance_valid(sign):
            sign.visible = quality >= 1
