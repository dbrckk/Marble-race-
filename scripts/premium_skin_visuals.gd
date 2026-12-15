extends RefCounted
## Local-player cosmetics only. This class never touches the marble's
## RigidBody3D mass, impulses, friction, velocity or online authority.
const SKINS = preload("res://scripts/temporary_skins.gd")
const RACER = preload("res://scripts/marble.gd")
# Per-skin lifetime, spread, vertical drift, radius, aspect ratio and
# mid-life scale. Cosmetic-only; never modifies particle pool capacity.
const TRAIL_PROFILES := [
    [0.72,24.0,-0.05,0.048,1.0,0.95], # Nebula stardust
    [0.56,22.0,0.68,0.065,1.55,0.80], # Solar flame
    [0.66,35.0,0.08,0.086,0.75,1.10], # Void aura
    [0.92,12.0,-0.04,0.079,1.80,0.90], # Aurora ribbon
    [0.68,48.0,-0.32,0.079,0.62,0.85], # Glacial flakes
    [0.61,32.0,0.85,0.045,1.30,0.72], # Dragonfire embers
    [0.78,54.0,-0.18,0.079,0.55,0.92], # Lotus petals
    [0.48,18.0,0.02,0.041,1.65,0.70], # Quantum sparks
    [0.92,54.0,0.55,0.115,1.0,1.20], # Obsidian smoke
    [0.88,10.0,-0.08,0.053,1.95,0.98] # Royal comet
]
static var trail_curves: Dictionary = {}
static var trail_palettes: Dictionary = {}

static func scale_profile(index: int) -> Curve:
    if not trail_curves.has(index):
        var curve := Curve.new()
        curve.max_value = 1.3
        curve.add_point(Vector2(0.0,0.50 if index < 0 else (0.32 if index == 8 else 0.62)))
        curve.add_point(Vector2(0.22,1.0 if index < 0 else float(TRAIL_PROFILES[index][5])))
        curve.add_point(Vector2(1.0,0.12 if index < 0 else (0.90 if index == 8 else 0.05)))
        trail_curves[index] = curve
    return trail_curves[index]

# The CPU particle instance color (including age alpha) is only visible
# with a material that explicitly consumes vertex color.
static func particle_material(mesh: PrimitiveMesh) -> void:
    if mesh.material is StandardMaterial3D:
        return
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.vertex_color_use_as_albedo = true
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mesh.material = material

static func default_trail_ramp() -> Gradient:
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array([0.0,0.12,0.55,1.0])
    ramp.colors = PackedColorArray([
        Color(1.0,1.0,1.0,0.25),Color(1.0,1.0,1.0,0.80),
        Color(0.90,0.95,1.0,0.36),Color(0.90,0.95,1.0,0.0)])
    return ramp

# A single material contract for the showroom and the equipped marble.
# Preview identity is independent of player seed, racer ID or race state.
static func apply_skin_material(material: ShaderMaterial, index: int) -> void:
    if material == null or index < 0 or index >= SKINS.SKINS.size():
        return
    var definition: Dictionary = SKINS.SKINS[index]
    for pair in [["base_color","base"],["accent_color","accent"],["vein_color","vein"]]:
        material.set_shader_parameter(pair[0],Color(str(definition[pair[1]])))
    material.set_shader_parameter("pattern_seed",float(index)*4.73)
    material.set_shader_parameter("stripe_scale",1.10+float(index%4)*0.53)
    material.set_shader_parameter("skin_radiance",1.0)
    material.set_shader_parameter("skin_signature",float(index))

