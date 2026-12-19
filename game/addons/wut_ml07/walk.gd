extends "res://test/route.gd"
## A single traversal of the connected path graph with minimal repeated links.
## After the scene's initial spawn there is no position, velocity or yaw assignment.
var body_trace:=PackedFloat32Array()
var borders:=PackedVector2Array()
var targets:Array=[]
var wall_rays:Array=[]
var contacts:Array=[]
var paintings:Array=[]
var map_points:Array=[]
var off_ground:=0
var out_frames:=0
var max_step:=0.
var peak:=0.
var paved:=0
var sound_frames:=0
var lamp_groups:=0

func tick(n=1)->void:
    for i in n:
        var before:=Vector2(p.position.x,p.position.z)
        await super.tick(1)
        var h:=Vector2(p.position.x,p.position.z)
        max_step=maxf(max_step,h.distance_to(before))
        if not Geometry2D.is_point_in_polygon(h,borders):out_frames+=1
        if uptime>=22 and not p.is_on_floor():off_ground+=1
        peak=maxf(peak,p.position.y)
        if p.position.z<128.:
            sound_frames+=1
            if root.sound.terrain(p.position)<128:paved+=1
        body_trace.append(p.position.x)
        body_trace.append(p.position.y)
        body_trace.append(p.position.z)
        body_trace.append(1. if p.is_on_floor() else 0.)

func ray_group(key_name:String,from_row:int,to_row:int)->void:
    var stage:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    var success:=0
    for j in range(from_row,to_row):
        var row:Array=root.campus.study.shapes[j]
        var centre:=Vector3(row[0][0],row[0][1],row[0][2])
        if row[3]==2:centre.y=1.37
        var normal:=Vector3.BACK.rotated(Vector3.UP,row[2])
        var half:=float(row[1][2])*.5
        var q:=PhysicsRayQueryParameters3D.create(centre+normal*(half+.23),centre-normal*(half+.23),int(row[3]))
        var hit:=stage.intersect_ray(q)
        var passed:bool=not hit.is_empty() and absf(hit.position.distance_to(centre)-half)<.019
        if passed:success+=1
        else:print("UNMATCHED ",key_name," at ",j," ",str(centre)," hit ",hit.get("position","-"))
    wall_rays.append([key_name,success,to_row-from_row])
    check(success==to_row-from_row and success>0,"wall rays "+key_name+" %d/%d"%[success,to_row-from_row])

func verify_solid()->void:
    var meta:Dictionary=root.campus.study
    for id in meta.shells:
        var q:Array=meta.shells[id].wall_range
        ray_group(id,int(q[0]),int(q[1]))
    ray_group("bridge-guards",0,6)
    ray_group("garden-perimeter",int(meta.outer_rows[0]),int(meta.outer_rows[1]))
    var stage:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    var passed:=0
    for i in 91:
        var row:Array=meta.new_posts[i]
        var centre:=Vector3(row[0],.66,row[1])
        var q:=PhysicsRayQueryParameters3D.create(centre+.31*Vector3.BACK,centre-.31*Vector3.BACK,1)
        var hit:=stage.intersect_ray(q)
        if not hit.is_empty() and absf(hit.position.distance_to(centre)-.125)<.022:passed+=1
    wall_rays.append(["metal-posts",passed,91])
    check(passed==91,"retained bollard rays "+str(passed)+"/91")

func tap(code:Key)->void:
    key(code,true)
    Input.flush_buffered_events()
    for i in 3:await get_tree().process_frame
    key(code,false)
    Input.flush_buffered_events()
    for i in 2:await get_tree().process_frame

func chart(title:String)->void:
    var guide=root.guide
    await tap(KEY_M)
    var result:bool=guide.tab==9 and guide.page==2 and get_tree().paused
    check(result,"M chart "+title)
    map_points.append([title,guide.tab,guide._locate(p.position),guide.streets_xz.size(),guide.water_xz.size()])
    if title=="crest":
        for id in [2,0,1]:
            await tap(KEY_L)
            var opacity:float=root.lighting.mini_lamps.front().light_energy
            var material:ShaderMaterial=root.campus.style_cache.gongfen
            var phase:float=material.get_shader_parameter("midnight")
            var tint:float=material.get_shader_parameter("late")
            var ok:bool=(id==root.lighting.period and (phase>.95)==(id==2) and (tint>.95)==(id!=0) and (opacity>.01)==(id!=0))
            paintings.append([id,phase,tint,opacity])
            check(ok,"real L-key time state "+str(id))
        for active in [false,true]:
            await tap(KEY_F7)
            var bloom:ShaderMaterial=root.campus.style_cache.lve
            check(root.lighting.cinematic==active and bloom.get_shader_parameter("film")==active,"F7 bloom profile "+str(active))
    await tap(KEY_M)
    check(not get_tree().paused and guide.page==0,"M back "+title)

