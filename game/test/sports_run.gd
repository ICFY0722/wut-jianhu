extends "res://test/nanhu_run.gd"
## Huiyuan, fields and elevated plaza loop, no jumps or teleports during the score.
## Pin travel and separate laps and underpass walks occur only afterwards.
const WALK_SW:=[

    [-1275.62,603.94],[-1275.76,607.74],[-1239.88,609.06],[-1173.96,611.48],
    [-1174.6,655.8],[-1193.9,655.2],[-1329.3,650.6],[-1383.36,650.966],
    [-1383.395,672.322,6],[-1383.36,650.966],[-1329.3,650.6],[-1332.6,691.8],
    [-1336.3,716.6],[-1410.745,731.696],[-1409.405,738.293,0],[-1410.745,731.696],
    [-1425.1,734.6],[-1430,735.8],[-1433.4,738.4],[-1434.6,741.2],
    [-1448.8,824.3],[-1416.697,817.781],[-1415.962,821.391,2],[-1416.697,817.781],
    [-1403.253,815.047],[-1405.013,806.394,1],[-1403.253,815.047],[-1366.6,807.6],
    [-1350.1,817.5],[-1330.2,813.4],[-1317.423,810.789,8],[-1293,806.9],
    [-1242.857,767.208,7],[-1225,797],[-1218,841],[-1212,872],
    [-1366,881.85],[-1375.5,882.4],[-1374.2,893.1],[-1416.65,901.682],
    [-1418.901,890.616,3],[-1416.65,901.682],[-1421.231,902.614],[-1420.576,905.834,4],
    [-1421.231,902.614],[-1374.2,893.1],[-1371.6,903],[-1358.853,949.108],
    [-1371.711,952.655,5],[-1358.853,949.108],[-1359.3,926.2],[-1338.573,921.978,11],
    [-1332.1,925.1],[-1331.1,934.9],[-1310.235,934.121,10],[-1303.4,934.8],
    [-1297.8,937],[-1254.9,937.384,9],[-1246.7,936.9],[-1243.7,970.8],
    [-1298.4,973.2],[-1326.26,980.6],[-1322.68,995.28],[-1319.79,1011.32],
    [-1322,1049],[-1295.72,1099.9,12],[-1267.5,1150.8],[-1268.17,1195.32],
    [-1262.58,1215.74],[-1232,1196],[-1194.1,1234.7],[-1192,1118.7],
    [-1191.04,991.48],[-1191.2,969.7],[-1097.45,970.23],[-1097.099,982.045],
    [-1096.809,987.593],[-1096.519,993.141],[-1096.229,998.689],[-1095.939,1004.236],
    [-1091.73,1013.577,13],[-1083.786,1014.115],[-1076.083,1016.179],[-1068.855,1019.549],
    [-1062.322,1024.123],[-1056.683,1029.762],[-1052.109,1036.295],[-1048.739,1043.523],
    [-1046.675,1051.226],[-1045.98,1059.17],[-1046.675,1067.114],[-1048.739,1074.817],
    [-1052.109,1082.045],[-1056.683,1088.578],[-1062.322,1094.217],[-1068.855,1098.791],
    [-1076.083,1102.161],[-1083.786,1104.225],[-1091.73,1104.763,14],[-1088,1110.3],
    [-1042.37,1111.4],[-1042.367,1117.026],[-1043.08,1165.544],[-1043.7,1168.4],
    [-1086.868,1166.94,16],[-1131.8,1167.5],[-1132.226,1164.211],[-1138.009,1115.55],
    [-1138.4,1112.2],[-1132.8,1111.8],[-1138.4,1112.2],[-1138.009,1115.55],
    [-1132.226,1164.211],[-1132,1167],[-1126.5,1218.2],[-1087.652,1219.18,15],
    [-1084.853,1220.684],[-1084.565,1226.3],[-1084.277,1231.916],[-1083.989,1237.532],
    [-1083.7,1243.149],[-1084.5,1252.3],[-1083,1257.4],[-937.9,1256.3],
    [-942.4,1282.4],[-942.6,1290.1],[-940.5,1143.7],[-939.3,1059.3],
    [-957.8,1049.8],[-974,1039.8],[-985.8,1029.2],[-994.5,1018.1],
    [-1001.6,1005],[-1006.8,988.1],[-1009.2,971.3],[-1005.7,763.6],
    [-1003.9,652.8],[-1126.2,650.1],[-1174.6,655.8],[-1173.96,611.48],
    [-1239.88,609.06],[-1275.76,607.74],[-1275.62,603.94]
]
var off_floor:=0
var seals:=0
var lap_lengths:={}
var net_checks:=0
var ramp_checks:=0
var lower_crossings:=0
var off_field:=0
var max_profile_error:=0.0
var bridge_count:=0
var observed:={}

