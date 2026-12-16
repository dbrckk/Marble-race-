extends Node3D
## Three unmistakable noncolliding landscape silhouettes plus ambient motion.
## Twelve static monuments, with a two-instance hero batch only on higher tiers.
## Everything stays off track. Economy mode retains only big landmarks.
const MOTE_SHADER = preload("res://shaders/biome_motes.gdshader")
const SCULPT_PAINT = preload("res://shaders/sector_paint.gdshader")
const WORLD = preload("res://scripts/track_universes.gd")
const HERO_HEIGHTS := [4.6,5.8,5.0]
const FEATURED_COUNT := 2
const FEATURED_PATHS := [
    "res://assets/models/signature/monument_core_woodworks.glb",
    "res://assets/models/signature/monument_core_glacier.glb",
    "res://assets/models/signature/monument_core_forge.glb",
]
static var featured_meshes: Dictionary = {}
static var hero_meshes: Dictionary = {}
static var windmill_blade_mesh: ArrayMesh
static var kinetic_detail_meshes: Dictionary = {}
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
var featured: MultiMeshInstance3D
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
    var detail_mesh := kinetic_detail_mesh(biome)
    accent.albedo_color = Color.WHITE
    accent.vertex_color_use_as_albedo = true
    accent.vertex_color_is_srgb = true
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
    var sculpt := featured_mesh(biome)
    if sculpt != null:
        # Draw ranges are prefixes. Put the nearest pair last in the legacy
        # buffer so a live settings change needs no transform uploads.
        var far_poses: Array[Transform3D] = core_at.slice(FEATURED_COUNT)
        var far_tints: Array[Color] = landmark_tints.slice(FEATURED_COUNT)
        far_poses.append_array(core_at.slice(0,FEATURED_COUNT))
        far_tints.append_array(landmark_tints.slice(0,FEATURED_COUNT))
        hero = _batch(CORE_NAMES[biome],core_mesh,dark,far_poses,far_tints)
        # The shared color-managed finish converts Blender COLOR_0 to
        # display space only on Compatibility and adds a little room bounce.
        var authored_paint := ShaderMaterial.new()
        authored_paint.shader = SCULPT_PAINT
        authored_paint.set_shader_parameter("baked_roughness",[0.62,0.31,0.44][biome])
        authored_paint.set_shader_parameter("baked_metallic",[0.10,0.13,0.43][biome])
        var featured_poses: Array[Transform3D] = core_at.slice(0,FEATURED_COUNT)
        if biome == 0:
            # The façade faces the existing rotor plane, not the site yaw.
            for i in FEATURED_COUNT:
                featured_poses[i] = Transform3D(Basis.IDENTITY,featured_poses[i].origin)
        featured = _batch("FeaturedMonuments",sculpt,authored_paint,
            featured_poses,landmark_tints.slice(0,FEATURED_COUNT))
    else:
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

static func featured_mesh(theme: int) -> ArrayMesh:
    if featured_meshes.has(theme):
        return featured_meshes[theme] as ArrayMesh
    if not ResourceLoader.exists(FEATURED_PATHS[theme],"PackedScene"):
        return null
    var packed := load(FEATURED_PATHS[theme]) as PackedScene
    if packed == null:
        return null
    var source := packed.instantiate()
    var model := source as MeshInstance3D
    if model == null:
        var children := source.find_children("*","MeshInstance3D",true,false)
        if children.size() == 1:
            model = children[0] as MeshInstance3D
    var mesh: ArrayMesh
    if model != null and model.transform == Transform3D.IDENTITY and model.mesh is ArrayMesh:
        var candidate := model.mesh as ArrayMesh
        if candidate.get_surface_count() == 1:
            mesh = candidate
    source.free()
    featured_meshes[theme] = mesh
    return mesh

# One cached, opaque surface per biome. Decorative geometry is assembled
# once, without additional scene nodes, materials or collision shapes.
static func hero_mesh(theme: int) -> ArrayMesh:
    if hero_meshes.has(theme):
        return hero_meshes[theme]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match theme:
        0:
            _hero_mill(surface)
        1:
            _hero_geode(surface)
        _:
            _hero_furnace(surface)
    surface.index()
    var result := surface.commit()
    hero_meshes[theme] = result
    return result

