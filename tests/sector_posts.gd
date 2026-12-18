extends SceneTree
## Blender-authored checkpoint flank posts bound to the existing
## <Biome>SectorPostBatch (six posts per course): budget, envelope, palette,
## biome shell material, label anchors and fallback.
const GAME = preload("res://scripts/game.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.career.save_path = "user://qa_sector_posts_career.cfg"
    game.career.unlocked = 3
    game.set_process(false)
    game.set_physics_process(false)
    var names := ["Woodworks","Glacier","Forge"]
    var shells := [Color("#564233"),Color("#315266"),Color("#51383b")]
    for biome in range(3):
        game.return_to_menu()
        assert(game.set_track(biome))
        game.race_variation = 0
        game.start_race("Grip Tape")
        var node := game.board.get_node_or_null(names[biome]+"SectorPostBatch") as MultiMeshInstance3D
        assert(node != null, "Missing sector post batch for biome %d" % biome)
        var mm: MultiMesh = node.multimesh
        assert(mm.instance_count == 6, "Three checkpoints x two flanks")
        assert(node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
        var mesh := mm.mesh as ArrayMesh
        assert(mesh != null and mesh.resource_path == GAME.AUTHORED_SECTOR_POST,
            "Biome %d posts must draw the Blender-authored mesh" % biome)
        assert(mesh.get_surface_count() == 1)
        var arrays: Array = mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        assert(colors.size() == verts.size() and normals.size() == verts.size())
        assert(verts.size() > 700 and verts.size() <= 1700,
            "Sector post keeps a tight vertex budget (%d)" % verts.size())
        assert(idx.size() >= 1500 and idx.size() % 3 == 0)
        var max_i := 0
        for i in idx:
            max_i = maxi(max_i,i)
        assert(max_i == verts.size() - 1)
        for nrm in normals:
            assert(nrm.is_finite() and nrm.length() > 0.9)
        var pal := {}
        for c in colors:
            pal[c.to_html()] = true
        assert(pal.size() >= 6, "Authored post keeps layered tones (%d)" % pal.size())
        var aabb := mesh.get_aabb()
        assert(aabb.size.x > 1.50 and aabb.size.x <= 1.72,
            "Plaque cap width must frame the sector label (%.2f)" % aabb.size.x)
        assert(aabb.position.y >= -0.01 and aabb.position.y <= 0.02,
            "Post origin stays on the ground plane")
        assert(aabb.size.y >= 2.82 and aabb.size.y <= 3.00,
            "Post body must end where the beacon lens begins (%.2f)" % aabb.size.y)
        assert(absf(aabb.position.x + aabb.size.x * 0.5) < 0.01 and
            aabb.size.z >= 0.45,
            "Post stays centred on its batch transform with a real footprint")
        var face_z := -1.0
        for v in verts:
            if v.y > 2.02 and v.y < 2.74 and absf(v.x) < 0.64:
                face_z = maxf(face_z, v.z)
        assert(face_z > 0.10 and face_z <= 0.146,
            "Inset plaque face stays behind the label anchor plane (%.3f)" % face_z)
        var mat := node.material_override as StandardMaterial3D
        assert(mat != null and mat.albedo_color == shells[biome].lightened(0.28),
            "Biome shell colour (lifted out of silhouette shadow) must paint the post")
        assert(is_equal_approx(mat.metallic, 0.42) and is_equal_approx(mat.roughness, 0.40),
            "Authored pylons thin the metal so relief reads in all biomes")
        assert(mat.vertex_color_use_as_albedo and mat.vertex_color_is_srgb,
            "Authored tones must reach albedo")
        assert(node.get_child_count() == 0)
        # The pulsing checkpoint beacon was raised out of its matte band.
        var fx: Node3D = game.board.get_node_or_null("PolishedToyDetails")
        assert(fx != null and fx.pulsing_materials.size() == 6,
            "Checkpoint beacons share one pulsing material per lens")
        for lit in fx.pulsing_materials:
            var beacon_mat := lit as StandardMaterial3D
            assert(beacon_mat != null and beacon_mat.emission_enabled and
                beacon_mat.emission_energy_multiplier >= 0.8,
                "Beacon pulse must stay clearly emissive (%.2f)" % beacon_mat.emission_energy_multiplier)
        # Text label anchors still sit just in front of the inset face.
        var marker := game.board.get_node("%sSectorMarker%d" % [names[biome],biome + 1]) as Node3D
        var label := marker.get_node_or_null("SectorSignLabel") as Label3D
        if label == null:
            for child in marker.get_children():
                if child is Label3D:
                    label = child as Label3D
        assert(label != null and absf(label.position.z - 0.148) < 0.002 and
            absf(label.position.y - 2.38) < 0.002,
            "Sector label anchor must still sit on the authored plaque face")
    # Missing authored resource falls back to the merged box primitive.
    var prim := BoxMesh.new()
    assert(GAME._authored_sector_post(prim,"res://assets/models/__missing__.res") == prim,
        "Missing post mesh must fall back cleanly")
    print("SECTOR_POSTS_PASS: authored checkpoint flank posts in 3 biomes, ground origin, 2.93 m body under the beacon, plaque face behind label, shell tint, fallback")
    game.queue_free()
    for i in range(4):
        await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://qa_sector_posts_career.cfg"))
    quit(0)
