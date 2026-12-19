extends "res://test/west_yifu_w04.gd"
## Deliberate SPACE+W threshold exercises; separate from the scored walking replay.
var trials:Array[Dictionary]=[]
func one_jump(from_n:float,inward:bool,look_pitch:float)->void:
    await local_go(0.,from_n,false,"jump takeoff %.2f"%from_n)
    aim(w04.rotation.y+(0. if inward else PI),look_pitch)
    var count:=0
    var hits:=0
    var peak:=0.
    var hard_cross:=false
    var clear_height:=99.
    var clamp_before:int=w04.camera_clamp_frames
    await step(5,false)
    key(KEY_W,true)
    await step(2,false)
    key(KEY_SPACE,true)
    await step(2,false)
    key(KEY_SPACE,false)
    for k in 61:
        await step(1,false)
        var local_q:=w04.to_local(actor.position)
        peak=maxf(peak,local_q.y)
        if absf(local_q.z-.82)<.34 and local_q.y>.22: hard_cross=true
        if absf(local_q.z-.82)<1.10 and absf(local_q.x)<1.29:
            count+=1
            var query:=PhysicsShapeQueryParameters3D.new()
            query.shape=probe
            query.collision_mask=1
            query.transform=Transform3D(Basis.IDENTITY,actor.camera.global_position)
            query.margin=.003
            var camera_local:=w04.to_local(actor.camera.global_position)
            clear_height=minf(clear_height,camera_local.y)
            var overlap:=actor.get_world_3d().direct_space_state.intersect_shape(query,1)
            if not overlap.is_empty():
                hits+=1
                print("OVERLAP k=",k," q=",local_q," qi=",w04.to_local(actor.get_global_transform_interpolated().origin),
                    " camera=",camera_local," arm=",actor.arm," pitch=",actor.pitch," collider=",overlap[0].collider.name,
                    " shape=",overlap[0].shape)
    key(KEY_W,false)
    await step(18,false)
    var zz:float=w04.to_local(actor.position).z
    var row:Dictionary={"from_n":from_n,"inward":inward,"pitch":look_pitch,"samples":count,"overlaps":hits,
        "peak_jump_y":peak,"cross_airborne":hard_cross,"move_to":zz,"clamp_frames":w04.camera_clamp_frames-clamp_before,
        "min_camera_y_near":clear_height,"grounded_at_end":actor.is_on_floor(),"camera_restored":is_equal_approx(actor.focus_height,1.96)}
    trials.append(row)
    print(JSON.stringify(row))
    ok(peak>.34 and count>8 and hard_cross and hits==0 and actor.is_on_floor() and        (zz<.3 if inward else zz>1.32) and is_equal_approx(actor.focus_height,1.96),
       "airborne lintel crossing %.2f to %.2f"%[from_n,zz])
func run()->void:
    probe.radius=.145
    await mount("mafangshan_west_yifu")
    last=actor.position
    w04=scene.campus.get_node("W04_YifuSouthFoyer")
    await speed_walk(Vector3(196.03,0.,-83.323),true,"main route 0")
    await speed_walk(Vector3(185.61,0.,-118.205),true,"main route 1")
    await speed_walk(Vector3(199.6,0.,-121.9),true,"main route 2")
    await speed_walk(Vector3(209.45,0.,-124.33),true,"main route 3")
    await speed_walk(Vector3(223.77466,0.,-129.9848),true,"main route 4")
    await local_go(0.,4.53,false,"canopy")
    await local_go(0.,1.87,false,"south door")
    await tap(KEY_E)
    await step(50,false)
    ok(w04.opened and w04.amount>.999,"door opened")
    await one_jump(1.73,true,-.14)
    await one_jump(-.13,false,.24)
    await one_jump(1.62,true,.24)
    await one_jump(-.05,false,-.14)
    await one_jump(1.73,true,-.70)
    await one_jump(-.13,false,-.70)
    ok(w04.camera_clamp_frames>0,"local pivot air clearance actually activated")
    var p:=OS.get_environment("WUT_WEST_QA")
    if not p.is_empty():
        DirAccess.make_dir_recursive_absolute(p)
        var f:=FileAccess.open(p.path_join("w04-jumps.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify({"passes":passes,"failures":fails,"trials":trials,"render_verified":false},"  "))
        f.close()
    await drop_scene()
    print("END W04 jumps passes=",passes," failures=",fails)
    quit(0 if fails==0 else 1)
