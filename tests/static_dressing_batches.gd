extends SceneTree
## Real-scene regression for visually identical but dramatically cheaper
## workshop rail bracing, flag staffs and race plates on Android.
const Dressing = preload("res://scripts/course_dressing.gd")

func _verify_stations(game: Node3D) -> void:
    game.career.unlocked = 3
    var models: Array[Mesh] = []
    for track in [1,2]:
        assert(game.set_track(track))
        for layout in range(3):
            game.race_variation = layout
            game.start_race("Grip Tape")
            assert(game.racers.size() == 30 and game.built_variation == layout)
            var decor := game.board.get_node("ModularBrassAndSilkDressing") as Dressing
            assert(decor.station_batches.size() == 3 and decor.station_roots.size() == 6)
            game.set_graphics_quality(2)
            for i in decor.station_batches.size():
                var batch := decor.station_batches[i]
                var shape := batch.multimesh.mesh
                assert(shape is ArrayMesh and shape.get_surface_count() == 1 and
                    shape.get_faces().size() <= 850*3 and batch.material_override is ShaderMaterial)
                assert(batch.multimesh.instance_count == 2 and batch.get_child_count() == 0 and
                    batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
                if layout == 0:
                    assert(shape not in models)
                    models.append(shape)
                else:
                    assert(shape == models[(track-1)*3+i])
                for side in range(2):
                    var transform: Transform3D = decor.station_roots[i*2+side]
                    assert(is_equal_approx(transform.origin.z,Dressing.STATION_Z[i]))
                    for v: Vector3 in shape.get_faces():
                        assert(Vector2(v.x,v.z).length() <= Dressing.STATION_RADIUS+0.001)
                        var world: Vector3 = transform*v
                        var center: float = game.track_center_at(world.z)
                        assert(absf(world.x-center) >= 6.35,
                            "Scenery stays outside the real road and its clear chase corridor")
            game.set_graphics_quality(0)
            assert(not decor.visible)
            for i in decor.station_batches.size():
                assert(decor.station_batches[i].multimesh.mesh == Dressing.station_mesh(track,i),
                    "Economy must not keep the detailed model or draw its station")
            game.set_graphics_quality(1)
            assert(decor.visible and decor.station_batches[0].multimesh.mesh == models[(track-1)*3])
            game.return_to_menu()
    assert(models.size() == 6)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var dressing: Node3D = game.board.get_node_or_null(
        "ModularBrassAndSilkDressing")
    assert(is_instance_valid(dressing),"Course dressing is missing")
    assert(dressing.static_boxes.size() == 44,
        "Keep all 36 structural boxes, 6 flag staffs and 2 start/finish plates")
    assert(dressing.static_batch_instance_count() == 44,
        "All original decorative boxes must remain present in GPU batches")
    assert(dressing.static_batches.size() <= 12 and (
        dressing.static_batches.size() < dressing.static_boxes.size()/3),
        "Static dressing needs far fewer draw objects than legacy ornaments")
    for batch in dressing.static_batches:
        assert(batch is MultiMeshInstance3D and batch.multimesh != null,
            "Batches must be GPU-instanced rather than separate MeshInstance3D nodes")
        assert(batch.multimesh.instance_count > 0)
        assert(batch.material_override != null,
            "Per-material render groups must retain original brass/wood paint")
        assert(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
            "Decoration cannot create expensive per-item shadow maps")
    for box in dressing.static_boxes:
        var position: Vector3 = box["position"]
        var dimensions: Vector3 = box["size"]
        assert(dimensions.x > 0.0 and dimensions.y > 0.0 and dimensions.z > 0.0)
        assert(position.is_finite(),"Every original dressing position must remain finite")
    # Decoration is intentionally absent in Economy and returns in Balanced.
    # Ramps, guards and marble physics remain independent from its visibility.
    game.set_graphics_quality(0)
    assert(not dressing.visible,"Economy must cull decorative instances")
    game.set_graphics_quality(1)
    assert(dressing.visible,"Balanced must keep the full decorative presentation")
    game.start_race("Grip Tape")
    assert(game.racers.size() == game.MARBLE_COUNT,
        "Static decoration optimization may not drop any physical racers")
    assert(dressing.static_batch_instance_count() == 44)
    game.return_to_menu()
    _verify_stations(game)
    game.queue_free()
    for i in range(3):
        await process_frame
    print("STATIC_DRESSING_BATCH_PASS: 44 identical pieces, 36 safe authored station placements, material batches, culling, graphics presets, 30 racers")
    quit(0)
