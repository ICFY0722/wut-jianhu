extends "res://test/route.gd"
## This test supplies actual physical keys & mouse motion to the Hub06 player.
## Spawn at the pre-existing Xuehai-7 approach, no respawn or actor position writes in this runner.
var stops:Array=[]
var probes:Array=[]
var max_step:=0.
var outside:=0
var extent:=PackedVector2Array()
var lobby:=Vector3.ZERO
var shadings:Array=[]
func tick(n=1)->void:
    for j in n:
        var before:Vector3=p.position
        await super.tick(1)
        max_step=maxf(max_step,Vector2(before.x,before.z).distance_to(Vector2(p.position.x,p.position.z)))
        if not Geometry2D.is_point_in_polygon(Vector2(p.position.x,p.position.z),extent):outside+=1

func probe_course()->void:
    var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
    for b in root.campus.nn_data.buildings:
        var count:=0
        var total:=0
        for j in range(int(b.wall_range[0]),int(b.wall_range[1])):
            var row:Array=root.campus.nn_data.boxes[j]
            var pt:=Vector3(row[0][0],1.47,row[0][2])
            var n:=Vector3.FORWARD.rotated(Vector3.UP,row[2])
            var query:=PhysicsRayQueryParameters3D.create(pt+n*.46,pt-n*.46,1)
            var hit:Dictionary=space.intersect_ray(query)
            if not hit.is_empty() and absf(hit.position.distance_to(pt)-.12)<.012:count+=1
            total+=1
        probes.append([b.uid,count,total])
        check(count==total,"wall probes "+b.uid+" %d/%d"%[count,total])

func going(x:float,z:float,label:String,require_paved:bool=true)->bool:
    var reached:=await go(x,z,label)
    var hard:bool=root.sound.terrain(p.position)<128
    var soft_or_ok:bool=not require_paved or hard
    var ok:bool=reached and p.is_on_floor() and soft_or_ok
    stops.append({"label":label,"actual":[p.position.x,p.position.y,p.position.z],"target":[x,z],"paved":hard,"tick":uptime,"reached":ok})
    check(soft_or_ok,"surface "+label)
    return ok

func observe()->void:
    root.lighting.set_time(1,true)
    await tick(4)
    var style:Dictionary=root.campus.style_cache
    var base=style.pavers
    check(base.get_shader_parameter("north_field")==root.campus.north_ambient,"street AO map bound to pavers")
    check(base.get_shader_parameter("ambient_field")==root.campus.ambient_field,"base AO map retained")
    check(style.glass.get_shader_parameter("sky_image")==root.lighting.sky_texture,"tower glass receives original summer sky")
    for t in [0,1,2,1]:
        root.lighting.set_time(t,true)
        await tick(4)
        var row:=[t,style.glass.get_shader_parameter("dusk"),style.glass.get_shader_parameter("night"),root.lighting.sun.light_energy]
        var fixture:SpotLight3D=root.lighting.porch[1]
        row.append(fixture.light_energy)
        shadings.append(row)
        check(root.lighting.porch.size()==3 and fixture.visible==(t!=0) and (fixture.light_energy>1.)==(t!=0),"local porch lights follow time "+str(t))
        check(is_equal_approx(float(row[1]),root.lighting.dusk) and is_equal_approx(float(row[2]),root.lighting.night),"shared glass time "+str(t))
    for value in [false,true]:
        root.lighting.set_cinematic(value)
        check(base.get_shader_parameter("cinematic")==value and style.glass.get_shader_parameter("cinematic")==value,"profile "+str(value))
    var route_plan:Dictionary=root.campus.manifest.modes.plans[1]
    check(root.guide._active_tab()==1 and p.position.z>float(route_plan.z),"north guide includes new lane")
    check(root.guide._locate(p.position)=="工大路","HUD correctly identifies Gongda Road")
    await map_test()
    await look_wall()

