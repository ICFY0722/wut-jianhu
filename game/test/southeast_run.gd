extends "res://test/nanhu_run.gd"
## Headless-compatible physical keyboard/mouse checks, not a rendered approval.
## The only jump in location is the initial guide selection. The scored closed
## walk has no warp or position injection. Individual bump tests come afterwards.
const WALK_SE:=[
    [-823.14, 692.627],
    [-835.025, 692.477],
    [-834.543, 654.762],
    [-733.096, 656.522],
    [-702.092, 659.472],
    [-674.891, 664.208],
    [-662.1, 666.43],
    [-537.92, 666.94],
    [-539.45, 688.43],
    [-552.763, 689.352],
    [-559.155, 685.073, 0],
    [-552.763, 689.352],
    [-553.01, 708.41],
    [-561.2, 708.32],
    [-561.529, 730.188],
    [-568.416, 730.083, 1],
    [-561.529, 730.188],
    [-561.88, 753.4],
    [-546.05, 753.44],
    [-547.395, 777.367, 2],
    [-547.01, 788.79],
    [-552.4, 801.52],
    [-557.74, 823.948],
    [-575.316, 820.157, 3],
    [-557.74, 823.948],
    [-561.5, 842.87],
    [-562.97, 865.835],
    [-575.962, 865.105, 4],
    [-562.97, 865.835],
    [-564.26, 888.77],
    [-566.324, 909.68],
    [-584.858, 907.849, 5],
    [-566.324, 909.68],
    [-567.13, 917.83],
    [-567.16, 929.38],
    [-585.43, 939.16],
    [-585.526, 953.447, 6],
    [-586.62, 975.43],
    [-576.92, 975.5],
    [-569.41, 983.02],
    [-571.84, 1019.974],
    [-601.115, 1019.974, 13],
    [-622.28, 1019.974, 16],
    [-601.115, 1019.974, 13],
    [-571.84, 1019.974],
    [-575.16, 1068.562],
    [-601.743, 1068.562, 14],
    [-622.78, 1068.562, 17],
    [-601.743, 1068.562, 14],
    [-575.16, 1068.562],
    [-578.72, 1122.37],
    [-581.19, 1159.376],
    [-606.824, 1159.376, 15],
    [-625.93, 1159.376, 18],
    [-606.824, 1159.376, 15],
    [-581.19, 1159.376],
    [-578.72, 1122.37],
    [-668.02, 1120.48],
    [-668.263, 1134.667],
    [-658.431, 1134.836, 10],
    [-668.263, 1134.667],
    [-669.089, 1182.736],
    [-659.1, 1182.908, 11],
    [-669.089, 1182.736],
    [-668.02, 1120.48],
    [-667.495, 1091.924],
    [-658.265, 1092.091, 9],
    [-667.495, 1091.924],
    [-666.625, 1043.862],
    [-657.59, 1044.025, 8],
    [-666.625, 1043.862],
    [-665.729, 994.295],
    [-656.902, 994.454, 7],
    [-665.729, 994.295],
    [-665.38, 974.95],
    [-838.612, 973.86],
    [-835.32, 715.78],
    [-835.025, 692.477],
    [-823.14, 692.627, 12]
]
var observed:={}
var off_floor:=0
var seals:=0
var bumps:=0
var tunnel_pass:=[0,0,0]
var yards:=[false,false,false]
var transit:=[0,0,0]
var terrain_misses:=0

func tick(n=1)->void:
    for _frame in n:
        await super.tick()
        if not scoring:continue
        var now:Vector3=p.position
        if not p.is_on_floor():off_floor+=1
        if (root.sound.terrain(now)&128)!=0:terrain_misses+=1
        for i in 3:
            var port:Dictionary=root.campus.manifest.modes.southeast.portals[i]
            if absf(now.z-port.centre[2])<.9 and now.x>port.x_range[0] and now.x<port.x_range[1]:
                transit[i]+=1

func landing(i:int)->void:
    var se:Dictionary=root.campus.manifest.modes.southeast
    if i<13:
        var place:Dictionary=se.landmarks[i]
        var text:=str(place.label)
        var a:Array=place.approach
        var target:=Vector3(a[0],a[1],a[2])
        check(p.position.distance_to(target)<.706 and p.is_on_floor(),"arrived "+text)
        check(root.guide._active_tab()==8 and p.in_park() and not p.in_link(),"east guide "+text)
        check(root.guide._locate(p.position)==text,"destination HUD "+text)
        check((root.sound.terrain(p.position)&128)==0,"paved approach "+text)
        var b:Array=place.door
        var expected:=Vector3(b[0],1.316,b[2])
        var eye:Vector3=p.position+Vector3.UP*1.316
        var hit:=ray(eye,expected+(expected-eye).normalized()*.77)
        var ok:bool=not hit.is_empty() and hit.position.distance_to(expected)<.14
        check(ok,"sealed glass threshold "+text)
        if ok:seals+=1
        observed[text]=true
        return
    var j:=(i-13)%3
    var portal:Dictionary=se.portals[j]
    var pos:Vector3=p.position
    var inside:=pos+Vector3.UP*1.47
    if i<16:
        var floor_hit:=ray(inside,pos-Vector3.UP*.4)
        var ceiling:=ray(inside,pos+Vector3.UP*4.3)
        var shell_ok:bool=not ceiling.is_empty() and absf(ceiling.position.y-portal.collision_soffit)<.022
        check(shell_ok and not floor_hit.is_empty() and absf(floor_hit.position.y)<.022,"soffit and paving "+str(j))
        var sides:=0
        for signum in [-1.,1.]:
            var side:=ray(inside,inside+Vector3.BACK*4.15*float(signum))
            if not side.is_empty() and absf(side.position.z-portal.centre[2])>3.16:sides+=1
        check(sides==2,"two solid gallery sides "+str(j))
        check(root.guide._locate(pos)=="卓园 · 架空连廊","gallery HUD "+str(j))
        tunnel_pass[j]+=1
    else:
        var a:Array=portal.courtyard
        var target:=Vector3(a[0],a[1],a[2])
        var clear:=ray(inside,inside+Vector3.UP*26.)
        yards[j]=bool(pos.distance_to(target)<.706 and pos.x<portal.x_range[0]-8. and clear.is_empty())
        check(yards[j],"reached open courtyard "+str(j))