static func _hero_mill(surface: SurfaceTool) -> void:
    # The showroom floor is a separate lower footing. Narrow authored
    # stonework grounds the monument without visual or collision overlap.
    _hero_skin(surface,[Vector4(0.94,-5.80,0,0),Vector4(0.95,-5.32,0,0),
        Vector4(0.81,-4.95,0,0),Vector4(0.80,-3.12,0,0),
        Vector4(0.85,-2.97,0,0),Vector4(0.87,-2.25,0,0)],
        [Color("#8d826e"),Color("#7e7465"),Color("#6e6154"),Color("#92816b"),Color("#74645a")],
        8,0.07,0.0)
    # Block-laid sandstone foot / warm oak staves / standing-seam copper.
    _hero_skin(surface,[Vector4(0.94,-2.30,0,0),Vector4(0.94,-2.07,0,0),
        Vector4(0.85,-1.89,0,0),Vector4(0.74,-1.83,0,0)],
        [Color("#938c7d"),Color("#7e776b"),Color("#554335")],10,0.0,0.0)
    for i in 10:
        var spin := Basis(Vector3.UP,(float(i)+0.5)*TAU/10.0)
        var shade := [Color("#aba394"),Color("#847e73"),Color("#9a9082")][i%3] as Color
        _append_box(surface,Vector3(0.48,0.126,0.064),spin,
            spin*Vector3(0.0,-2.20,0.901),shade)
        _append_box(surface,Vector3(0.46,0.072,0.078),spin,
            spin*Vector3(0.04,-1.995,0.845),shade.lightened(0.10))
    _hero_skin(surface,[Vector4(0.74,-1.90,0,0),Vector4(0.69,-0.87,0,0),
        Vector4(0.64,0.29,0,0),Vector4(0.56,1.67,0,0)],
        [Color("#986b44"),Color("#b28a58"),Color("#bd9862")],12,0.0,0.0)
    for y in [-1.76,-0.74,0.73,1.47]:
        var radius := lerpf(0.757,0.607,clampf((float(y)+1.76)/3.23,0.0,1.0))
        _append_taper(surface,radius,radius,0.105,y,12,Color("#5c3a2a"))
    _hero_skin(surface,[Vector4(0.94,1.61,0,0),Vector4(0.96,1.69,0,0),
        Vector4(0.64,2.01,0,0),Vector4(0.44,2.19,0,0),Vector4(0.128,2.43,0,0),
        Vector4(0.050,2.51,0,0)],
        [Color("#997859"),Color("#845944"),Color("#b37852"),Color("#855c48"),Color("#d49c6a")],10,0.15,0.0)
    for side in range(10):
        var spin := Basis(Vector3.UP,float(side)*TAU/10.0+0.15)
        var rib := spin*Basis(Vector3.RIGHT,0.84)
        _append_box(surface,Vector3(0.024,0.58,0.023),rib,spin*Vector3(0,1.86,0.80),
            Color("#c38e63"))
    for face in range(4):
        var spin := Basis(Vector3.UP,float(face)*PI*0.5)
        # Recessed sash, thick edge casings and sloped brass sill.
        _append_box(surface,Vector3(0.54,0.64,0.115),spin,
            spin*Vector3(0,0.27,0.625),Color("#664731"))
        _append_box(surface,Vector3(0.35,0.41,0.07),spin,
            spin*Vector3(0,0.285,0.689),Color("#d3b480"))
        for side in [-1.0,1.0]:
            _append_box(surface,Vector3(0.092,0.46,0.10),spin,
                spin*Vector3(float(side)*0.218,0.27,0.657),Color("#9f744b"))
        _append_box(surface,Vector3(0.035,0.415,0.018),spin,
            spin*Vector3(0,0.285,0.728),Color("#754e32"))
        _append_box(surface,Vector3(0.36,0.037,0.026),spin,
            spin*Vector3(0,0.277,0.727),Color("#754e32"))
        _append_box(surface,Vector3(0.57,0.077,0.17),spin,
            spin*Vector3(0,-0.024,0.687),Color("#c39257"))
        # Mortised access door, upright planks and diagonal cross-brace.
        _append_box(surface,Vector3(0.45,0.69,0.13),spin,
            spin*Vector3(0,-1.38,0.712),Color("#62422e"))
        for stave in range(3):
            _append_box(surface,Vector3(0.123,0.55,0.024),spin,
                spin*Vector3((float(stave)-1.0)*0.125,-1.39,0.789),
                Color("#946b43") if stave == 1 else Color("#a17a4f"))
        _append_box(surface,Vector3(0.026,0.49,0.023),spin*Basis(Vector3.FORWARD,0.52),
            spin*Vector3(0,-1.39,0.809),Color("#62422e"))
        _append_box(surface,Vector3(0.15,0.046,0.043),spin,
            spin*Vector3(0.090,-1.41,0.829),Color("#c49056"))