func map_test()->void:
    var ui=root.guide
    ui.visible=true
    var start:Vector3=p.position
    key(KEY_M,true)
    Input.flush_buffered_events()
    for i in 3:await get_tree().process_frame
    key(KEY_M,false)
    Input.flush_buffered_events()
    for i in 2:await get_tree().process_frame
    check(ui.tab==1 and ui.page==ui.GUIDE and get_tree().paused,"M opens extended north map")
    check(ui.buttons.has("hall14") and ui.buttons.has("hall15") and ui.buttons.has("map8"),"north tab retains hall14, hall15 and old map pin")
    var marks:Array=[]
    var intersects:=false
    for label in ui.buttons:
        if str(label).begins_with("hall"):
            var rect:Rect2=ui.buttons[label].grow(-4.)
            for other in marks:
                if rect.intersects(other):intersects=true
            marks.append(rect)
    check(marks.size()==13 and not intersects,"13 dorm markers without visual overlap")
    var mask:Rect2=Rect2(ui.map_origin,Vector2(379.,454.)*ui.map_scale)
    check(mask.has_point(ui._xy(p.position.x,p.position.z)),"hotel avatar inside map frame")
    key(KEY_M,true)
    Input.flush_buffered_events()
    for i in 2:await get_tree().process_frame
    key(KEY_M,false)
    Input.flush_buffered_events()
    for i in 2:await get_tree().process_frame
    check(not get_tree().paused and ui.page==ui.WALK and p.position.distance_to(start)<.05,"map closes without moving player")
    ui.visible=false

func look_wall()->void:
    # Physically press W toward the eastern hotel wall, then face away for a shoulder camera occlusion probe.
    look(PI*.5,-.055)
    await tick(6)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    await tick(44)
    key(KEY_W,false)
    key(KEY_SHIFT,false)
    await tick(15)
    lobby=p.position
    check(p.position.x>99.74 and p.position.x<100.12 and p.is_on_floor(),"stopped on outside face "+str(lobby))
    look(-PI*.5,-.05)
    await tick(12)
    check(p.arm<.65 and p.camera.global_position.x>99.55,"camera arm contracts without clipping "+str(p.arm))

func hard_limit()->void:
    look(0.,-.06)
    await tick(6)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    await tick(80)
    key(KEY_SPACE,true)
    await tick(2)
    key(KEY_SPACE,false)
    await tick(56)
    key(KEY_SHIFT,false)
    key(KEY_W,false)
    await tick(18)
    check(p.position.z> -435.6 and p.position.z< -434.91 and p.is_on_floor(),"jump does not cross road cap "+str(p.position))

func run(scene:Node)->void:
    root=scene
    p=root.player
    last=p.position
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    check(root.campus.nn_active and root.campus.lane_meshes.size()==3,"overlay loaded; 3 actual NN meshes")
    check(root.campus.manifest.boxes.size()==4527-6+root.campus.nn_data.boxes.size(),"base collider count + local patch")
    for pt in root.campus.manifest.modes.plan.limits:extent.append(Vector2(pt[0],pt[1]))
    await tick(25)
    check(p.is_on_floor() and p.position.distance_to(Vector3(69.1575,0.,-317.5261))<.06,"start at historical home14")
    probe_course()
    var route:=[
        [89.0,-318.58,"Xuehai frontage"],[111.781,-319.148,"n1148754946"],[110.14,-344.8,"Gongda south"],
        [108.27,-374.0,"east terrace"],[106.877,-395.889,"hotel corner"],[105.8,-408.6,"hotel front"],
        [101.48,-410.37,"porch"],[106.46,-410.81,"cross to lane"],[106.41,-430.1,"north cap"],
        [106.82,-399.54,"return court"],[109.14,-359.92,"Xuehai east"],[111.781,-319.148,"Gongda junction return"],
        [70.1,-318.12,"old dorm pavement"],[24.322,-316.97,"n2481908718"],[23.59,-343.18,"west lane"],
        [22.88,-369.12,"west bend"],[22.26,-391.14,"northern elbow"],[34.13,-406.54,"west slope"],
        [44.30,-419.76,"west turnaround"],[22.26,-391.14,"elbow return"],[23.43,-349.18,"west lane return"],
        [24.322,-316.97,"Luoying junction return"],[69.1575,-317.5261,"home14 return"]]
    for item in route:
        if not await going(item[0],item[1],item[2]):break
        if item[2]=="porch":await observe()
        if item[2]=="north cap":await hard_limit()
    check(stops.size()==route.size() and p.position.distance_to(Vector3(69.1575,0.,-317.5261))<.65,"continuous out-and-back")
    check(falls==0 and outside==0 and distance>535. and max_step<.132,"no fall, limit breach or teleport: %.3f m; max step %.5f; outside %d"%[distance,max_step,outside])
    var out:=FileAccess.open(dir.path_join("nn07-route.json"),FileAccess.WRITE)
    out.store_string(JSON.stringify({"distance_m":distance,"failures":failures,"falls":falls,"outside_frames":outside,"max_step_xz_m":max_step,"steps":stops,"wall_probes":probes,"lighting":shadings,"ticks":uptime,"samples":path_log}))
    out.close()
    print("END NN07 failures=",failures," stops=",stops.size()," route=",snappedf(distance,.01))
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