func tick(n=1)->void:
    for _frame in n:
        await super.tick()
        if scoring and not p.is_on_floor():off_floor+=1
        if scoring and (not p.in_park() or p.in_link()):off_field+=1

func landing(i:int)->void:
    var place:Dictionary=root.campus.manifest.modes.sports.landmarks[i]
    var text:=str(place.label)
    var a:Array=place.approach
    var target:=Vector3(a[0],a[1],a[2])
    check(p.position.distance_to(target)<.704 and p.is_on_floor(),"arrived "+text)
    check(root.guide._active_tab()==(6 if i<12 else 7) and p.in_park() and not p.in_link(),"southwest map "+text)
    check(root.guide._locate(p.position)==text,"destination HUD "+text)
    if place.door!=null:
        check((root.sound.terrain(p.position)&128)==0,"paved landing "+text)
        var b:Array=place.door
        var expected:=Vector3(b[0],b[1]+1.316,b[2])
        var eye:Vector3=p.position+Vector3.UP*1.316
        var hit:=ray(eye,expected+(expected-eye).normalized()*.77)
        var ok:bool=not hit.is_empty() and hit.position.distance_to(expected)<.44
        check(ok,"sealed threshold "+text)
        if ok:seals+=1
    observed[text]=true

func inspect_surfaces(district:Dictionary)->void:
    for net in district.nets:
        var h:float=.5*(net.bottom+net.height)
        var c:=Vector3(net.centre[0],h,net.centre[2])
        var axis:=Vector3(sin(net.yaw),0.,cos(net.yaw))
        var tested:=0
        for end in [-1.,1.]:
            var hit:=ray(c+axis*float(end)*2.,c-axis*float(end)*2.)
            if not hit.is_empty() and c.distance_to(hit.position)<.14:tested+=1
        if tested==2:net_checks+=1
        check(tested==2,"two-sided net "+str(net.osm))
    for pair in district.hoops:
        var c:=Vector3(pair.centre[0],1.62,pair.centre[2])
        var post_hits:=0
        for side in [1.,-1.]:
            var along:=Vector3(.05665,0.,1.).normalized()*float(side)
            var post:=ray(c,c+along*16.45)
            if not post.is_empty() and c.distance_to(post.position)>13.58:post_hits+=1
        check(post_hits==2,"two basket posts "+str(pair.osm))
    for ramp in district.ramps:
        var axis:=Vector3(ramp.top[0]-ramp.base[0],0.,ramp.top[2]-ramp.base[2]).normalized()
        # A skewed trapezoid, not a rectangular ramp: stations of equal
        # height are parallel to the interpolated footprint cross-section.
        var north:bool=int(ramp.osm)==1028365831
        var bottom:=Vector3(117.989,0.,1.683) if north else Vector3(82.681,0.,1.185)
        var crest:=Vector3(114.957,0.,1.027) if north else Vector3(85.718034,0.,1.244122)
        for r in ramp.profile.size():
            var pos:Array=ramp.profile[r]
            var pt:=Vector3(pos[0],pos[1],pos[2])
            # Stay just inside the deck seam. A single face need not own its mathematical edge.
            if r==0:pt+=axis*.04
            if r==ramp.profile.size()-1:pt-=axis*.04
            var width:=bottom.lerp(crest,float(r)/16.)
            var n:=0
            for delta in [-.422,-.226,-2./width.length(),0.,2./width.length(),.226,.422]:
                var c:=pt+width*float(delta)
                var hit:=ray(c+Vector3.UP*.84,c-Vector3.UP*.84)
                if not hit.is_empty():
                    var err:float=absf(c.y-hit.position.y)
                    max_profile_error=maxf(max_profile_error,err)
                    if err<.021:
                        n+=1
                        ramp_checks+=1
            check(n==7,"ramp "+str(ramp.osm)+" station "+str(r))
    for link in district.bridges:
        var good:=0
        for at in [0.08,.28,.5,.72,.92]:
            var centre:=Vector3(link.a[0],0.,link.a[2]).lerp(Vector3(link.b[0],0.,link.b[2]),at)
            var floor_hit:=ray(centre+Vector3.UP*1.6,centre-Vector3.UP)
            var deck_hit:=ray(centre+Vector3.UP*7.,centre+Vector3.UP*3.)
            if not floor_hit.is_empty() and not deck_hit.is_empty():
                if absf(floor_hit.position.y)<.018 and absf(deck_hit.position.y-5.62)<.018:good+=1
        check(good==5,"two decks "+str(link.osm))
        if good==5:bridge_count+=1

