extends "res://test/west_library.gd"
## Repeatable keyboard/physics-only isolated tests. No teleport on the scored route.
var w04:Node3D
var prev:=Vector3.ZERO
var yprev:=0.
var recording:=false
var yifu_trace:Array=[]
var crosses:=[0,0]
var no_ground:=0
var body_warps:=0
var edge_falls:=0
var camera_intersects:=0
var peak_frame:=0.
var footprint_samples:=0
var captured_samples:=0
var stage_secs:=0.
var checks_go:=0
var baseline_specific:={}
var probe:=SphereShape3D.new()

func step(n:=1,measure:=true)->void:
    for _j in n:
        await physics_frame
        if not measure:continue
        var at:Vector3=actor.position
        var hop:float=at.distance_to(last)
        travelled+=hop
        last=at
        ticks+=1
        if not recording:continue
        var q:Vector3=w04.to_local(at)
        var last_side:bool=prev.z>.82
        var now_side:bool=q.z>.82
        if now_side!=last_side and absf(q.x)<1.257:crosses[1 if now_side else 0]+=1
        if not actor.is_on_floor():no_ground+=1
        if hop>.155:body_warps+=1
        if at.y<-.13:edge_falls+=1
        peak_frame=maxf(peak_frame,hop)
        if q.z<4.65 and q.z> -6.31 and absf(q.x)<2.9 and ticks%8==0:
            captured_samples+=1
            var query:=PhysicsShapeQueryParameters3D.new()
            query.shape=probe
            query.collision_mask=1
            query.transform=Transform3D(Basis.IDENTITY,actor.camera.global_position)
            query.margin=.003
            if not actor.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
                camera_intersects+=1
        if ticks%18==0:
            yifu_trace.append([ticks,snappedf(q.x,.001),snappedf(q.y,.001),snappedf(q.z,.001)])
        prev=q
        yprev=at.y

func speed_walk(tgt:Vector3, fast:bool,tag:String)->bool:
    var end:=Vector2(tgt.x,tgt.z)
    var diff:=Vector2(actor.position.x,actor.position.z)-end
    var speed:=5.15 if fast else 1.37
    var tol:=.47 if fast else .22
    aim(atan2(diff.x,diff.y),-.037)
    await step(4)
    key(KEY_W,true)
    if fast:key(KEY_SHIFT,true)
    for i in int(diff.length()/speed*60.)+65:
        diff=Vector2(actor.position.x,actor.position.z)-end
        if diff.length()<tol:break
        if i%6==0:aim(atan2(diff.x,diff.y),-.037)
        await step()
    key(KEY_W,false)
    if fast:key(KEY_SHIFT,false)
    await step(11)
    var err:=end.distance_to(Vector2(actor.position.x,actor.position.z))
    var reliable:=err<.51 and actor.is_on_floor()
    checks_go+=1
    ok(reliable,"%s | foot error %.3f m"%[tag,err])
    return reliable

func local_go(x:float,z:float, fast:bool,tag:String)->bool:
    return await speed_walk(w04.to_global(Vector3(x,0.,z)),fast,tag)

func hit(a:Vector3,b:Vector3)->Dictionary:
    var p:=PhysicsRayQueryParameters3D.create(w04.to_global(a),w04.to_global(b),1)
    return actor.get_world_3d().direct_space_state.intersect_ray(p)

func drop_scene()->void:
    if is_instance_valid(scene):
        scene.prepare_departure()
        scene.queue_free()
        await process_frame
        await process_frame
        await process_frame

func mount(name:String)->void:
    scene=(load("res://"+name+".tscn") as PackedScene).instantiate()
    root.add_child(scene)
    actor=scene.player
    await step(28,false)

