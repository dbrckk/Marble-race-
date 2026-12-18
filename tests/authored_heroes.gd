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
    print("AUTHORED_HEROES_PASS: 3 Blender-authored single-surface landmarks, budget-safe, cached, distinct, procedural fallback hook intact")
    quit(0)
