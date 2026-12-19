extends "res://test/nanhu_run.gd"
## Keyboard/mouse simulation across the connected western zone. No teleport
## between the first DaChuang arrival and the end of the measured full loop.
## This suite checks geometry and game state, never shader output or FPS.
const WALK_WEST:=[

    [-536.54,468.79],[-537.61,459.4],[-656.86,460.22],[-661.5,489.25],
    [-706.56,488.56],[-725.37,489.71],[-753.51,488.08],[-754.17,532.31],
    [-810.25,531.65],[-810.82,573.76],[-832.34,574],[-850,574],
    [-858,583],[-858,616],[-916,620],[-917.72,615.48],
    [-917.55,601.94,1],[-917.72,615.48],[-917.8,619.44],[-1092.5,618.69,6],
    [-1092.37,620.1],[-1002.87,620.2],[-1001.67,509.14],[-959.8,509.65],
    [-916.48,510.14],[-916.45,515.45],[-916.59,526.68,0],[-916.45,515.45],
    [-916.48,510.14],[-930.1,502.53],[-930.2,485.1],[-915.72,429.77,8],
    [-915.16,382.56],[-915.09,350],[-914.6,341.4],[-914.09,289.82,2],
    [-914.6,331.77],[-999.86,331.43],[-1000.07,340.34],[-1046.49,340.28],
    [-1046.54,325.09,4],[-1046.49,340.28],[-1000.07,340.34],[-998.77,281.28],
    [-996.31,258.26],[-991.14,244.18],[-983.86,230.81],[-974.55,219.33],
    [-963.98,211.5],[-951.54,204.8],[-940.85,200.43],[-929.78,197.41],
    [-916.95,195.59],[-912.87,214.14,5],[-912.79,196.25],[-916.94,187.35,7],
    [-916.95,195.59],[-906.7,195.56],[-893.49,198.19],[-880.58,202.9],
    [-866.06,210.43],[-854.69,218.58],[-844.35,230.42],[-836.92,243.43],
    [-831.58,256.54],[-828.48,275.52],[-827.95,332.74],[-827.86,342.62],
    [-775.91,343.47],[-775.83,327.08,3],[-775.91,343.47],[-827.86,342.62],
    [-830.91,503.2],[-832.34,574],[-810.82,573.76],[-810.25,531.65],
    [-754.17,532.31],[-753.51,488.08],[-725.37,489.71],[-706.56,488.56],
    [-661.5,489.25],[-656.86,460.22],[-537.61,459.4],[-536.54,468.79]
]
var off_floor:=0
var sampled:=0
var grade_peak:=0.0
var max_step:=0.0
var pins_reached:={}
var prior:Vector3

func tick(n=1)->void:
    for _frame in n:
        prior=p.position
        await super.tick()
        if not scoring:continue
        if not p.is_on_floor():off_floor+=1
        max_step=maxf(max_step,absf(prior.y-p.position.y))
        var delta:float=p.position.distance_to(prior)
        if delta>.6:check(false,"position discontinuity: "+str(delta))
        if p.position.y<-.3:check(false,"below western ground")

func steps_audit(stair:Dictionary)->void:
    var points:Array=stair.ramp
    var error:=0.
    var misses:=0
    for i in range(1,points.size()):
        var a:Array=points[i-1]
        var b:Array=points[i]
        var start:=Vector3(a[0],a[1],a[2])
        var finish:=Vector3(b[0],b[1],b[2])
        var length:=Vector2(start.x-finish.x,start.z-finish.z).length()
        grade_peak=maxf(grade_peak,absf(finish.y-start.y)/length)
        for fraction in [.13,.51,.89]:
            var pos:=start.lerp(finish,fraction)
            var hit:=ray(pos+Vector3.UP*.26,pos-Vector3.UP*.29)
            if hit.is_empty():
                misses+=1
                continue
            error=maxf(error,absf(hit.position.y-pos.y))
            sampled+=1
    check(misses==0 and error<.011,"stair profile %s misses=%d height error=%.4f"%[stair.side,misses,error])
    check(grade_peak<tan(p.floor_max_angle),"stair grade under player slope limit")
    check(points.size()==35,"30 treads and four landings plus foot")

func mark(i:int)->void:
    var props:Dictionary=root.campus.manifest.modes.boxue
    var spot:Dictionary=props.landmarks[i]
    var title:=str(spot.label)
    var floor_pos:=Vector3(spot.approach[0],spot.approach[1],spot.approach[2])
    check(p.position.distance_to(floor_pos)<.71 and p.is_on_floor(),"walked up to "+title)
    check(absf(p.position.y-floor_pos.y)<.115,"target height "+title)
    check(root.guide._active_tab()==4 and p.in_park() and not p.in_link(),"western map selected "+title)
    check(root.guide._locate(p.position)==title,"HUD selected "+title)
    check((root.sound.terrain(p.position)&128)==0,"paved approach "+title)
    if i<7:
        var expected:=Vector3(spot.door[0],spot.door[1]+1.317,spot.door[2])
        var probe:Vector3=p.position+Vector3.UP*1.317
        var hit:=ray(probe,expected+(expected-probe).normalized()*.726)
        check(not hit.is_empty() and hit.position.distance_to(expected)<.61,"door sealed "+title)
    elif i==7:
        var q:=Vector3(-916.94,.72,187.35)
        var rail:=ray(q,q-Vector3(0.,0.,29.),1)
        var safety:=ray(q+Vector3.UP,q+Vector3.UP-Vector3(0.,0.,29.),2)
        var water:=Vector3(-917.,0.,162.)
        var wet:=ray(water+Vector3.UP*4.,water-Vector3.UP*2.)
        check(not rail.is_empty() and not safety.is_empty(),"lake rail and camera-permeable upper limit")
        check(wet.is_empty() and (root.sound.terrain(water)&127)==0,"shore mask and open water")
        check(root.lake._near_water(q,Vector3.FORWARD),"Longyun near reflection zone")
    else:
        check(not root.lake._near_water(p.position,Vector3.FORWARD),"common outside reflection zone")
    pins_reached[title]=true

