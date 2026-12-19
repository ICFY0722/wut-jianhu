extends "res://addons/wut_nn08/walk.gd"
## One keyboard-driven route; real inherited walking, map events and camera, no relocation.
var views:Array=[]
var fence_test:Array=[]
var grades:Array=[]

func _contact(id:String)->void:
    var row:Array=root.campus.road.shells[id].footprint
    var a:=Vector2(row[0][0],row[0][1])
    var b:=Vector2(row[1][0],row[1][1])
    var outward:=Vector2(a.y-b.y,b.x-a.x).normalized()*-1.
    var heading:=atan2(outward.x,outward.y)
    look(heading,-.01)
    await tick(5)
    key(KEY_W,true)
    await tick(79)
    key(KEY_W,false)
    await tick(12)
    var at:=Vector2(p.position.x,p.position.z)
    var closest:=Geometry2D.get_closest_point_to_segment(at,a,b)
    var gap:float=(at-closest).dot(outward)
    check(absf(gap-.403)<.032 and p.is_on_floor(),"wall capsule "+id+" "+str(gap))
    look(heading+PI,-.01)
    await tick(13)
    check(p.arm<.68 and not p.visual.visible,"shoulder camera retracts "+id+" "+str(p.arm))
    contacts.append([id,gap,p.arm,at.x,at.y])

func _check_fence()->void:
    look(PI,-.02)
    await tick(5)
    key(KEY_W,true)
    await tick(72)
    var edge:Vector3=p.position
    key(KEY_SPACE,true)
    await tick(2)
    key(KEY_SPACE,false)
    var highest:=0.
    var farthest:float=edge.z
    for frame in 53:
        await tick(1)
        highest=maxf(highest,p.position.y)
        farthest=maxf(farthest,p.position.z)
    key(KEY_W,false)
    await tick(14)
    check(absf(edge.z-183.10)<.043 and highest>.65 and farthest<183.15 and p.is_on_floor(),"old rail stops run and jump")
    fence_test=[edge.x,edge.z,highest,farthest,p.position.z]

func _ray_walls()->void:
    var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    var data:Dictionary=root.campus.road
    for id in data.shells:
        var rows:Array=data.shells[id].wall_rows
        var count:=0
        for i in range(int(rows[0]),int(rows[1])):
            var cfg:Array=data.colliders[i]
            var centre:=Vector3(cfg[0][0],1.4,cfg[0][2])
            var v:=Vector3.BACK.rotated(Vector3.UP,cfg[2])
            var result:=space.intersect_ray(PhysicsRayQueryParameters3D.create(centre+.64*v,centre-.44*v,1))
            if not result.is_empty() and absf(result.position.distance_to(centre)-.118)<.008:count+=1
        wall_hits.append([id,count])
        check(count==4,"layer 1 wall ray "+id+" "+str(count)+"/4")

func _view(id:String,shift:float)->void:
    var data:Dictionary=root.campus.road
    var r:Array=data.colliders[int(data.shells[id].wall_rows[0])]
    var out_dir:=Vector3.BACK.rotated(Vector3.UP,r[2])
    var along:=Vector3.RIGHT.rotated(Vector3.UP,r[2])
    var mid:=Vector3(r[0][0],2.42,r[0][2])+shift*along
    var aim:Vector3=mid-p.position
    look(atan2(-aim.x,-aim.z),.03)
    await tick(19)
    var eye:Vector3=p.camera.global_position
    var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    var hits:=0
    var measures:Array=[]
    for sideways in [-1.,0.,1.]:
        var target:Vector3=mid+float(sideways)*along
        var cast:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target-.21*out_dir,1))
        var cosine:float=(-p.camera.global_basis.z).dot(eye.direction_to(target))
        var depth:=0.
        if not cast.is_empty():depth=(cast.position-target).dot(out_dir)
        if absf(depth-.118)<.008 and cosine>cos(deg_to_rad(24.)):hits+=1
        measures.append([target.x,target.y,target.z,depth,cosine])
    views.append([id,[eye.x,eye.y,eye.z],hits,measures])
    check(hits==3,"camera has direct physical wall view "+id+" "+str(hits)+"/3")
    check(root.guide._locate(p.position)=="鉴湖路 · 外形未验" or p.position.z<169.5,"no invented building identity "+id)