static func _hero_geode(surface: SurfaceTool) -> void:
    # Root the mineral in a fractured vein from the lower showroom floor.
    _hero_skin(surface,[Vector4(0.94,-6.38,0,0.02),Vector4(1.09,-5.92,0.01,0.02),
        Vector4(0.89,-4.96,-0.05,0.025),Vector4(0.73,-3.77,-0.03,0.04),
        Vector4(0.85,-3.52,-0.01,0.025),Vector4(1.03,-2.77,0,0.01)],
        [Color("#385068"),Color("#415d77"),Color("#53778d"),Color("#7397a6"),Color("#557486")],
        6,0.22,0.14)
    # Layered host rock, mineral-rich veins and a split asymmetrical crown.
    # Cleavage planes are actual opaque facets, not transparent layered cards.
    _hero_skin(surface,[Vector4(1.16,-2.90,0,0),Vector4(1.13,-2.57,0.04,0.02),
        Vector4(0.96,-2.34,0.025,0),Vector4(0.80,-2.23,-0.04,0)],
        [Color("#2f4d65"),Color("#527285"),Color("#7795a2")],7,0.14,0.05)
    _hero_skin(surface,[Vector4(0.85,-2.38,0,0),Vector4(0.80,-1.78,0.03,-0.03),
        Vector4(0.78,-1.60,0.05,-0.01),Vector4(0.71,-0.65,0.05,0.01),
        Vector4(0.69,-0.44,0.025,0.011),Vector4(0.63,0.44,-0.02,0.01),
        Vector4(0.61,0.88,-0.09,0.034),Vector4(0.50,1.82,-0.18,0.08),
        Vector4(0.031,2.96,-0.31,0.11)],
        [Color("#5b849e"),Color("#c0dae0"),Color("#6198b1"),Color("#a8ccd9"),
         Color("#75abc7"),Color("#6f9bb9"),Color("#a1d4e4"),Color("#ceeaf0")],6,0.23,0.095)
    _hero_skin(surface,[Vector4(0.34,-0.73,0.57,-0.03),Vector4(0.33,0.36,0.59,-0.05),
        Vector4(0.23,1.36,0.73,-0.02),Vector4(0.020,2.37,0.78,-0.045)],
        [Color("#76a1b6"),Color("#7fbacc"),Color("#b9e8ed")],5,0.12,0.047)
    _hero_skin(surface,[Vector4(0.36,-1.26,-0.59,0.23),Vector4(0.29,-0.25,-0.73,0.28),
        Vector4(0.018,1.20,-0.86,0.35)],
        [Color("#486884"),Color("#91accd")],5,0.15,0.031)
    for i in 5:
        var turn := float(i)*TAU/5.0+0.48
        var spin := Basis(Vector3.UP,turn)
        var toe := spin*Vector3(0,0,0.79+0.075*float(i%2))
        var tip := toe+spin*Vector3(0,0,0.22+0.12*float(i%2))
        _hero_skin(surface,[Vector4(0.30,-2.45,toe.x,toe.z),
            Vector4(0.26,-1.88,toe.x,toe.z),
            Vector4(0.01,-1.02-0.18*float(i%3),tip.x,tip.z)],
            [Color("#527d9d"),[Color("#b2e0e8"),Color("#94afce"),Color("#81bdce")][i%3]],5,turn,0.035)

