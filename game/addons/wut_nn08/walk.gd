extends "res://test/route.gd"
## Non-warping affected-area exercise: accepted crosswalk → canteen → two exterior edges.
var path_data:Array=[]
var wall_hits:Array=[]
var light_series:Array=[]
var max_step_m:=0.0
var outside_frames:=0
var footfalls:=0
var tried:=0
var boundary:=PackedVector2Array()
var contacts:Array=[]
var map_checks:=0
var full_path:=PackedFloat32Array()
func tick(n=1)->void:
    for i in n:
        var old:Vector3=p.position
        await super.tick(1)
        var xz:=Vector2(p.position.x,p.position.z)
        max_step_m=maxf(max_step_m,Vector2(old.x,old.z).distance_to(xz))
        if not Geometry2D.is_point_in_polygon(xz,boundary):outside_frames+=1
        if uptime%5==0:
            tried+=1
            if root.sound.terrain(p.position)<128:footfalls+=1
        full_path.append(p.position.x)
        full_path.append(p.position.z)

func rays()->void:
    var stage:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    var meta:Dictionary=root.campus.study
    for id in meta.shells:
        var row:Dictionary=meta.shells[id]
        var good:=0
        var count:=0
        for j in range(int(row.wall_rows[0]),int(row.wall_rows[1])):
            var cfg:Array=meta.colliders[j]
            var centre:=Vector3(cfg[0][0],1.40,cfg[0][2])
            var v:=Vector3.BACK.rotated(Vector3.UP,cfg[2])
            var q:=PhysicsRayQueryParameters3D.create(centre+.66*v,centre-.55*v,1)
            var hit:=stage.intersect_ray(q)
            if not hit.is_empty() and absf(hit.position.distance_to(centre)-float(cfg[1][2])*.5)<.012:
                good+=1
            count+=1
        check(count>0 and good==count,"exterior shell "+id+" %d/%d"%( [good,count] ))
        wall_hits.append([id,good,count])

func map_press()->void:
    key(KEY_M,true)
    Input.flush_buffered_events()
    for i in 3:await get_tree().process_frame
    key(KEY_M,false)
    Input.flush_buffered_events()
    for i in 2:await get_tree().process_frame

func check_page(idx:int)->void:
    var ui=root.guide
    ui.visible=true
    var before:Vector3=p.position
    await map_press()
    check(ui.page==ui.GUIDE and ui.tab==idx and get_tree().paused,"M opens expected page "+str(idx))
    var area:=Rect2(ui.map_origin,Vector2(ui.visible_map.width,ui.visible_map.height)*ui.map_scale)
    check(area.has_point(ui._xy(p.position.x,p.position.z)),"map includes avatar")
    check(ui.buttons.has("map1" if idx==0 else "hall14"),"legacy link active")
    await map_press()
    check(not get_tree().paused and ui.page==ui.WALK and before.distance_to(p.position)<.03,"M returns without moving")
    ui.visible=false
    map_checks+=1

func check_time()->void:
    var cache:Dictionary=root.campus.style_cache
    check(root.campus.contact_count==3 and cache.pavers.get_shader_parameter("ambient_field")==root.campus.ambient_field,"3 new contact crops bound")
    check(cache.pavers.get_shader_parameter("north_field")==root.campus.north_ambient,"NN07 street field unaffected")
    check(cache.glass.get_shader_parameter("sky_image")==root.lighting.sky_texture,"shared summer glass source")
    check(root.lighting.porch.size()==5,"NN07 three lamps plus two new spots")
    for id in [0,1,2,1]:
        root.lighting.set_time(id,true)
        await tick(4)
        var ok:=true
        var samples:Array=[]
        for n in [3,4]:
            var spot:SpotLight3D=root.lighting.porch[n]
            ok=ok and spot.visible==(id!=0) and (spot.light_energy>1.)==(id!=0)
            samples.append(spot.light_energy)
        var style_dusk:float=cache.glass.get_shader_parameter("dusk")
        var style_night:float=cache.glass.get_shader_parameter("night")
        check(ok and is_equal_approx(root.lighting.dusk,style_dusk) and is_equal_approx(root.lighting.night,style_night),"shared glass and canopy "+str(id))
        light_series.append([id,style_dusk,style_night,root.lighting.sun.light_energy,samples])

