extends "res://test/route.gd"
## WTZ01 regression: menu entry, uninterrupted character-physics laps and safety edge.
var measuring := false
var scored_frames := 0
var off_floor := 0
var jumps := 0
var max_step := 0.
var road_frames := 0
var provenance_crossings := [0,0]
var previous_side := false
var seam_z := 1293.93
var chord_max := 0.
var stopped_checks := 0
var stops_seen: Array = []
var route_outline := PackedVector2Array()

func tick(n=1) -> void:
    for _i in n:
        await get_tree().physics_frame
        var now: Vector3 = p.position
        if measuring:
            var dd := now.distance_to(last)
            distance += dd
            max_step = maxf(max_step,dd)
            scored_frames += 1
            if not p.is_on_floor():off_floor += 1
            if dd>.16:jumps += 1
            if now.y<-.15:falls += 1
            if now.z>1301.92:road_frames += 1
            var side := now.z > seam_z
            if side != previous_side and now.x > -948.55 and now.x < -941.30:
                provenance_crossings[0 if side else 1] += 1
            previous_side = side
            if uptime % 12 == 0:
                path_log.append([uptime,snappedf(now.x,.001),snappedf(now.y,.001),snappedf(now.z,.001)])
        last = now
        uptime += 1

func walk_to(target: Array, speed_up: bool, tag: String) -> bool:
    var there := Vector2(target[0],target[1])
    var n := Vector2(p.position.x,p.position.z)
    var d := there-n
    var tol := .49 if speed_up else .22
    look(atan2(-d.x,-d.y),-.065)
    await tick(4)
    key(KEY_W,true)
    if speed_up:key(KEY_SHIFT,true)
    var velocity := 4.90 if speed_up else 1.30
    var frames := int(d.length()*60./velocity) + 60
    for i in frames:
        d = there-Vector2(p.position.x,p.position.z)
        if d.length() < tol:break
        if i % 5 == 0:
            look(atan2(-d.x,-d.y),-.065)
        await tick()
    key(KEY_W,false)
    if speed_up:key(KEY_SHIFT,false)
    await tick(12 if speed_up else 8)
    var miss := there.distance_to(Vector2(p.position.x,p.position.z))
    chord_max = maxf(chord_max,miss)
    var ok: bool = miss < .55 and p.is_on_floor()
    check(ok,"%s  %.3f m miss | %s"%[tag,miss,str(p.position)])
    stopped_checks += 1
    stops_seen.append([tag,p.position.x,p.position.y,p.position.z])
    return ok