static func apply(game: Node3D) -> void:
    if not is_instance_valid(game.player) or not is_instance_valid(game.player.glass_material):
        return
    var marble: RigidBody3D = game.player
    var material: ShaderMaterial = marble.glass_material
    var index: int = game.skins.active_id() if is_instance_valid(game.skins) else -1
    material.set_shader_parameter("skin_radiance",0.0)
    material.set_shader_parameter("skin_signature",0.0)
    if index < 0:
        marble.apply_player_style(game.career.selected_style)
        if is_instance_valid(game.trail):
            game.trail.lifetime = 0.52
            game.trail.spread = 20.0
            game.trail.gravity = Vector3(0.0,-0.12,0.0)
            game.trail.color_ramp = default_trail_ramp()
            game.trail.scale_amount_curve = scale_profile(-1)
            var default_mesh: SphereMesh = game.trail.mesh as SphereMesh
            if default_mesh != null:
                default_mesh.radius = 0.053
                default_mesh.height = 0.105
                particle_material(default_mesh)
        return
    var definition: Dictionary = SKINS.SKINS[index]
    var accent := Color(str(definition["accent"]))
    apply_skin_material(material,index)
    if is_instance_valid(game.trail):
        var category := str(definition["fx"])
        # Existing CPUParticles3D, no extra particle system for the ten
        # different exclusive trails, smoke, embers, frost and stardust.
        var profile: Array = TRAIL_PROFILES[index]
        game.trail.lifetime = profile[0]
        game.trail.spread = profile[1]
        game.trail.gravity = Vector3(0.0,profile[2],0.0)
        game.trail.scale_amount_curve = scale_profile(index)
        game.trail.color = accent
        var puff: SphereMesh = game.trail.mesh as SphereMesh
        if puff != null:
            puff.radius = profile[3]
            puff.height = puff.radius*2.0*float(profile[4])
        # Each specialty family has a different luminous age profile.
        # One 1D 32-pixel gradient feeds the EXISTING mobile particle system,
        # avoiding ten simultaneous emitters, sprite textures or shadow pass.
        var palette: Gradient = trail_palettes.get(index)
        if palette != null:
            game.trail.color_ramp = palette
            if puff != null:
                particle_material(puff)
            return
        palette = Gradient.new()
        palette.offsets = PackedFloat32Array([0.0,0.32,1.0])
        var core: Color = Color.WHITE
        var tip: Color = Color.WHITE
        if category == "smoke":
            core = Color(0.75,0.83,0.97,0.44)
            tip = Color(0.47,0.53,0.72,0.22)
        elif category in ["flame","ember"]:
            core = Color(1.0,0.95,0.63,0.92)
            tip = Color(1.0,0.30,0.13,0.40)
        elif category == "frost":
            core = Color(0.94,1.0,1.0,0.93)
            tip = Color(0.32,0.78,1.0,0.42)
        elif category == "petals":
            core = Color(1.0,0.73,0.96,0.86)
            tip = Color(0.75,0.56,1.0,0.40)
        else:
            core = Color(1.0,1.0,1.0,0.93)
            tip = Color(0.72,0.88,1.0,0.42)
        palette.colors = PackedColorArray([core,tip,
            Color(tip.r,tip.g,tip.b,0.0)])
        # CPUParticles3D.color_ramp is a Gradient (not a GPU
        # GradientTexture1D). Use its native CPU age-colour path.
        trail_palettes[index] = palette
        game.trail.color_ramp = palette
        if puff != null:
            particle_material(puff)

static func trail_tint(game: Node3D, boosting: bool) -> Color:
    var index: int = game.skins.active_id() if is_instance_valid(game.skins) else -1
    if index < 0:
        return Color("#91f5fd") if boosting else (
            RACER.PLAYER_STYLE_BASE[game.career.selected_style]
            if not game.net.is_active() else Color("#eeb65e"))
    # Read the lease only once: expiry between two clock reads must
    # never index an empty dictionary during the render update.
    var definition: Dictionary = SKINS.SKINS[index]
    var accent := Color(str(definition["accent"]))
    var vein := Color(str(definition["vein"]))
    var mixed: Color = accent.lerp(vein,0.38 if boosting else 0.10)
    mixed.a = 0.76 if boosting else 0.63
    return mixed
