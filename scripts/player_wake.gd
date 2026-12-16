extends RefCounted
## Purely presentational presets on the already-existing local particle pools.
## Economy stays particle-free and temporary skin palettes stay authoritative.
enum Flow { ROLL, BOOST, ICE }
static var ramps: Dictionary = {}
static var impact_meshes: Dictionary = {}
static var impact_material: StandardMaterial3D

static func tint_ramp(flow: Flow) -> Gradient:
    if ramps.has(flow):
        return ramps[flow]
    if flow == Flow.ROLL:
        var rolling := preload("res://scripts/premium_skin_visuals.gd").default_trail_ramp()
        ramps[flow] = rolling
        return rolling
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0,0.12,0.46,0.80,1.0])
    if flow == Flow.BOOST:
        gradient.colors = PackedColorArray([
            Color(1.0,1.0,1.0,0.35),Color(1.0,1.0,1.0,0.96),
            Color(0.64,0.91,1.0,0.69),Color(0.38,0.70,1.0,0.23),
            Color(0.30,0.52,1.0,0.0)])
    else:
        gradient.colors = PackedColorArray([
            Color(1.0,1.0,1.0,0.12),Color(0.98,1.0,1.0,0.77),
            Color(0.82,0.95,1.0,0.51),Color(0.48,0.79,1.0,0.17),
            Color(0.42,0.69,1.0,0.0)])
    ramps[flow] = gradient
    return gradient

# Four-sided faceted streak and broad crystal. Keep collision effects on
# the single nine-particle emitter with no new materials or allocations per hit.
static func impact_mesh(crystal: bool) -> PrimitiveMesh:
    if impact_meshes.has(crystal):
        return impact_meshes[crystal]
    var fragment := CylinderMesh.new()
    fragment.radial_segments = 4
    fragment.rings = 0
    fragment.top_radius = 0.008 if crystal else 0.004
    fragment.bottom_radius = 0.038 if crystal else 0.020
    fragment.height = 0.105 if crystal else 0.19
    if impact_material == null:
        impact_material = StandardMaterial3D.new()
        impact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        impact_material.vertex_color_use_as_albedo = true
        impact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    fragment.material = impact_material
    impact_meshes[crystal] = fragment
    return fragment
