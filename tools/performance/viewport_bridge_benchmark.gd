extends SceneTree
## Frozen, matched native viewport captures on the actual first obstacle
## and bridge return for all three circuits. Submission counters, not FPS.
## MR_COMPARE_CULL=yes captures the same candidate scene full, then culled.
## MR_COMPARE_PAINT=yes compares the two lane paint batches in a frozen
## scene, including the final straight. MR_PAINT_LAYOUT=0/1/2 (default 0).
## MR_COMPARE_SURFACE=yes compares the road with only rear culling against
## rear plus far culling in the real counter, start, bridge and finish views.
## Both modes accept MR_PAINT_LAYOUT to choose the rematch.
const ROUTE=preload("res://scripts/shortcut_route.gd")
var game
var out: String
var quality:=0
var prof_tag: String

func _initialize() -> void: call_deferred("_capture")

func _capture() -> void:
    out = OS.get_environment("MR_OUT")
    var raw_quality := OS.get_environment("MR_QUALITY")
    if not OS.has_feature("linux") or DisplayServer.get_name() == "headless" or (
            not raw_quality in ["0","1","2"]) or not out.is_absolute_path() or (
            OS.get_environment("XDG_DATA_HOME").simplify_path() != out.path_join("data").simplify_path() or
            OS.get_environment("XDG_CONFIG_HOME").simplify_path() != out.path_join("config").simplify_path()):
        printerr("Requires a Linux viewport, absolute MR_OUT, MR_QUALITY=0/1/2 and isolated XDG data/config")
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        printerr("Cannot create output directory")
        quit(2)
        return
    quality = int(raw_quality)
    root.size=Vector2i(960,540)
    game=load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    game.career.unlocked=3
    var compare_paint := OS.get_environment("MR_COMPARE_PAINT") == "yes"
    var compare_surface := OS.get_environment("MR_COMPARE_SURFACE") == "yes"
    var requested_layout := OS.get_environment("MR_PAINT_LAYOUT")
    if (compare_paint and compare_surface) or (
            (compare_paint or compare_surface) and not requested_layout in ["","0","1","2"]):
        quit(2)
        return
    var layout := int(requested_layout) if compare_paint or compare_surface else 0
    for biome in range(3):
        paused=false
        game.return_to_menu()
        assert(game.set_track(biome))
        game.race_variation=layout
        game.set_graphics_quality(quality)
        game.ui.menu_quick_race.pressed.emit()
        # A first visit to a layout draws a preparation frame before
        # reconstructing the board. Wait for the real countdown state.
        for frame in range(12):
            if game.race_state=="COUNTDOWN":break
            await process_frame
        if game.race_state!="COUNTDOWN" or game.racers.size()!=30 or game.cam_mode!=0:
            printerr("Could not start layout %d on circuit %d"%[layout,biome])
            quit(2)
            return
        for typename in ["GPUParticles3D","CPUParticles3D"]:
            for n in game.find_children("*",typename,true,false): n.hide()
        if compare_surface:
            paused=true
            game._update_camera(1.0/60,true)
            prof_tag="%d-grid"%biome
            if not await _compare_surface():
                quit(3)
                return
            paused=false
        game.countdown=.008
        game._process(1.0/60)
        assert(game.race_state=="RACING")
        for racer in game.racers: racer.freeze=true
        paused=true
        var obstacle_z: float=game.first_obstacle_entry_z
        assert(is_finite(obstacle_z))
        var rows := [["first",obstacle_z+1.5,2.4,false],["bridge_return",float(ROUTE.EXIT_Z)+3.6,13.4,true]]
        if compare_paint or compare_surface:rows.append(["last_sprint",-173.3,53.0,false])
        for row in rows:
            var z0: float=row[1]
            var on_branch: bool=row[3]
            for i in range(game.racers.size()):
                var racer = game.racers[i]
                var rank: int=i if racer!=game.player else 0
                var z: float=z0+(2.1-float(rank/5)*1.46 if racer!=game.player else 0.0)
                var x: float=game.track_center_at(z)
                if racer!=game.player: x+=(float(rank%5)-2.0)*1.39
                var pose:=Vector3(x,game.height_at(z)+.39,z)
                if on_branch and (racer==game.player or rank<10):
                    pose=game.shortcut_route.point_at(z)+Vector3((0.55 if rank%2 else -0.55) if racer!=game.player else 0.0,.48,0.0)
                racer.global_position=pose
                racer.linear_velocity=Vector3(0,0,-18)
            game.race_time=row[2]
            game.race_moments.reset_round()
            game._update_showroom_lamps(z0)
            game._update_camera(1.0/60,true)
            game.marble_detail_refresh=0.0
            game._update_marble_detail(1.0/60)
            game.rival_render.refresh(game.racers,game.camera)
            if game.contact_shadows.visible: game.contact_shadows.update_shadows()
            game.race_moments.tick(.13)
            game.ui.label_timer=1.0
            game.ui.update_hud()
            prof_tag="%d-%s"%[biome,row[0]]
            if compare_paint:
                if not await _compare_paint():
                    quit(3)
                    return
                continue
            if compare_surface:
                if not await _compare_surface():
                    quit(3)
                    return
                continue
            var world: Node3D
            for node in game.board.get_children():
                if node.name.begins_with("World_"):
                    world = node
                    break
            if is_instance_valid(world) and world.has_method("_pack_foreground"):
                world.set_process(false)
                var full: int = (1<<world._foreground_limit)-1
                world._pack_foreground(full)
                if OS.get_environment("MR_COMPARE_CULL") == "yes":
                    await capture_frame(prof_tag+"-full")
                var before: int = world.near_forms.multimesh.visible_instance_count
                world._process(0.0)
                var after: int = world.near_forms.multimesh.visible_instance_count
                print("MR_CULL_INSTANCES ",prof_tag," ",before," to ",after," far=",game.camera.far)
            await capture_frame(prof_tag)
    print("MR_ROUTE_NATIVE_PASS")
    game.queue_free()
    paused=false
    await process_frame
    quit()