func test_map()->void:
    var guide=root.guide
    var plan:Dictionary=root.campus.manifest.modes
    check(root.walkers.crowd.size()>=55,"connected campus walkers")
    check(plan.plans.size()==9 and guide.MAPS.size()==9 and guide.PAGES.size()==9,"nine map pages")
    var geo:Dictionary=plan.plans[4]
    var chosen:Dictionary=plan.boxue
    check(chosen.atriums==2 and chosen.open_roofs.size()==4,"two courtyards and four rain shelters")
    for i in chosen.landmarks.size():
        var entry:Dictionary=chosen.landmarks[i]
        var pos:=Vector3(entry.approach[0],entry.approach[1],entry.approach[2])
        guide.open(guide.GUIDE)
        guide.activate("boxue"+str(i))
        await tick(24)
        var ok:bool=absf(p.position.y-pos.y)<.088 and p.position.distance_to(pos)<.416
        check(ok and p.is_on_floor() and guide._active_tab()==4,"map pin "+str(entry.label))
        check(pos.x>=geo.x and pos.x<=geo.x+geo.width and pos.z>=geo.z and pos.z<=geo.z+geo.height,"bounds "+str(i))
    for centre in [Vector3(-853.46,1.637,399.97),Vector3(-977.0,1.637,398.93),
            Vector3(-855.19,1.637,503.32),Vector3(-977.35,1.637,502.4)]:
        var overhead:=ray(centre,centre+Vector3.UP*3.24)
        var central_post:=ray(centre,centre+Vector3.FORWARD*5.79)
        check(not overhead.is_empty() and overhead.position.y>3. and not central_post.is_empty(),"shelter beam and middle support "+str(centre))
        for side in [-2.4,2.4]:
            var doorway:Vector3=centre+Vector3.RIGHT*float(side)
            var passage:=ray(doorway-Vector3.FORWARD*6.2,doorway+Vector3.FORWARD*6.2)
            check(passage.is_empty(),"open side bay "+str(doorway))
        # The central benches are obstacles. Walk the unoccupied side aisle
        # end-to-end after the scored campus loop, not through a post.
        var from:Vector3=Vector3(centre.x-12.2,.12,centre.z-1.56)
        guide.travel(from,-PI*.5,-.071)
        await tick(25)
        check(p.is_on_floor() and p.position.distance_to(from)<.45,"shelter aisle entrance")
        var finished:bool=await go(centre.x+12.2,centre.z-1.56,"shelter aisle")
        check(finished and p.is_on_floor(),"walk-through pavilion "+str(centre))
    guide.visit(0)
    await tick(24)
    check(not p.in_park() and not p.in_link() and p.is_on_floor(),"Jianhu destination preserved")
    check(root.lake._near_water(Vector3(-125.,.9,88.),Vector3.BACK),"Jianhu reflection condition preserved")

func run(scene:Node)->void:
    root=scene
    p=scene.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    scoring=false
    last=p.position
    await tick(26)
    root.guide.visit(5)
    await tick(36)
    var start:Vector3=p.position
    check(p.is_on_floor() and p.in_park() and root.guide._active_tab()==2,"M-6 science park entry")
    for route_stair in root.campus.manifest.modes.boxue.stairs:steps_audit(route_stair)
    scoring=true
    uptime=0
    last=p.position
    start_us=Time.get_ticks_usec()
    for node in WALK_WEST.slice(1):
        if not await go(node[0],node[1],"Boxue "+str(stops+1)):break
        stops+=1
        if node.size()>2:mark(int(node[2]))
    scoring=false
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    var ticks:=uptime
    check(stops==WALK_WEST.size()-1 and distance>2600. and p.position.distance_to(start)<.73,"campus loop %.2f m"%distance)
    check(pins_reached.size()==9,"seven entrances plus square and lakeside")
    check(falls==0 and teleports==0 and low>-.08 and high>5.32 and high<5.51,"no falls or discontinuities")
    check(off_floor==0 and max_step<.165,"continuous support, lost ticks=%d maximum step=%.4f"%[off_floor,max_step])
    await test_map()
    var file:=FileAccess.open(dir.path_join("boxue.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"metres_xz":distance,"seconds_simulated":float(ticks)/60.,"seconds_wall":elapsed,"ticks":ticks,
        "stops":stops,"points":pins_reached,"falls":falls,"off_floor":off_floor,"discontinuities":teleports,
        "low":low,"high":high,"max_step":max_step,"grade_peak":grade_peak,"stair_rays":sampled,
        "failures":failures,"samples":path_log,"graphics_validated":false}))
    file.close()
    print("END BOXUE failures=",failures," stops=",stops," metres=",distance," time=",elapsed)
    root.sound.set_process(false)
    for channel in root.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    for drain in 20:
        OS.delay_msec(10)
        await get_tree().process_frame
    get_tree().quit(0 if failures==0 else 1)