func run()->void:
    probe.radius=.145
    await mount("mafangshan_west_yifu")
    last=actor.position
    scene.hud.show() # Headless mode otherwise hides the regular player HUD.
    var m:Dictionary=scene.campus.data
    w04=scene.campus.get_node_or_null("W04_YifuSouthFoyer")
    ok(is_instance_valid(w04) and m.get("w04_entry",{}).get("uid","")=="w265390614","W04 exact pinned Y-only installation")
    if not is_instance_valid(w04):
        await drop_scene()
        quit(1)
        return
    ok(scene.testing and actor.test_mode and actor.is_on_floor(),"default Y route spawn and controls")
    ok(is_instance_valid(scene.campus.hall_side) and is_instance_valid(scene.campus.prism_hall) and \
       is_instance_valid(scene.campus.reading_foyer),"W01, W02 and W03 remain installed")
    ok(scene.campus.geometry_nodes.size()==7 and scene.campus.geometry_nodes[3].name=="yifu_body", "original seven mesh roles retained")
    ok(w04.get_children().filter(func(c):return str(c.name).begins_with("RoundCanopyPier")).size()==2,"two local round pillars retain canopy approach")
    var glyphs:=true
    for text:String in ["逸夫楼    ·    E 开门","游戏前厅 · 非实景","逸夫楼 · 南门入口"]:
        for k in text.length():
            if not w04.TYPE.has_char(text.unicode_at(k)):glyphs=false
    ok(glyphs,"all Chinese cue/foyer glyphs built in, no device font assumed")
    var depth_face:=hit(Vector3(0.,1.35,2.62),Vector3(0.,1.35,-1.8))
    ok(not depth_face.is_empty() and str(depth_face.collider.name).begins_with("W04Glass"),"default physical leaves block south threshold")
    await tap(KEY_E)
    await step(42)
    ok(not w04.opened and w04.amount==0.,"E cannot open at the street spawn")
    for lateral:float in [-.7,-.35,0.,.35,.7]:
        for dist:float in [2.44,1.36,.81,.1,-1.1,-2.8,-4.75,-5.79]:
            var ground:=hit(Vector3(lateral,.264,dist),Vector3(lateral,-.271,dist))
            if not ground.is_empty() and absf(ground.position.y)<.008:footprint_samples+=1
    ok(footprint_samples==40,"40 retained floor rays through south opening and bounded foyer")
    prev=w04.to_local(actor.position)
    travelled=0.
    ticks=0
    last=actor.position
    recording=true
    # Real existing campus path, approached in reverse along the established return leg.
    var outer:Array=[
        [196.03,-83.323],[185.61,-118.205],[199.6,-121.9],[209.45,-124.33],
        [223.77466,-129.9848]]
    var true_path:=true
    for i in outer.size():
        if not await speed_walk(Vector3(outer[i][0],0.,outer[i][1]),true,"street approach %d"%i):true_path=false
    if not await local_go(0.,4.53,false,"under original canopy"):true_path=false
    if not await local_go(0.,2.08,false,"actual center bay approach"):true_path=false
    await step(9)
    ok(w04.caption.visible and w04.caption.text=="逸夫楼    ·    E 开门","entrance prompt shown at actual gate")
    # Attempt to walk into the closed leaves, not just a raycast.
    aim(w04.rotation.y,-.05)
    key(KEY_W,true)
    await step(94)
    key(KEY_W,false)
    await step(10)
    var threshold_stop:float=w04.to_local(actor.position).z
    ok(threshold_stop>1.10 and threshold_stop<1.28 and actor.is_on_floor(),
       "closed live capsule stops in front of original threshold span")
    await tap(KEY_E)
    await step(49)
    ok(w04.opened and w04.amount>.999 and w04.transitions==1,"physical E fully moves two leaves")
    var ray_open:=0
    for h:float in [.36,1.35,2.47]:
        for t:float in [-1.08,-.74,0.,.74,1.08]:
            if hit(Vector3(t,h,2.01),Vector3(t,h,-1.08)).is_empty():ray_open+=1
    ok(ray_open==15,"open center has no hidden collision across 15 probes")
    ok(not hit(Vector3(1.53,1.38,1.83),Vector3(1.53,1.38,-1.25)).is_empty(),"side bay stays sealed")
    ok(not hit(Vector3(0.,3.06,1.58),Vector3(0.,3.06,-1.19)).is_empty(),"lintel remains solid")
    if not await local_go(0.,.38,false,"old threshold inward"):true_path=false
    if not await local_go(0.,-2.82,false,"same scene front hall"):true_path=false
    if not await local_go(0.,-5.45,false,"marked limited exhibition end"):true_path=false
    ok(w04.caption.visible and w04.caption.text=="游戏前厅 · 非实景","foyer identified as inferred")
    var back:=hit(Vector3(0.,1.,-5.85),Vector3(0.,1.,-6.83))
    ok(not back.is_empty() and back.collider.name=="YifuFoyerShell","rear partition prevents unknown corridors")
    if not await local_go(0.,-2.05,false,"quiet foyer return"):true_path=false
    if not await local_go(0.,.38,false,"continuous return through same portal"):true_path=false
    if not await local_go(0.,4.53,false,"outside below canopy, same exit"):true_path=false
    if not await local_go(0.,12.55,true,"return to original front path"):true_path=false
    await step(45)
    ok(w04.amount<.001,"clear exterior automatically closes without trapping")
    for j in range(outer.size()-2,-1,-1):
        if not await speed_walk(Vector3(outer[j][0],0.,outer[j][1]),true,"street return %d"%j):true_path=false
    if not await speed_walk(Vector3(198.14,0.,-76.22),false,"original street arrival again"):true_path=false
    recording=false
    var route_distance:=travelled
    var route_frames:=ticks
    ok(true_path and route_distance>150. and crosses==[1,1],"one continuous street–entrance–foyer–same exit round trip")
    ok(edge_falls==0 and body_warps==0 and no_ground==0 and scene.fall_resets==0 and peak_frame<.13,
       "no forced repositions, falls or ground loss along the scored route")
    ok(captured_samples>=80 and camera_intersects==0,"no camera-body sphere overlaps along scored threshold path")
    ok(actor.focus_height==1.96,"default chase camera outside remains unchanged")
    baseline_specific={"W01":is_instance_valid(scene.campus.hall_side),"W02":is_instance_valid(scene.campus.prism_hall),"W03":is_instance_valid(scene.campus.reading_foyer)}
    await drop_scene()
    await mount("mafangshan_west_luoying")
    var b:Dictionary=scene.campus.data
    ok(b.has("mw04") and not b.has("w04_entry") and not is_instance_valid(scene.campus.get_node_or_null("W04_YifuSouthFoyer")),
       "B route retains original closed Yifu and does not install this door")
    ok(is_instance_valid(scene.campus.prism_hall) and is_instance_valid(scene.campus.reading_foyer),"B still supplies W02/W03")
    await drop_scene()
    await mount("mafangshan_west_library")
    ok(not scene.campus.data.has("w04_entry") and is_instance_valid(scene.campus.hall_side) and \
       is_instance_valid(scene.campus.prism_hall) and is_instance_valid(scene.campus.reading_foyer),"number 6 old West foyer network remains intact")
    await drop_scene()
    var parent:=OS.get_environment("WUT_WEST_QA")
    if not parent.is_empty():
        DirAccess.make_dir_recursive_absolute(parent)
        var f:=FileAccess.open(parent.path_join("w04-route.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify({"route_m":route_distance,"scored_frames":route_frames,"crossings_in_out":crosses,
          "walk_stops":checks_go,"max_frame_m":peak_frame,"falls":edge_falls,"airborne":no_ground,
          "warps":body_warps,"closed_capsule_stop_q":threshold_stop,"ground_probes":footprint_samples,
          "open_rays":ray_open,"camera_probes":captured_samples,"camera_overlaps":camera_intersects,
          "existing_west_entries_loaded":baseline_specific,"passes":passes,"failures":fails,"trace":yifu_trace,
          "display":DisplayServer.get_name(),"engine":Engine.get_version_info().string,"gpu_verified":false},"  "))
        f.close()
    print("END W04 passes=",passes," failures=",fails," route=",route_distance," frames=",route_frames," camera=",captured_samples," / ",camera_intersects)
    quit(0 if fails==0 else 1)
