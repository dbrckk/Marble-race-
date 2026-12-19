extends SceneTree
## Authored hero landmarks regression: the three biome monuments are baked
## from the Blender GLB sources into one vertex-coloured surface each, stay
## inside the MultiMesh test budgets (single surface, < 5000 verts, footprint
## < 5.4 m, palette >= 8 tones, valid triangles), are cached, distinct per
## biome, and the procedural fallback still answers unknown themes.
const SIGNATURE = preload("res://scripts/biome_signature.gd")
const SOURCES := ["hero_woodworks", "hero_glacier", "hero_forge"]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    assert(SIGNATURE.AUTHORED_HEROES.size() == 3)
    var seen := {}
    for theme in range(3):
        var glb_path := "res://assets/models/%s.glb" % SOURCES[theme]
        assert(FileAccess.file_exists(glb_path),"Missing Blender source model: %s" % glb_path)
        assert(ResourceLoader.exists(SIGNATURE.AUTHORED_HEROES[theme]),
            "Missing baked authored hero: %s" % SIGNATURE.AUTHORED_HEROES[theme])
        var mesh: ArrayMesh = SIGNATURE.hero_mesh(theme)
        assert(mesh != null and mesh.resource_path == SIGNATURE.AUTHORED_HEROES[theme],
            "The Blender-authored hero mesh must be the one drawn (theme %d)" % theme)
        assert(SIGNATURE.hero_mesh(theme) == mesh,"Authored hero must be cached per theme")
        assert(mesh.get_surface_count() == 1,"MultiMesh draws need one surface")
        var arrays: Array = mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        assert(verts.size() > 500 and verts.size() < 5000,
            "Authored hero vertex count must fit the mobile budget (got %d)" % verts.size())
        assert(norms.size() == verts.size() and colors.size() == verts.size())
        assert(indices.size() >= 600 and indices.size() % 3 == 0,
            "Authored hero must carry valid triangle indices")
        var palette := {}
        for c in colors:
            palette[c.to_html()] = true
        assert(palette.size() >= 8,
            "Authored hero must keep a rich multi-tone palette (got %d)" % palette.size())
        var max_index := 0
        var min_y := INF
        var max_y := -INF
        for v in verts:
            assert(v.is_finite(),"Non-finite vertex in authored hero")
            min_y = minf(min_y,v.y)
            max_y = maxf(max_y,v.y)
        for n in norms:
            assert(n.is_finite() and n.length() > 0.9,"Authored hero needs usable normals")
        for i in indices:
            max_index = maxi(max_index,i)
        assert(max_index == verts.size() - 1,"Authored hero indices must cover every vertex")
        var aabb := mesh.get_aabb()
        assert(aabb.size.x < 5.4 and aabb.size.z < 5.4,
            "Authored landmark footprint must stay bridge-safe (%.2f x %.2f)" % [aabb.size.x,aabb.size.z])
        assert(aabb.size.y <= float(SIGNATURE.HERO_HEIGHTS[theme]) + 0.4,
            "Authored landmark height must match its site spacing (%.2f)" % aabb.size.y)
        assert(absf(min_y + max_y) < 0.5,
            "Authored landmark must stay vertically centred on its anchor (%.2f..%.2f)" % [min_y,max_y])
        var key := hash(verts)
        assert(not seen.has(key),"Each biome gets its own distinct authored landmark")
        seen[key] = true
    # Unknown themes resolve to no authored mesh, so the procedural builder
    # below stays the fallback for any future fourth biome.
    assert(SIGNATURE._authored_hero(-1) == null and SIGNATURE._authored_hero(3) == null,
        "Out-of-range themes must return no authored mesh so the procedural builder handles them")
    # Blender-authored paired windmill sail rotor (the animated detail batch
    # of the Woodworks towers) uses the same single-surface colour contract.
    assert(FileAccess.file_exists("res://assets/models/sail_woodworks.glb"))
    var sail: ArrayMesh = SIGNATURE.windmill_blade()
    assert(sail != null and sail.resource_path == SIGNATURE.AUTHORED_SAIL,
        "The Blender-authored windmill sail must replace the procedural blade")
    assert(SIGNATURE.windmill_blade() == sail,"Authored sail must be cached")
    assert(sail.get_surface_count() == 1)
    var sail_arrays: Array = sail.surface_get_arrays(0)
    var sail_verts: PackedVector3Array = sail_arrays[Mesh.ARRAY_VERTEX]
    var sail_colors: PackedColorArray = sail_arrays[Mesh.ARRAY_COLOR]
    assert(sail_verts.size() > 200 and sail_verts.size() < 4000,
        "Sail rotor must fit the mobile budget (got %d verts)" % sail_verts.size())
    assert(sail_colors.size() == sail_verts.size())
    var sail_palette := {}
    for c in sail_colors:
        sail_palette[c.to_html()] = true
    assert(sail_palette.size() >= 6,
        "Sail rotor keeps the warm timber/canvas/copper palette (got %d)" % sail_palette.size())
    var sail_aabb := sail.get_aabb()
    assert(sail_aabb.size.y > 3.4 and sail_aabb.size.y < 4.2,
        "Sail span must match the old 3.4 m rotor silhouette (%.2f)" % sail_aabb.size.y)
    assert(sail_aabb.size.x < 1.6 and sail_aabb.size.z < 0.8)
    assert(absf(sail_aabb.position.y + sail_aabb.size.y * 0.5) < 0.15,
        "Rotor hub stays centred on the animated detail origin")
    assert(SIGNATURE._authored_mesh("res://assets/models/__missing__.res") == null,
        "Missing authored resources must fall back cleanly")
    # Animated detail batches for Glacier & Forge now draw authored meshes too.
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_authored_heroes_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    for biome in [1, 2]:
        assert(game.set_track(biome),"Track %d must be reachable" % biome)
        var art: Node3D = game.board.get_node("TrackSignatureLandmarks")
        var details: MultiMeshInstance3D = art.details
        var expected: String = SIGNATURE.AUTHORED_DETAILS[biome]
        assert(details.multimesh.mesh.resource_path == expected,
            "Biome %d detail batch must draw the authored mesh" % biome)
        assert(details.multimesh.mesh.get_surface_count() == 1)
        var arr: Array = details.multimesh.mesh.surface_get_arrays(0)
        var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
        var av: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        assert(col.size() > 0 and col.size() == av.size())
        assert(av.size() < 5000,"Authored detail must fit the batch budget")
        var pals := {}
        for c in col:
            pals[c.to_html()] = true
        assert(pals.size() >= 5,"Authored detail keeps its multi-tone palette")
        var dmat := details.material_override as ShaderMaterial
        assert(dmat != null and dmat.shader.resource_path == "res://shaders/painted_world.gdshader",
            "Authored detail must use the painted world shader")
        assert(is_equal_approx(float(dmat.get_shader_parameter("base_tint_mode")), 2.0),
            "Authored detail palettes must reach albedo")
        assert(float(dmat.get_shader_parameter("emission_energy")) > 0.0,
            "Biome emission glow must stay enabled")
        assert(details.multimesh.instance_count == (36 if biome == 1 else 24))
        assert(not details.multimesh.use_colors,
            "Instances keep the legacy no-per-instance-colour batching")
    assert(game.set_track(0))
    var art0: Node3D = game.board.get_node("TrackSignatureLandmarks")
    assert(art0.details.multimesh.mesh.resource_path == SIGNATURE.AUTHORED_SAIL,
        "Woodworks keeps the authored sail rotor")
    assert(art0.hero.multimesh.mesh.resource_path == SIGNATURE.AUTHORED_HEROES[0])
    game.queue_free()
    await process_frame
    print("AUTHORED_HEROES_PASS: 3 Blender landmarks + sail rotor + glacier/forge authored details, single-surface colour contract, budgets, caches, fallback hook")
    quit(0)