func outer_edge()->void:
    # Approach from the exterior of X's south-east face, then turn away to test shoulder occlusion.
    look(.055,-.043)
    await tick(5)
    key(KEY_W,true)
    await tick(75)
    key(KEY_W,false)
    await tick(16)
    var centre:=Vector2(p.position.x,p.position.z)
    var corners:Array=root.campus.study.shells.w1521189114.footprint
    var first:=Vector2(corners[2][0],corners[2][1])
    var second:=Vector2(corners[3][0],corners[3][1])
    var offset:=centre.distance_to(Geometry2D.get_closest_point_to_segment(centre,first,second))
    check(offset>.36 and offset<.49 and p.is_on_floor(),"south side stops capsule %.4f"%offset)
    look(-PI+.055,-.03)
    await tick(14)
    check(p.arm<.68,"camera arm contracts at wall %.4f"%p.arm)
    contacts.append([offset,p.arm,centre.x,centre.y])

func run(scene:Node)->void:
    root=scene
    p=root.player
    last=p.position
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    if not root.campus.applied:
        check(false,"pinned inputs")
        get_tree().quit(1)
        return
    for xy in root.campus.manifest.modes.plan.limits:boundary.append(Vector2(xy[0],xy[1]))
    await tick(22)
    var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_nn08/walk.json"))
    check(root.campus.nn_active and root.campus.additions.size()==2 and root.campus.lane_meshes.size()==3,"NN07 + NN08 models loaded")
    check(root.campus.manifest.boxes.size()==4527-6+root.campus.nn_data.boxes.size(),"same old box set except NN07 boundary diff")
    check(root.campus.manifest.posts.size()==5476-root.campus.study.post_remove.size()+root.campus.nn_data.posts.size(),"post count")
    check(p.is_on_floor() and p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.06,"historic crosswalk start")
    check(root.lighting.period==1,"evening opening")
    rays()
    for j in range(1,route.size()):
        var pt:Array=route[j]
        var name_here:String=pt[2]
        var ok:=await go(pt[0],pt[1],str(j)+" "+name_here)
        var paved:bool=root.sound.terrain(p.position)<128
        path_data.append([name_here,pt[0],pt[1],p.position.x,p.position.y,p.position.z,ok,paved,uptime])
        if not ok:break
        if not name_here.is_empty():check(paved,"hard surface "+name_here)
        if name_here=="dining":
            check(root.guide._locate(p.position)=="韵苑食堂","retained dining label")
            await check_time()
            await check_page(0)
        if name_here=="side":
            check(root.guide._locate(p.position)=="鉴湖 · 教学区","no invented west building name")
            await check_page(0)
        if name_here=="west":
            check(root.guide._locate(p.position)=="鉴湖 · 学海","map alias not promoted to campus name")
            await check_page(1)
        if name_here=="last":await outer_edge()
    check(path_data.size()==route.size()-1 and map_checks==3 and contacts.size()==1,"all tested addresses reached")
    check(distance>493. and distance<545. and falls==0 and outside_frames==0 and max_step_m<.12,"no teleport, exit or fall")
    check(float(footfalls)/maxi(tried,1)>.97,"paving ratio %.4f"%(float(footfalls)/maxi(tried,1)))
    var report:={"distance_m":distance,"ticks":uptime,"failures":failures,"falls":falls,"outside":outside_frames,"max_step":max_step_m,"wall_hits":wall_hits,"targets":path_data,"maps":map_checks,"contacts":contacts,"day_cycle":light_series,"terrain":[footfalls,tried],"samples":path_log}
    var trace:=FileAccess.open(dir.path_join("trace.xz32"),FileAccess.WRITE)
    trace.store_buffer(full_path.to_byte_array())
    trace.close()
    var result:=FileAccess.open(dir.path_join("walk.json"),FileAccess.WRITE)
    result.store_string(JSON.stringify(report))
    result.close()
    print("NN08 END failures=",failures," legs=",path_data.size()," m=",snappedf(distance,.001))
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