func independent_checks()->void:
    var guide=root.guide
    var modes:Dictionary=root.campus.manifest.modes
    var district:Dictionary=modes.sports
    check(district.footprints.size()==19 and district.hoops.size()==12 and district.nets.size()==19,"19 outlines, 12 basketball, 19 net courts")
    check(guide.MAPS.size()==9 and guide.PAGES.size()==9 and modes.plans.size()==9,"nine map pages")
    for i in district.landmarks.size():
        var v:Dictionary=district.landmarks[i]
        var tab:=6 if i<12 else 7
        var geo:Dictionary=modes.plans[tab]
        guide.open(guide.GUIDE)
        guide.activate("sport"+str(i))
        await tick(22)
        var pos:=Vector3(v.approach[0],v.approach[1],v.approach[2])
        check(p.is_on_floor() and p.position.distance_to(pos)<.283 and guide._active_tab()==tab,"pin "+str(v.label))
        check(pos.x>=geo.x and pos.x<=geo.x+geo.width and pos.z>=geo.z and pos.z<=geo.z+geo.height,"pin bounds "+str(i))
    inspect_surfaces(district)
    for circuit in district.tracks:
        var path:Array=circuit.circuit
        var start:=Vector3(path[0][0],.12,path[0][1])
        guide.travel(start,-PI*.5,-.066)
        await tick(23)
        var length:=0.
        var at:Vector3=p.position
        var passed:=0
        for target in path.slice(1):
            var ok:bool=await go(target[0],target[1],"track "+str(circuit.osm)+" "+str(passed+1))
            if not ok or not p.is_on_floor() or absf(p.position.y)>.08:break
            passed+=1
            length+=at.distance_to(p.position)
            at=p.position
        check(passed==path.size()-1 and p.position.distance_to(start)<.74 and length>370.,"unbroken lap "+str(circuit.osm)+" %.2f m"%length)
        lap_lengths[str(int(circuit.osm))]=length
    for corridor in [[-1145.6,1141.1,-1031.29,1142.6],[-1161.,1003.7,-1036.,1004.8]]:
        guide.travel(Vector3(corridor[0],.12,corridor[1]),-PI*.5,-.066)
        await tick(24)
        var ok:bool=await go(corridor[2],corridor[3],"underpass "+str(corridor[0]))
        if ok and p.is_on_floor() and absf(p.position.y)<.08:lower_crossings+=1
    check(lower_crossings==2 and bridge_count==2 and net_checks==19 and ramp_checks==238,"two road crossings, both links, 19 net barriers and 238 ramp probes")
    guide.visit(0)
    await tick(26)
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
    root.guide.activate("zy13")
    await tick(28)
    var start:Vector3=p.position
    check(p.is_on_floor() and p.in_park() and root.guide._active_tab()==5,"Zhiyuan 14 departure")
    scoring=true
    uptime=0
    start_us=Time.get_ticks_usec()
    last=p.position
    for node in WALK_SW.slice(1):
        if not await go(node[0],node[1],"Southwest "+str(stops+1)):break
        stops+=1
        if node.size()>2:landing(int(node[2]))
    scoring=false
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    var ticks:=uptime
    check(stops==WALK_SW.size()-1 and distance>3000. and p.position.distance_to(start)<.73,"southwest loop %.2f m"%distance)
    check(observed.size()==17 and seals==11,"11 door checks, 6 sport centres")
    check(falls==0 and teleports==0 and off_floor==0 and low>-.052 and high>5.6 and high<5.72 and off_field==0 and dropped==0,"continuous ground and upper crossings without falls")
    await independent_checks()
    var file:=FileAccess.open(dir.path_join("sports.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"metres_xz":distance,"seconds_simulated":float(ticks)/60.,"seconds_wall":elapsed,"ticks":ticks,
        "stops":stops,"points":observed,"entrances":seals,"track_lengths":lap_lengths,"nets":net_checks,"upper":bridge_count,"underpasses":lower_crossings,
        "max_profile_error":max_profile_error,"ramp_samples":ramp_checks,"out_of_district":off_field,"drops":dropped,"falls":falls,
        "off_floor":off_floor,"discontinuities":teleports,"low":low,"high":high,
        "failures":failures,"samples":path_log,"graphics_validated":false}))
    file.close()
    print("END SPORTS failures=",failures," stops=",stops," metres=",distance," time=",elapsed)
    root.sound.set_process(false)
    for channel in root.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    for drain in 20:
        OS.delay_msec(10)
        await get_tree().process_frame
    get_tree().quit(0 if failures==0 else 1)

