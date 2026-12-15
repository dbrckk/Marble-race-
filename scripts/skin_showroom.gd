extends Control
## Preview only: no physics, player mutation, grants or billing.
## One small viewport, redrawn at 20 Hz only while the shop is visible.
const COLLECTION = preload("res://scripts/temporary_skins.gd")
const GLASS = preload("res://shaders/marble.gdshader")
const PREVIEW_SIZE := Vector2i(224,144)
var viewport: SubViewport
var model: MeshInstance3D
var glass: ShaderMaterial
var selected_index := -1
var elapsed := 0.0

func _ready() -> void:
    custom_minimum_size = Vector2(PREVIEW_SIZE)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    viewport = SubViewport.new()
    viewport.name = "IsolatedSkinPreviewViewport"
    viewport.size = PREVIEW_SIZE
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    add_child(viewport)
    var studio := WorldEnvironment.new()
    studio.environment = Environment.new()
    studio.environment.background_mode = Environment.BG_COLOR
    studio.environment.background_color = Color("#15202e")
    studio.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    studio.environment.ambient_light_color = Color("#dce8f4")
    studio.environment.ambient_light_energy = 0.58
    viewport.add_child(studio)
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-38,-35,0)
    key.light_color = Color("#fff1da")
    key.light_energy = 1.15
    key.shadow_enabled = false
    viewport.add_child(key)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-20,145,0)
    fill.light_color = Color("#a8d7ff")
    fill.light_energy = 0.52
    viewport.add_child(fill)
    model = MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.68
    sphere.height = 1.36
    sphere.radial_segments = 32
    sphere.rings = 16
    model.mesh = sphere
    model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    glass = ShaderMaterial.new()
    glass.shader = GLASS
    model.material_override = glass
    viewport.add_child(model)
    var eye := Camera3D.new()
    viewport.add_child(eye)
    eye.position = Vector3(0,0.12,2.7)
    eye.fov = 40.0
    eye.look_at(Vector3.ZERO)
    eye.current = true
    var image := TextureRect.new()
    image.texture = viewport.get_texture()
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(image)
    image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visibility_changed.connect(_sync_visibility)
    select_skin(0)
    _sync_visibility()

func select_skin(index: int) -> void:
    if not is_instance_valid(glass):
        return
    selected_index = posmod(index,COLLECTION.SKINS.size())
    var item: Dictionary = COLLECTION.SKINS[selected_index]
    for pair in [["base_color","base"],["accent_color","accent"],["vein_color","vein"]]:
        glass.set_shader_parameter(pair[0],Color(str(item[pair[1]])))
    glass.set_shader_parameter("pattern_seed",float(selected_index)*4.73)
    glass.set_shader_parameter("stripe_scale",1.10+float(selected_index%4)*0.53)
    glass.set_shader_parameter("skin_radiance",1.0)
    glass.set_shader_parameter("skin_signature",float(selected_index))
    glass.set_shader_parameter("visual_quality",1.0)
    if is_visible_in_tree():
        viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _sync_visibility() -> void:
    if not is_instance_valid(viewport):
        return
    elapsed = 0.0
    set_process(is_visible_in_tree())
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func _process(delta: float) -> void:
    if not is_visible_in_tree() or not is_finite(delta) or delta <= 0.0:
        return
    elapsed += minf(delta,0.10)
    if elapsed < 0.05:
        return
    model.rotate_y(elapsed*0.72)
    elapsed = 0.0
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
