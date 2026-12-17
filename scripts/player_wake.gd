extends RefCounted
## Purely presentational presets on the already-existing local particle pools.
## Economy stays particle-free and temporary skin palettes stay authoritative.
enum Flow { ROLL, BOOST, ICE }
const FRACTURED_ICE := 3
const WOODWORKS_EMBER := 4
const WAKE_SHADER = preload("res://shaders/player_wake.gdshader")
static var _wake_materials: Dictionary = {}
static var ramps: Dictionary = {}
static var impact_meshes: Dictionary = {}
static var _forge_impact_mesh: CylinderMesh
static var impact_material: StandardMaterial3D

static func apply_particle_form(emitter: CPUParticles3D, flow: Flow,
        premium: bool, calm_motion := false, biome := -1) -> void:
    if not emitter.mesh is SphereMesh:
        return
    var shaped := flow != Flow.ROLL and not premium
    if emitter.particle_flag_align_y != shaped:
        emitter.particle_flag_align_y = shaped
    var bound := emitter.material_override as ShaderMaterial
    if shaped:
        var form := int(flow)
        if not calm_motion:
            if flow == Flow.ICE:
                form = FRACTURED_ICE
            elif flow == Flow.BOOST and biome == 0:
                form = WOODWORKS_EMBER
        var finish := _particle_finish(form)
        if bound != finish:
            # Touch only the already-existing emitter override. Its mesh
            # and underlying material stay available to all premium skins.
            emitter.material_override = finish
    elif bound != null and bound.shader == WAKE_SHADER:
        emitter.material_override = null

static func _particle_finish(form: int) -> ShaderMaterial:
    if _wake_materials.has(form):
        return _wake_materials[form]
    var material := ShaderMaterial.new()
    material.shader = WAKE_SHADER
    material.set_shader_parameter("wake_form",form)
    _wake_materials[form] = material
    return material

static func tint_ramp(flow: Flow) -> Gradient:
    if ramps.has(flow):
        return ramps[flow]
    if flow == Flow.ROLL:
        var rolling := preload("res://scripts/premium_skin_visuals.gd").default_trail_ramp()
        ramps[flow] = rolling
        return rolling
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0,0.10,0.38,0.70,1.0])
    if flow == Flow.BOOST:
        gradient.colors = PackedColorArray([
            Color(0.96,1.0,1.0,0.18),Color(0.98,1.0,1.0,0.99),
            Color(0.62,0.93,1.0,0.86),Color(0.36,0.66,1.0,0.31),
            Color(0.27,0.47,0.93,0.0)])
    else:
        gradient.colors = PackedColorArray([
            Color(1.0,1.0,1.0,0.20),Color(0.98,1.0,1.0,0.81),
            Color(0.82,0.95,1.0,0.57),Color(0.48,0.79,1.0,0.17),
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


# Keep one tapered four-sided particle per existing spark. The hotter head
# and curved ember-color falloff are evaluated on the same material surface.
static func forge_impact_mesh() -> CylinderMesh:
    if _forge_impact_mesh == null:
        _forge_impact_mesh = CylinderMesh.new()
        _forge_impact_mesh.radial_segments = 4
        _forge_impact_mesh.rings = 0
        _forge_impact_mesh.top_radius = 0.024
        _forge_impact_mesh.bottom_radius = 0.003
        _forge_impact_mesh.height = 0.37
        var finish := ShaderMaterial.new()
        finish.shader = preload("res://shaders/forge_impact_spark.gdshader")
        _forge_impact_mesh.material = finish
    return _forge_impact_mesh