func independent_checks()->void:
    var guide=root.guide
    var modes:Dictionary=root.campus.manifest.modes
    var district:Dictionary=modes.southeast
    var geo:Dictionary=modes.plans[8]
    check(district.footprints.size()==28 and district.landmarks.size()==13 and district.portals.size()==3,"outline parts, map entries, galleries")
    check(guide.MAPS.size()==9 and guide.PAGES.size()==9 and modes.plans.size()==9,"nine map pages")
    for i in district.landmarks.size():
        var v:Dictionary=district.landmarks[i]
        guide.open(guide.GUIDE)
        guide.activate("east"+str(i))
        await tick(22)
        var pos:=Vector3(v.approach[0],v.approach[1],v.approach[2])
        check(p.is_on_floor() and p.position.distance_to(pos)<.216 and guide._active_tab()==8,"pin "+str(v.label))
        check(pos.x>=geo.x and pos.x<=geo.x+geo.width and pos.z>=geo.z and pos.z<=geo.z+geo.height,"pin bounds "+str(i))
        # Push the actual player into every closed door; a ray alone cannot
        # detect an incorrect collision layer or capsule tunnelling.
        var panel:=Vector3(v.door[0],0.,v.door[2])
        key(KEY_W,true)
        key(KEY_SHIFT,true)
        await tick(94)
        key(KEY_W,false)
        key(KEY_SHIFT,false)
        await tick(17)
        var normal:=Vector3(sin(v.yaw),0.,cos(v.yaw))
        var gap:float=(p.position-panel).dot(normal)
        var held:bool=absf(gap-.285)<.096 and p.is_on_floor() and p.position.distance_to(panel)<.42
        check(held,"capsule door stop "+str(v.label)+" %.3f m"%gap)
        if held:bumps+=1
    guide.visit(0)
    await tick(23)
    check(p.is_on_floor() and not p.in_park() and not p.in_link(),"old Jianhu start")

func run(scene:Node)->void:
    root=scene
    p=scene.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    scoring=false
    last=p.position
    await tick(31)
    root.guide.open(root.guide.GUIDE)
    root.guide.activate("east12")
    await tick(28)
    var start:Vector3=p.position
    check(p.is_on_floor() and p.in_park() and root.guide._active_tab()==8,"civil hall west entrance at South05 seam")
    scoring=true
    uptime=0
    start_us=Time.get_ticks_usec()
    last=p.position
    for node in WALK_SE.slice(1):
        if not await go(node[0],node[1],"South06 "+str(stops+1)):break
        stops+=1
        if node.size()>2:landing(int(node[2]))
    scoring=false
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    var ticks:=uptime
    check(stops==WALK_SE.size()-1 and distance>2240. and p.position.distance_to(start)<.73,"southeast loop %.2f m"%distance)
    check(observed.size()==13 and seals==13,"all residential doors and the west hall entrance")
    check(tunnel_pass==[2,2,2] and yards==[true,true,true] and transit.min()>294,"three bidirectional gallery crossings")
    check(falls==0 and teleports==0 and off_floor==0 and low>-.052 and high<.10,"continuous ground without falls")
    check(terrain_misses==0,"all steps on pavement: %d misses"%terrain_misses)
    await independent_checks()
    var file:=FileAccess.open(dir.path_join("southeast.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"metres_xz":distance,"seconds_simulated":float(ticks)/60.,"seconds_wall":elapsed,"ticks":ticks,
        "stops":stops,"points":observed,"entrances":seals,"door_pushes":bumps,"falls":falls,"gallery_passes":tunnel_pass,
        "in_gallery_ticks":transit,"courtyard_visits":yards,"off_pavement_ticks":terrain_misses,
        "off_floor":off_floor,"discontinuities":teleports,"low":low,"high":high,
        "failures":failures,"samples":path_log,"graphics_validated":false}))
    file.close()
    print("END SOUTHEAST failures=",failures," stops=",stops," metres=",distance," time=",elapsed)
    root.sound.set_process(false)
    for channel in root.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    for drain in 20:
        OS.delay_msec(10)
        await get_tree().process_frame
    get_tree().quit(0 if failures==0 else 1)
