extends "res://test/route.gd"
## Physical keyboard/mouse route; no teleports until after the round-trip score.
## Headless is suitable for traversal/collision checks, never visual acceptance.
const JIANHU:=[[0,61.7],[0,75.2],[-115.75,76.5],[-149,77],[-160,73],[-171,66],[-187,55],[-196,32],[-205,10]]
const NANHU:=[[-584.8,368.1],[-575.,372.8],[-537.2,371.4],[-530.31,374.15],[-537.2,374.15],[-537.2,389.82],[-550.17,389.82],[-537.2,389.82],[-537.5,421.8],[-537.61,459.4],[-537.51,519.24],[-551.71,519.29],[-537.51,519.24],[-537.46,572.6],[-515.27,572.66],[-537.46,572.6],[-537.64,579.7],[-602.25,580.86],[-657.08,578.1],[-662.43,575.49],[-706.7,574.96],[-755.,574.31],[-781.03,574.31],[-781.03,579.15],[-780.65,559.63],[-781.03,574.31],[-810.82,573.76],[-810.25,531.65],[-754.17,532.31],[-753.51,488.08],[-725.37,489.71],[-706.56,488.56],[-661.5,489.25],[-656.86,421.22],[-657.24,382.12],[-625.24,384.16],[-613.6,383.25],[-575.,372.8],[-584.8,368.1]]
var low:=0.0
var high:=0.0
var steepest:=0.0
var teleports:=0
var dropped:=0
var bad_camera:=0
var crossed:=0
var reached:={}
var stops:=0
var worst_grade_error:=0.0
var scoring:=true

func tick(n=1)->void:
    for _i in n:
        await get_tree().physics_frame
        var now:Vector3=p.position
        var ground_speed:=Vector2(last.x-now.x,last.z-now.z).length()
        if scoring:
            distance+=ground_speed
            low=minf(low,now.y)
            high=maxf(high,now.y)
            steepest=maxf(steepest,absf(now.y-last.y))
            if now.y< -5.80:falls+=1
            if ground_speed>.56 or absf(now.y-last.y)>.56:teleports+=1
            if p.velocity.y< -3.:dropped+=1
            if now.y< -5.14 and p.camera.global_position.y>-.24:bad_camera+=1
            if uptime%20==0:
                path_log.append([uptime,snappedf(now.x,.01),snappedf(now.y,.01),snappedf(now.z,.01)])
        last=now
        uptime+=1

func ray(from:Vector3,to:Vector3,mask:=1)->Dictionary:
    var q:=PhysicsRayQueryParameters3D.create(from,to,mask)
    return p.get_world_3d().direct_space_state.intersect_ray(q)

func walk(points:Array,section:String,passage:=false)->bool:
    var i:=0
    for target in points:
        var x:float=target[0]
        var z:float=target[2] if passage else target[1]
        if not await go(x,z,section+" "+str(i)):return false
        stops+=1
        i+=1
        if passage:
            worst_grade_error=maxf(worst_grade_error,absf(p.position.y-target[1]))
            if target[1]<-5.4:
                check(p.in_link() and not p.in_park() and root.guide._active_tab()==3,"underground guide routing")
                check(root.sound.terrain(p.position)==127,"indoor stone footsteps")
            if target[1]<-5.4 and target[3]>240. and target[3]<340.:
                crossed+=1
                var mid:Vector3=p.position+Vector3.UP
                var roof:=ray(mid,mid+Vector3.UP*6.)
                check(not roof.is_empty() and absf(roof.position.y+1.30)<.14,"canopy occlusion")
                var side:=Vector3(.781,0.,.625)
                for sign_value in [-1.,1.]:
                    var span:=ray(mid,mid+sign_value*side*3.,2)
                    check(not span.is_empty() and mid.distance_to(span.position)>1.2,"outside wall / separator collision")
        elif section=="Nanhu":
            for building in root.campus.manifest.modes.nanhu_facades:
                var a:Array=building.approach
                if Vector2(x-a[0],z-a[2]).length()<.33:
                    var b:Array=building.door
                    var enter:=Vector3(b[0],1.32,b[2])
                    var from:Vector3=p.position+Vector3.UP*1.32
                    var hit:=ray(from,from+(enter-from)*1.36)
                    check(not hit.is_empty() and hit.position.distance_to(enter)<.56,"sealed exterior: "+str(building.label))
                    check((root.sound.terrain(p.position)&128)==0,"paved landing: "+str(building.label))
                    reached[str(building.osm)]=building.label
    return true

func map_checks()->void:
    var guide=root.guide
    for i in 9:
        guide.open(guide.GUIDE)
        guide.activate("south"+str(i))
        await tick(20)
        check(p.is_on_floor() and p.in_park() and p.position.y<.09 and guide._active_tab()==2,"direct destination "+str(i))
    for i in 2:
        guide.open(guide.GUIDE)
        guide.activate("passage"+str(i))
        await tick(22)
        check(p.is_on_floor() and p.position.y>-.13,"passage entry "+str(i))
    guide.visit(5)
    await tick(23)
    check(p.in_park() and p.is_on_floor(),"old M-6 destination")
    guide.visit(0)
    await tick(23)
    check(not p.in_park() and not p.in_link() and p.is_on_floor() and p.position.distance_to(p.START)<.25,"old M-1 destination")