func _check_grade()->void:
    var style:Dictionary=root.campus.style_cache
    var scene_lighting=root.lighting
    check(root.campus.local_crops==2 and root.campus.contact_count==3,"2 local + 3 inherited R8 crops")
    check(style.pavers.get_shader_parameter("ambient_field")==root.campus.ambient_field and style.pavers.get_shader_parameter("north_field")==root.campus.north_ambient,"original and patched ambient textures bound")
    for mode in [true,false,true]:
        scene_lighting.set_cinematic(mode)
        await tick(3)
        var env:Environment=root.world.environment
        var grade_ok:bool=env.adjustment_color_correction!=null
        var local:bool=style.pavers.get_shader_parameter("cinematic")
        check(mode==grade_ok and local==mode and scene_lighting.period==1,"V5 in-place profile on road "+str(mode))
        grades.append([mode,grade_ok,local,env.adjustment_saturation,scene_lighting.sun.light_energy])

func run(scene:Node)->void:
    root=scene
    p=root.player
    last=p.position
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    if not root.campus.fitted or not root.campus.applied or not root.campus.nn_active:
        check(false,"NN09 previous materials")
        get_tree().quit(1)
        return
    for xy in root.campus.manifest.modes.plan.limits:boundary.append(Vector2(xy[0],xy[1]))
    await tick(24)
    var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_nn09/walk.json"))
    check(root.campus.road_mesh.is_inside_tree() and root.campus.additions.size()==2 and root.campus.lane_meshes.size()==3,"NN09 + NN08 + NN07 meshes loaded")
    check(root.campus.manifest.boxes.size()==4527-6+root.campus.nn_data.boxes.size(),"preserved ancestral collision count")
    check(root.campus.manifest.posts.size()==5476-root.campus.nn_data.remove_posts.size()+root.campus.nn_data.posts.size(),"removed tree cylinders match their original indices")
    check(p.is_on_floor() and p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.06,"west lane normal scene spawn")
    check(root.lighting.cinematic and root.lighting.period==1,"V5 evening opening")
    _ray_walls()
    for j in range(1,route.size()):
        var pt:Array=route[j]
        var place:String=pt[2]
        var ok:=await go(pt[0],pt[1],str(j)+" "+place)
        var paved:bool=root.sound.terrain(p.position)<128
        path_data.append([place,pt[0],pt[1],p.position.x,p.position.y,p.position.z,ok,paved,uptime])
        if not ok:break
        if not place.is_empty():check(paved,"hard surface "+place)
        if place=="west_view":await _view("w240587941",-2.90)
        if place=="east_view":await _view("w240587942",.25)
        if place=="west_touch" or place=="east_touch":
            check(root.guide._locate(p.position)=="鉴湖路 · 外形未验","unverified silhouette, not a gate")
            await check_page(0)
            await _contact("w240587941" if place=="west_touch" else "w240587942")
        if place=="rail_touch":await _check_fence()
        if place=="median":await _check_grade()
    check(path_data.size()==route.size()-1 and map_checks==2 and contacts.size()==2 and views.size()==2 and fence_test.size()==5,"continuous return along both lanes")
    check(distance>171. and distance<208. and falls==0 and outside_frames==0 and max_step_m<.12,"no fall, teleport or play-limit exit")
    var report:={"distance_m":distance,"ticks":uptime,"failures":failures,"falls":falls,"outside":outside_frames,"max_step":max_step_m,"wall_hits":wall_hits,"targets":path_data,"maps":map_checks,"contacts":contacts,"grades":grades,"terrain":[footfalls,tried],"views":views,"fence":fence_test}
    var trace:=FileAccess.open(dir.path_join("trace.xz32"),FileAccess.WRITE)
    trace.store_buffer(full_path.to_byte_array())
    trace.close()
    var result:=FileAccess.open(dir.path_join("walk.json"),FileAccess.WRITE)
    result.store_string(JSON.stringify(report))
    result.close()
    print("NN09 END failures=",failures," legs=",path_data.size()," m=",snappedf(distance,.001))
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