static func _hero_furnace(surface: SurfaceTool) -> void:
    # Feet and vertical feed pipes continue down to the actual lower floor.
    _hero_skin(surface,[Vector4(0.98,-6.0,0,0),Vector4(0.94,-5.52,0,0),
        Vector4(0.73,-5.27,0,0),Vector4(0.70,-3.14,0,0),
        Vector4(0.89,-2.95,0,0),Vector4(0.91,-2.39,0,0)],
        [Color("#46424b"),Color("#715a53"),Color("#514b54"),Color("#8a6858"),Color("#575058")],
        8,0.13,0.0)
    for side in [-1.0,1.0]:
        var at := Vector3(float(side)*0.74,0,0.34)
        _append_taper(surface,0.125,0.14,2.52,-4.07,6,Color("#966651"),at)
        _append_taper(surface,0.19,0.20,0.124,-3.20,6,Color("#b18261"),at)
    # Cast plinth, divided boiler skins, stepped ventilator hoods and
    # analogue pressure dials. No additional materials or active lights.
    _hero_skin(surface,[Vector4(1.04,-2.50,0,0),Vector4(1.07,-2.19,0,0),
        Vector4(0.91,-2.01,0,0),Vector4(0.83,-1.93,0,0)],
        [Color("#5d5860"),Color("#424550"),Color("#9a7a5a")],12,0.04,0.0)
    _hero_skin(surface,[Vector4(0.84,-2.04,0,0),Vector4(0.83,-1.58,0,0),
        Vector4(0.78,-0.71,0,0),Vector4(0.74,0.06,0,0),Vector4(0.68,0.97,0,0),
        Vector4(0.65,1.8,0,0)],
        [Color("#585861"),Color("#736b77"),Color("#5f5966"),Color("#72707b"),Color("#5d5564")],12,0.04,0.0)
    _append_taper(surface,0.84,0.68,0.24,1.85,12,Color("#b08153"))
    _append_taper(surface,0.84,0.84,0.37,2.16,12,Color("#494650"))
    _append_taper(surface,0.88,0.91,0.085,2.34,12,Color("#b78761"))
    _append_taper(surface,0.63,0.65,0.042,2.37,12,Color("#2c252e"))
    for y in [-1.70,-0.50,0.64]:
        var radius := lerpf(0.87,0.747,clampf((float(y)+1.7)/2.34,0.0,1.0))
        _append_taper(surface,radius,radius,0.105,y,12,Color("#a57351"))
    for side in [-1.0,1.0]:
        var x := float(side)*1.01
        _append_taper(surface,0.15,0.17,2.52,-0.54,8,Color("#a4654c"),Vector3(x,0,0))
        for band in range(3):
            var height := -1.72+float(band)*0.78
            _append_taper(surface,0.206,0.214,0.11,height,8,Color("#c19162"),Vector3(x,0,0))
        _append_taper(surface,0.21,0.22,0.17,0.67,8,Color("#bd865e"),Vector3(x,0,0))
        _append_taper(surface,0.14,0.16,0.42,0.77,8,Color("#9d6d54"),
            Vector3(x*0.84,0,0),Basis(Vector3.FORWARD,float(side)*PI*0.5))
    for face in 4:
        var spin := Basis(Vector3.UP,float(face)*PI*0.5)
        _append_box(surface,Vector3(0.51,0.98,0.085),spin,
            spin*Vector3(0,-0.79,0.757),Color("#a07763"))
        _append_box(surface,Vector3(0.385,0.81,0.082),spin,
            spin*Vector3(0,-0.79,0.80),Color("#372e39"))
        _append_box(surface,Vector3(0.52,0.088,0.18),spin*Basis(Vector3.RIGHT,0.44),
            spin*Vector3(0,-0.339,0.83),Color("#b4805c"))
        for slat in range(3):
            _append_box(surface,Vector3(0.33,0.077,0.087),spin*Basis(Vector3.RIGHT,-0.32),
                spin*Vector3(0,-1.027+float(slat)*0.213,0.843),
                Color("#d49e6e") if slat == 2 else Color("#9f6b55"))
        for side in [-1.0,1.0]:
            _append_box(surface,Vector3(0.059,0.059,0.069),spin,
                spin*Vector3(float(side)*0.235,-1.216,0.81),Color("#d3ab86"))
        var instrument := spin*Vector3(0,0,0.72)
        var dial_basis := spin*Basis(Vector3.RIGHT,PI*0.5)
        _append_taper(surface,0.222,0.244,0.104,0.84,8,Color("#a47759"),instrument,dial_basis)
        _append_taper(surface,0.169,0.176,0.033,0.84,8,Color("#ead2a7"),
            spin*Vector3(0,0,0.774),dial_basis)
        _append_box(surface,Vector3(0.025,0.162,0.020),spin*Basis(Vector3.FORWARD,-0.72),
            spin*Vector3(0.027,0.868,0.807),Color("#654437"))