func ray(a: Vector3,b: Vector3,mask: int) -> Dictionary:
    return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func run(scene: Node) -> void:
    root = scene
    p = root.player
    dir = OS.get_environment("WHUT_QA_DIR")
    assert(not dir.is_empty())
    DirAccess.make_dir_recursive_absolute(dir)
    last = p.position
    await tick(28)
    var d: Dictionary = root.campus.manifest.modes.get("wtz01",{})
    check(not d.is_empty(),"exact overlay loaded")
    if d.is_empty():
        await drain_test_audio()
        get_tree().quit(1)
        return
    root.guide.visible = true
    root.guide.open(root.guide.GUIDE)
    root.guide.activate("tab7")
    await get_tree().process_frame
    await get_tree().process_frame
    var chip: Rect2 = root.guide.buttons.get("wenzhi01",Rect2())
    check(chip.size.x>20. and root.guide.button_at(chip.get_center())=="wenzhi01","real M / 体育中心 map chip target")
    # Same input callback as a mouse click; one initial spawn only, before scoring.
    if chip.size.x > 20.:
        var press := InputEventMouseButton.new()
        press.device = 17
        press.position = chip.get_center()
        press.global_position = press.position
        press.button_index = MOUSE_BUTTON_LEFT
        press.pressed = true
        root.guide._input(press) # Headless provides already-local coordinates.
    await tick(25)
    var landing: bool = Vector2(p.position.x,p.position.z).distance_to(Vector2(d.inner_start[0],d.inner_start[1]))<.25 and p.is_on_floor()
    check(landing,"map landing stays inside original scope "+str(p.position))
    check(root.guide.page == root.guide.WALK and root.guide._active_tab()==7,"map closed into the current sports zone")
    if not landing:
        await drain_test_audio()
        get_tree().quit(1)
        return
    var models: Node = root.campus.get_node_or_null("WenzhiGateForecourt")
    check(is_instance_valid(models),"apron surface root visible after import")
    if is_instance_valid(models):
        var mi := models.get_node_or_null("ApronPavers") as MeshInstance3D
        check(mi != null and mi.mesh != null and mi.mesh.get_surface_count()==1,"one tessellated apron surface")
        var sign: Label3D = models.get_node("ProtectedEdgeLabel")
        var covered := true
        for k in sign.text.length():
            if not sign.font.has_char(sign.text.unicode_at(k)):covered=false
        for phrase in ["当前位置   ·   卓越门 · 文治街门前步道", root.guide.WTZ_HINT, root.guide.note]:
            var local: Font = root.guide._local_label_font(phrase)
            for at in phrase.length():
                if not local.has_char(phrase.unicode_at(at)):covered=false
        check(covered,"Chinese sign, help, toast and route label have all glyphs on a clean machine")
        if mi != null and mi.mesh != null:
            check(mi.mesh.get_aabb().size.x>20.,"installed surface is not a point substitute")
    var spine: Array = d.forward_path
    var misses := 0
    var stone_misses := 0
    var max_floor := 0.
    for i in range(1,spine.size()):
        var a: Vector2 = Vector2(spine[i-1][0],spine[i-1][1])
        var b: Vector2 = Vector2(spine[i][0],spine[i][1])
        for j in range(9):
            var v: Vector2 = a.lerp(b,float(j)/8.)
            var hit := ray(Vector3(v.x,1.02,v.y),Vector3(v.x,-.60,v.y),1)
            if (root.sound.terrain(Vector3(v.x,0.,v.y)) & 128) != 0:stone_misses += 1
            if hit.is_empty():misses+=1
            else:max_floor=maxf(max_floor,absf(hit.position.y))
    check(misses==0 and max_floor<.017,"54 retained-surface rays, peak floor error %.5f m"%max_floor)
    check(stone_misses==0,"material and footsteps match on all 54 retained floor samples")
    check(ray(Vector3(-944.6,1.,1291.9),Vector3(-944.6,1.,1295.2),2).is_empty(),"old boundary has a capsule-wide specific opening")
    check(not ray(Vector3(-930.,1.,1291.9),Vector3(-930.,1.,1296.2),2).is_empty(),"vehicle approach stays closed")
    check(not ray(Vector3(-958.,1.,1291.9),Vector3(-958.,1.,1295.1),2).is_empty(),"west pavilion rear separator is unchanged")
    previous_side = p.position.z > seam_z
    measuring = true
    var path_ok := true
    for speed in [false,true]:
        for direction in [false,true]:
            var points: Array = spine.duplicate()
            if direction:points.reverse()
            for j in range(1,points.size()):
                if not await walk_to(points[j],speed,("run " if speed else "walk ")+("return " if direction else "out ")+str(j)):
                    path_ok = false
                    break
            if not path_ok: break
            if not direction:
                check(root.guide._locate(p.position)=="卓越门 · 文治街门前步道","in-game location identifies the new apron")
            else:
                check(p.position.z<1291. and p.is_on_floor(),"return lands safely inside original map edge")
        if not path_ok:break
    measuring = false
    check(path_ok and stopped_checks==24,"two uninterrupted outward/return laps")
    check(provenance_crossings==[2,2],"exact old-boundary transitions on foot: "+str(provenance_crossings))
    check(max_step < .125 and jumps==0 and off_floor==0 and falls==0 and road_frames==0,
          "no airborne/respawn frames, max frame movement %.4f m"%max_step)
    if path_ok:
        for i in range(1,6):
            if not await walk_to(spine[i],false,"safety approach "+str(i)):
                break
        var heading := PI
        look(heading,-.065)
        await tick(5)
        key(KEY_W,true)
        key(KEY_SHIFT,true)
        await tick(73)
        key(KEY_W,false)
        key(KEY_SHIFT,false)
        await tick(12)
        var bump: Vector3 = p.position
        check(bump.z>1300.90 and bump.z<1301.77 and p.is_on_floor(),"sprint stopped on campus side of curb")
        key(KEY_SPACE,true)
        key(KEY_W,true)
        await tick(2)
        key(KEY_SPACE,false)
        await tick(50)
        key(KEY_W,false)
        await tick(24)
        check(absf(p.position.z-bump.z)<.11 and p.is_on_floor(),"jump cannot bypass closed traffic edge")
        check(not ray(Vector3(-962.,1.3,1300.15),Vector3(-962.,1.3,1306.),2).is_empty(),"curb barrier physical, independent of signage")
        look(0.,-.068)
        await tick(8)
        check((p.camera.global_position-p.position).length()<7.1 and is_finite(p.camera.global_position.y),"camera remains in valid rig range")
    var file := FileAccess.open(dir.path_join("wtz01-route.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({
          "scored_route_m":distance,"scored_frames":scored_frames,"off_floor":off_floor,
          "drops":falls,"warps":jumps,"road_frames":road_frames,"max_physics_step_m":max_step,
          "boundary_crossings":provenance_crossings,"worst_stop_error_m":chord_max,"floor_ray_misses":misses,
          "scored_out_and_back_laps":2 if path_ok else 0,"stop_log":stops_seen,"trace":path_log,"failures":failures
    }))
    file.close()
    print("END WTZ01 failures=",failures," scored_m=%.3f"%distance," ticks=",scored_frames," baseline_crossings=",provenance_crossings)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
