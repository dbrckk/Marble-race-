extends Control
## Preview only: no physics, player mutation, grants or billing.
## One small viewport, redrawn at 20 Hz only while the shop is visible.
const COLLECTION = preload("res://scripts/temporary_skins.gd")
const GLASS = preload("res://shaders/marble.gdshader")
const STAGE = preload("res://shaders/garage_stage.gdshader")
const PREMIUM = preload("res://scripts/premium_skin_visuals.gd")
const REFLECTIONS = preload("res://scripts/marble_reflections.gd")
const PREVIEW_SIZE := Vector2i(224,144)
static var _sweep_mesh: ArrayMesh
static var _stage_material: ShaderMaterial
var viewport: SubViewport
var model: MeshInstance3D
var glass: ShaderMaterial
var selected_index := -1
var elapsed := 0.0
var _reflection_quality := 1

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
    studio.environment.background_color = Color("#152332")
    studio.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    studio.environment.ambient_light_color = Color("#dce8f4")
    studio.environment.ambient_light_energy = 0.52
    viewport.add_child(studio)
    _add_stage_surface()
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-44,-28,0)
    key.light_color = Color("#fff1da")
    key.light_energy = 1.10
    key.shadow_enabled = false
    viewport.add_child(key)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-22,146,0)
    fill.light_color = Color("#a8d7ff")
    fill.light_energy = 0.59
    viewport.add_child(fill)
    model = MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.68
    sphere.height = 1.36
    sphere.radial_segments = 40
    sphere.rings = 20
    model.mesh = sphere
    model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    glass = ShaderMaterial.new()
    glass.shader = GLASS
    model.material_override = glass
    viewport.add_child(model)
    var eye := Camera3D.new()
    viewport.add_child(eye)
    eye.position = Vector3(0.06,0.58,2.73)
    eye.fov = 41.0
    eye.look_at(Vector3(0,-0.065,0))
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

func _add_stage_surface() -> void:
    if _sweep_mesh == null:
        # Floor and curved product backdrop share one existing viewport
        # draw surface. Four subtle bends remove a hard horizon seam.
        var sweep := SurfaceTool.new()
        sweep.begin(Mesh.PRIMITIVE_TRIANGLES)
        var profile := PackedVector2Array([Vector2(4.0,-0.683),Vector2(-1.82,-0.683),
            Vector2(-2.41,-0.590),Vector2(-2.86,-0.323),Vector2(-3.15,0.18),
            Vector2(-3.29,0.79),Vector2(-3.32,3.8)])
        for i in range(profile.size()-1):
            var a := profile[i]
            var b := profile[i+1]
            var verts := [Vector3(-5,a.y,a.x),Vector3(-5,b.y,b.x),Vector3(5,b.y,b.x),
                Vector3(-5,a.y,a.x),Vector3(5,b.y,b.x),Vector3(5,a.y,a.x)]
            for origin in verts:
                sweep.add_vertex(origin)
        _sweep_mesh = sweep.commit()
        _stage_material = ShaderMaterial.new()
        _stage_material.shader = STAGE
    var stage := MeshInstance3D.new()
    stage.name = "EditorialSweepAndDisplayPlate"
    stage.mesh = _sweep_mesh
    stage.material_override = _stage_material
    stage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    viewport.add_child(stage)

func select_skin(index: int) -> void:
    if not is_instance_valid(glass):
        return
    selected_index = posmod(index,COLLECTION.SKINS.size())
    PREMIUM.apply_skin_material(glass,selected_index)
    glass.set_shader_parameter("visual_quality",1.0)
    if is_visible_in_tree():
        viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func set_reflection_quality(quality: int) -> void:
    if _reflection_quality == quality:
        return
    _reflection_quality = quality
    _sync_visibility()

func _sync_visibility() -> void:
    if not is_instance_valid(viewport):
        return
    elapsed = 0.0
    REFLECTIONS.bind(glass,REFLECTIONS.GARAGE,_reflection_quality > 0 and is_visible_in_tree())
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