func hill_checks()->void:
    var terrain:Dictionary=root.campus.manifest.modes.hill
    var route:Array=terrain.route.duplicate(true)
    var top:Array=terrain.summit
    var start:Array=route.front()
    root.guide.travel(Vector3(start[0],.1,start[2]),1.57,-.06)
    await tick(24)
    check(p.is_on_floor() and p.in_park(),"Bole trailhead")
    check(root.walkers.crowd.size()>=39,"extended pedestrian paths")
    var landscape_tiles:=0
    for inst in root.campus.find_children("*","MeshInstance3D",true,false):
        if str(inst.name).begins_with("NanhuGround"):landscape_tiles+=1
    check(landscape_tiles==int(root.campus.manifest.modes.nanhu_surface_tiles) and landscape_tiles>=12,"contact-shaded ground: "+str(landscape_tiles)+" tiles")
    var raised:=0
    var previous:Vector3=p.position
    var elapsed:=0.0
    var worst:=0.0
    var highest:=0.0
    var wrong_surface:=0
    var visited:=0
    for leg in 2:
        for j in range(1,route.size()):
            var t:Array=route[j]
            if not await go(t[0],t[2],"Bole "+str(leg)+"/"+str(j)):break
            var height_error:=absf(p.position.y-t[1])
            worst=maxf(worst,height_error)
            highest=maxf(highest,p.position.y)
            if p.position.y>6.0:raised+=1
            if root.sound.terrain(p.position)>=128:wrong_surface+=1
            elapsed+=previous.distance_to(p.position)
            previous=p.position
            visited+=1
        route.reverse()
    check(visited==110 and raised>10 and highest>8.16,"Bole 110 stops, peak %.3f m"%highest)
    check(worst<.150 and wrong_surface==0,"Bole grade error %.3f, surface mismatches %d"%[worst,wrong_surface])
    check(p.position.distance_to(Vector3(start[0],0.,start[2]))<.89,"returned to original trailhead")
    root.guide.activate("summit")
    await tick(22)
    check(p.is_on_floor() and absf(p.position.y-top[1])<.125 and root.guide._active_tab()==2,"summit map pin")
    var out:=FileAccess.open(dir.path_join("hill.json"),FileAccess.WRITE)
    out.store_string(JSON.stringify({"stops":visited,"height_error_max":worst,"peak_y_m":highest,"checkpoint_chords_3d_m":elapsed,"surface_mismatches":wrong_surface,"ground_tiles":landscape_tiles,"pedestrians":root.walkers.crowd.size(),"failures":failures}))
    out.close()
    print("END HILL failures=",failures," visited=",visited," profile_extent=",elapsed)

func run(scene:Node)->void:
    root=scene
    p=scene.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    last=p.position
    await tick(26)
    start_us=Time.get_ticks_usec()
    var plan:Dictionary=root.campus.manifest.modes
    var spine:Array=plan.tunnel.stations.duplicate(true)
    print("NANHU editor=",Engine.is_editor_hint()," physics=",Engine.physics_ticks_per_second)
    check(plan.plans.size()==9 and root.guide.MAPS.size()==9,"nine map pages")
    check(root.campus.get_node("PassageLights").get_child_count()==plan.tunnel.lamps.size(),"passage lighting nodes")
    check(root.campus.style_cache.has("nanhu_glow"),"custom emitter present")
    check(plan.nanhu_facades.size()==9,"nine facade records")
    var ok:=await walk(JIANHU.slice(1),"Jianhu")
    if ok:ok=await walk(spine,"Outbound",true)
    if ok:ok=await walk(NANHU,"Nanhu")
    if ok:
        spine.reverse()
        ok=await walk(spine,"Inbound",true)
    if ok:
        var home:=JIANHU.duplicate(true)
        home.reverse()
        ok=await walk(home,"Home")
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    check(ok and distance>2700. and p.position.distance_to(p.START)<.86,"round trip %.2f m"%distance)
    check(reached.size()==9 and crossed==2,"all entrances and both directions reached")
    check(worst_grade_error<.14 and low< -5.5 and high<.26,"expected ground levels, error %.3f"%worst_grade_error)
    check(falls==0 and dropped==0 and teleports==0 and bad_camera==0,"falls=%d drops=%d discontinuities=%d camera=%d"%[falls,dropped,teleports,bad_camera])
    var timed_ticks:=uptime
    scoring=false
    await map_checks()
    if OS.get_cmdline_user_args().has("--hill"):await hill_checks()
    var file:=FileAccess.open(dir.path_join("nanhu.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"metres_xz":distance,"seconds_simulated":float(timed_ticks)/60.,"seconds_wall":elapsed,"ticks":timed_ticks,
        "stops":stops,"entrances":reached,"passages":crossed,"falls":falls,"drops":dropped,"discontinuities":teleports,
        "camera_leaks":bad_camera,"low":low,"high":high,"error_max":worst_grade_error,"failures":failures,"samples":path_log}))
    file.close()
    print("END NANHU failures=",failures," stops=",stops," metres=",distance," time=",elapsed)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)