# Radius, height, X offset and Z offset. Integrated per-panel colors and
# slope normals provide material variation without stray decal planes.
static func _hero_skin(surface: SurfaceTool, rings: Array[Vector4], colors: Array[Color],
        sides: int, phase: float, cleave: float) -> void:
    var shell := SurfaceTool.new()
    shell.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in range(sides):
        var a := TAU*float(side)/float(sides)+phase
        var b := TAU*float(side+1)/float(sides)+phase
        var outward := Vector3(sin((a+b)*0.5),0,cos((a+b)*0.5))
        for level in range(rings.size()-1):
            var lo := rings[level]
            var hi := rings[level+1]
            var tone := colors[level]
            var variation := ((side*7)%5)-2
            tone = tone.lightened(float(variation)*0.072) if variation > 0 else tone.darkened(-float(variation)*0.091)
            var lo_a := _hero_ring_point(lo,a,cleave)
            var lo_b := _hero_ring_point(lo,b,cleave)
            var hi_a := _hero_ring_point(hi,a,cleave)
            var hi_b := _hero_ring_point(hi,b,cleave)
            _hero_triangle(shell,lo_a,hi_a,hi_b,outward,tone)
            _hero_triangle(shell,lo_a,hi_b,lo_b,outward,tone)
        var foot := rings[0]
        var cap := rings[rings.size()-1]
        _hero_triangle(shell,Vector3(foot.z,foot.y,foot.w),
            _hero_ring_point(foot,a,cleave),_hero_ring_point(foot,b,cleave),Vector3.DOWN,colors[0])
        _hero_triangle(shell,Vector3(cap.z,cap.y,cap.w),
            _hero_ring_point(cap,a,cleave),_hero_ring_point(cap,b,cleave),Vector3.UP,colors.back())
    shell.index()
    surface.append_from(shell.commit(),0,Transform3D.IDENTITY)

static func _hero_ring_point(ring: Vector4, angle: float, cleave: float) -> Vector3:
    return Vector3(ring.z+sin(angle)*ring.x,
        ring.y+sin(angle*2.0+0.65)*ring.x*cleave+cos(angle*3.0)*cleave*0.21,
        ring.w+cos(angle)*ring.x)

static func _hero_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
        outward: Vector3, paint: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    var vertices := [a,b,c]
    if normal.dot(outward)<0.0:
        normal = -normal
        vertices = [a,c,b]
    for v in vertices:
        surface.set_color(paint)
        surface.set_normal(normal)
        surface.set_uv(Vector2(v.x,v.y))
        surface.add_vertex(v)

static func windmill_blade() -> ArrayMesh:
    if is_instance_valid(windmill_blade_mesh):
        return windmill_blade_mesh
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _append_box(surface,Vector3(0.15,3.40,0.19),Basis(),Vector3.ZERO,Color("#583b2b"))
    for side in [-1.0,1.0]:
        # Pitched copper sails with edge caps, dark spar and a pale tip.
        var hand := float(side)
        var pitch := Basis(Vector3.UP,hand*0.32)*Basis(Vector3.FORWARD,0.22)
        _append_box(surface,Vector3(0.52,1.13,0.15),pitch,
            Vector3(hand*0.19,hand*1.04,0.01),Color("#d7a163"))
        _append_box(surface,Vector3(0.06,1.10,0.19),pitch,
            Vector3(hand*0.43,hand*0.99,-0.01),Color("#744a32"))
        _append_box(surface,Vector3(0.54,0.12,0.19),pitch,
            Vector3(hand*0.30,hand*1.53,0.01),Color("#fae2ad"))
        _append_box(surface,Vector3(0.48,0.085,0.17),pitch,
            Vector3(hand*0.17,hand*0.84,0.042),Color("#b87b4a"))
    windmill_blade_mesh = surface.commit()
    return windmill_blade_mesh