func _compare_paint() -> bool:
    var art=game.board.get_node("PolishedToyDetails")
    if art._paint_batches.size()!=2:return false
    art.set_process(false)
    art._update_rivet_visibility(game)
    var retained:Vector2i=art._paint_range
    art._set_paint_range(0,art.TRACK_LENGTH)
    await capture_frame(prof_tag+"-full")
    art._update_rivet_visibility(game)
    if art._paint_range!=retained:return false
    print("MR_PAINT ",prof_tag," ",art._paint_range," ",
        art._paint_batches.map(func(entry):return [entry.groups.size(),entry.node.multimesh.visible_instance_count]))
    for entry in art._paint_batches:
        var mm:MultiMesh=entry.node.multimesh
        var source:PackedFloat32Array=entry.source
        var groups:PackedInt32Array=entry.groups
        var actual:=mm.buffer
        var offset:=0
        for i in groups.size():
            if groups[i]<retained.x or groups[i]>=retained.y:continue
            if actual.slice(offset,offset+16)!=source.slice(i*16,(i+1)*16):return false
            offset+=16
        if mm.visible_instance_count*16!=offset:return false
    await capture_frame(prof_tag)
    game.cam_mode=2
    art._update_rivet_visibility(game)
    if art._paint_range!=Vector2i(0,art.TRACK_LENGTH):return false
    for entry in art._paint_batches:
        if entry.node.multimesh.buffer!=entry.source:return false
    game.cam_mode=0
    return true

func _compare_surface() -> bool:
    var art=game.track_surface
    art.set_process(false)
    art._process(0.0)
    var rear: int=art._culled_through
    var far: int=art._far_section
    art._set_visible_sections(rear)
    await capture_frame(prof_tag+"-full")
    art._process(0.0)
    if art._culled_through!=rear or art._far_section!=far:return false
    var omitted:=0
    var retained:=0
    for i in art.batches.size():
        var pool: MultiMesh=art.batches[i].multimesh
        var stride: int=art._batch_strides[i]
        var offset: int=art._batch_buffer_starts[i]
        var count:=pool.visible_instance_count if pool.visible_instance_count>=0 else pool.instance_count
        var source: PackedFloat32Array=art._batch_sources[i]
        if pool.buffer.slice(0,count*stride)!=source.slice(offset*stride,(offset+count)*stride):
            return false
        omitted+=offset
        retained+=count
    print("MR_ROAD_WINDOW ",prof_tag," rear=",rear," far=",far," omitted=",omitted," retained=",retained)
    await capture_frame(prof_tag)
    game.cam_mode=2
    art._process(0.0)
    if art._culled_through!=-1 or art._far_section!=-1:return false
    for i in art.batches.size():
        var pool: MultiMesh=art.batches[i].multimesh
        if pool.visible_instance_count!=-1 or pool.buffer!=art._batch_sources[i]:return false
    game.cam_mode=0
    return true

func capture_frame(label: String) -> void:
    var columns: Array=[]
    for frame in range(4):
        await process_frame
        await RenderingServer.frame_post_draw
        var mat: Array=[]
        for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_TYPE_CANVAS]:
            var sample: Array=[]
            for info in [Viewport.RENDER_INFO_OBJECTS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME]:
                sample.append(root.get_render_info(pass_type,info))
            mat.append(sample)
        if frame>=2: columns.append(mat)
    assert(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK)
    print("MR_ROUTE ",JSON.stringify({"quality":quality,"pose":label,"camera":str(game.camera.global_transform),"fov":game.camera.fov,"count":game.racers.size(),"player":str(game.player.position),"pack":game.race_moments.nearby_pack_count,"draws":columns}))