func hold_solid(axis:Vector2,wall:Vector2,stand_off:float,title:String)->void:
    var origin:=Vector2(p.position.x,p.position.z)
    var normal:=axis.normalized()
    look(atan2(-normal.x,-normal.y),-.061)
    await tick(5)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    await tick(80)
    key(KEY_W,false)
    key(KEY_SHIFT,false)
    await tick(15)
    var actual:=Vector2(p.position.x,p.position.z)
    var gap:float=(wall-actual).dot(normal)
    var gain:=actual.distance_to(origin)
    contacts.append([title,origin.x,origin.y,actual.x,actual.y,gap,gain])
    check(gain>2.5 and absf(gap-stand_off)<.082 and p.is_on_floor(),"W + Shift held at "+title+" %.3fm"%gap)
    await go(origin.x,origin.y,title+" retreat")

func run(scene:Node)->void:
    root=scene
    p=root.player
    last=p.position
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://ml07"
    DirAccess.make_dir_recursive_absolute(dir)
    for xz in root.campus.manifest.modes.plan.limits:borders.append(Vector2(xz[0],xz[1]))
    await tick(25)
    var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_ml07/walk.json"))
    var cfg:Dictionary=root.campus.study
    var site=root.campus
    check(site.applied and site.models.size()==4,"selected Hub11 data and all new scene blocks")
    check(site.sprigs.size()==3 and root.lighting.mini_lamps.size()==9,"flower batches + bridge and marker fill lights")
    for k in cfg.blossoms:
        check(site.sprigs[k]==cfg.blossoms[k].size() and site.style_cache.has(k),"instances "+k)
    check(site.manifest.boxes.size()==4527-3+cfg.shapes.size(),"legacy boxes minus three cuts plus new edges")
    check(site.manifest.posts.size()==5476-cfg.removed_posts.size()+cfg.new_posts.size(),"new trunk support")
    check(site.manifest.tris.size()==50364+int(cfg.floor_bytes)/4,"hill and bridge in shared terrain")
    check(p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.06 and p.is_on_floor(),"old lakeside departure")
    check(root.lighting.period==1,"golden hour start")
    verify_solid()
    await chart("lake")
    for j in range(1,route.size()):
        var target:Array=route[j]
        var ok:=await go(target[0],target[1],str(j)+" "+str(target[2]))
        targets.append([j,p.position.x,p.position.y,p.position.z,uptime,ok])
        if not ok:break
        if target[2]=="bridge-west":
            check(absf(p.position.y-2.034)<.05,"west raised deck")
            await hold_solid(Vector2.LEFT,Vector2(-921.31,161.38),.385,"deck")
        if target[2]=="bridge-east":
            check(absf(p.position.y-2.034)<.05,"east raised deck")
        if absf(target[0]+829.592)<.01:
            check(p.position.y>6.2 and p.in_park() and root.guide._locate(p.position)=="梅岭","crest and current campus")
            await chart("crest")
        if target[0]> -663.:
            await hold_solid(Vector2(1.861,-3.194),Vector2(-660.851,-6.302),.400,"east")
    check(targets.size()==route.size()-1 and map_points.size()==2 and contacts.size()==2,"all legs, contacts and map checks")
    check(falls==0 and out_frames==0 and max_step<.128 and off_ground==0,"no warp, fall or off-ground frame after settling")
    check(distance>2300. and distance<2435. and peak>6.25,"traverse hill and surrounding paths")
    check(p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.68,"same lakeside return")
    check(float(paved)/maxi(sound_frames,1)>.955,"meiling hard path ratio %.4f"%(float(paved)/maxi(sound_frames,1)))
    var report:={"distance_m":distance,"ticks":uptime,"failures":failures,"falls":falls,"outside":out_frames,"offground":off_ground,"peak":peak,"max_step":max_step,"walls":wall_rays,"targets":targets,"maps":map_points,"contacts":contacts,"lighting":paintings,"hard":[paved,sound_frames],"sprigs":site.sprigs,"renderer":DisplayServer.get_name(),"engine":Engine.get_version_info().string}
    var trace:=FileAccess.open(dir.path_join("trace.xyzf32"),FileAccess.WRITE)
    trace.store_buffer(body_trace.to_byte_array())
    trace.close()
    var result:=FileAccess.open(dir.path_join("walk.json"),FileAccess.WRITE)
    result.store_string(JSON.stringify(report))
    result.close()
    print("ML07 END failures=",failures," legs=",targets.size()," m=",snappedf(distance,.001)," off=",off_ground," outside=",out_frames)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