static func kinetic_detail_mesh(theme: int) -> ArrayMesh:
    if theme == 0:
        return windmill_blade()
    if kinetic_detail_meshes.has(theme):
        return kinetic_detail_meshes[theme]
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    if theme == 1:
        # A mineral blade and its contrasting violet sheath turn as a
        # single faceted silhouette. No translucent/glass material pass.
        var drill := Basis(Vector3.UP,0.30)
        _append_taper(surface,0.0,0.35,1.71,0.54,5,Color("#c1f3fc"),Vector3.ZERO,drill)
        _append_taper(surface,0.35,0.17,0.96,-0.78,5,Color("#609ebf"),Vector3.ZERO,drill)
        _append_box(surface,Vector3(0.10,0.77,0.08),Basis(Vector3.FORWARD,-0.14),
            Vector3(0.10,-0.12,0.28),Color("#e2f9fd"))
    else:
        # Fewer ring polygons leave room for asymmetrical copper pickup
        # blocks. The marked ends let the player actually see counterspin.
        var torus := TorusMesh.new()
        torus.inner_radius = 0.64
        torus.outer_radius = 0.82
        torus.rings = 12
        torus.ring_segments = 5
        _append_tinted(surface,torus,Transform3D.IDENTITY,Color("#9c5137"))
        _append_box(surface,Vector3(0.20,0.20,0.33),Basis(),
            Vector3(0.73,0.0,0.0),Color("#d9814c"))
        _append_box(surface,Vector3(0.14,0.125,0.23),Basis(),
            Vector3(-0.74,0.0,-0.03),Color("#6c4a49"))
        _append_box(surface,Vector3(0.16,0.065,0.24),Basis(),
            Vector3(0.72,0.12,0.0),Color("#ffce88"))
    var mesh := surface.commit()
    kinetic_detail_meshes[theme] = mesh
    return mesh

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
    if is_instance_valid(motes) and motes.visible:
        var air := motes.material_override as ShaderMaterial
        if air != null:
            air.set_shader_parameter("ambient_seconds",motion_clock)
    if biome == 0:
        # Each pair remains phase-locked; a tiny drive variation reads
        # like load instead of making different sails slip past the hub.
        for i in range(detail_origins.size()):
            var rotor := i >> 1
            var rate := 0.90+0.07*float(posmod(rotor,5))
            var sweep := fposmod(motion_clock*rate,TAU)+0.09*sin(motion_clock*1.12)
            var basis := Basis(Vector3.FORWARD,sweep)*detail_bases[i]
            details.multimesh.set_instance_transform(i,
                Transform3D(basis,detail_origins[i]))
    elif biome == 1:
        # Glacial fins precess slowly, revealing their facets rather
        # than inflating. Never shift the foundations toward the road.
        for i in range(detail_origins.size()):
            var sign_dir := -1.0 if i%2 == 0 else 1.0
            var turn := fposmod(motion_clock*(0.39+0.07*float(i%3)),TAU)*sign_dir
            var bend := (sin(motion_clock*0.81+float(i%3)*0.5)-sin(float(i%3)*0.5))*0.065
            var basis := Basis(Vector3.FORWARD,bend)*detail_bases[i]*Basis(Vector3.UP,turn)
            details.multimesh.set_instance_transform(i,Transform3D(basis,detail_origins[i]))
    else:
        # Two rings on a stack counter-rotate. A slow induction cycle
        # tilts and lifts only these visual collars, not the furnace.
        for i in range(detail_origins.size()):
            var station := i >> 1
            var phase := float(posmod(station,6))*0.64
            var upper := i%2 == 1
            var load_cycle := sin(motion_clock*1.42+phase)-sin(phase)
            var spin := fposmod(motion_clock*(0.62 if upper else 0.80),TAU)
            var ring_basis := Basis(Vector3.UP,spin if upper else -spin)*(
                Basis(Vector3.FORWARD,load_cycle*(0.085 if upper else -0.060))*detail_bases[i])
            var lift := load_cycle*(0.090 if upper else -0.060)
            details.multimesh.set_instance_transform(i,
                Transform3D(ring_basis,detail_origins[i]+Vector3(0.0,lift,0.0)))
    if is_instance_valid(detail_material):
        # Keep highlights quiet: no flashing, brightness stays close to
        # the authored source and the visible motion is geometric.
        detail_material.emission_energy_multiplier = [0.14,0.64,1.04][biome]*(
            0.97+0.03*cos(motion_clock*0.89) if biome > 0 else 1.0)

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
        hero.multimesh.visible_instance_count = (hero.multimesh.instance_count-FEATURED_COUNT
            if quality >= 1 and is_instance_valid(featured) else hero.multimesh.instance_count)
    if is_instance_valid(featured):
        featured.visible = quality >= 1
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
