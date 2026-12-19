extends "res://test/nanhu_run.gd"
## Western dormitory and court loop, no jumps or teleports during the score.
## Pin travel and separate court walks occur only afterwards.
const WALK_ZH:=[

    [-1046.54,325.09],[-1046.49,340.28],[-1148.17,340.16],[-1149.4,331.47],
    [-1154.06,324.02],[-1161.33,319.09],[-1170.01,317.51],[-1178.58,319.56],
    [-1185.59,324.88],[-1189.86,332.56],[-1206.82,326.55],[-1270.35,304.18],
    [-1280.68,316.69],[-1294.96,338.85],[-1310.53,367.06],[-1332.39,355.17,8],
    [-1310.53,367.06],[-1321.42,389.76],[-1330.11,386.1,9],[-1321.42,389.76],
    [-1329.39,409.07],[-1333.99,422.75],[-1337.3,435.31],[-1339.7,452.15],
    [-1375.9,451.55],[-1375.77,443.53,10],[-1375.9,451.55],[-1409.22,450.77],
    [-1417.52,435.05],[-1422.92,437.9,4],[-1417.52,435.05],[-1434.86,402.21],
    [-1437.03,403.35,5],[-1434.86,402.21],[-1444.33,384.27],[-1452.59,354.46],
    [-1495.44,364.5,7],[-1494.11,352.98,17],[-1492.3,362.23],[-1452.59,354.46],
    [-1421.68,348.77],[-1423.26,340.18,16],[-1421.68,348.77],[-1415.58,348.45,6],
    [-1452.59,354.46],[-1444.33,384.27],[-1409.22,450.77],[-1398.91,470.42],
    [-1401.77,471.92,3],[-1398.91,470.42],[-1381.18,502.74],[-1387.66,506.48,2],
    [-1381.18,502.74],[-1360.9,537.9],[-1365.81,540.74,1],[-1360.9,537.9],
    [-1347.22,561.56],[-1342.41,568.43],[-1351.7,575.3,0],[-1342.41,568.43],
    [-1331.94,579],[-1330.71,605.52],[-1336.62,605.79,15],[-1330.71,605.52],
    [-1275.76,607.74],[-1275.62,603.94,13],[-1275.76,607.74],[-1239.88,609.06],
    [-1173.96,611.48],[-1173.38,572.67],[-1213.31,572.07,12],[-1173.38,572.67],
    [-1172.17,490.56],[-1211.6,489.98,11],[-1172.17,490.56],[-1171.64,453.98],
    [-1235.8,453.46],[-1284.27,452.85],[-1284.3,455.1,14],[-1284.27,452.85],
    [-1246.01,453.29],[-1245.97,410.01],[-1250.46,409.93],[-1252.97,392.39,18],
    [-1244.02,392.27],[-1244.07,409.64],[-1215.62,408.8],[-1171.5,408.4],
    [-1170.14,359.97],[-1162.97,358.96],[-1156.55,355.63],[-1151.61,350.35],
    [-1148.17,340.16],[-1046.49,340.28],[-1046.54,325.09]
]
var off_floor:=0
var seals:=0
var court_count:=0
var observed:={}

func tick(n=1)->void:
    for _frame in n:
        await super.tick()
        if scoring and not p.is_on_floor():off_floor+=1

func landing(i:int)->void:
    var place:Dictionary=root.campus.manifest.modes.zhiyuan.landmarks[i]
    var text:=str(place.label)
    var a:Array=place.approach
    var target:=Vector3(a[0],a[1],a[2])
    check(p.position.distance_to(target)<.704 and p.is_on_floor(),"arrived "+text)
    check(root.guide._active_tab()==5 and p.in_park() and not p.in_link(),"west dorm guide "+text)
    check(root.guide._locate(p.position)==text,"destination HUD "+text)
    check((root.sound.terrain(p.position)&128)==0,"paved landing "+text)
    if place.door!=null:
        var b:Array=place.door
        var expected:=Vector3(b[0],1.316,b[2])
        var eye:Vector3=p.position+Vector3.UP*1.316
        var hit:=ray(eye,expected+(expected-eye).normalized()*.77)
        var ok:bool=not hit.is_empty() and hit.position.distance_to(expected)<.44
        check(ok,"sealed ground-floor entrance "+text)
        if ok:seals+=1
    observed[text]=true

func independent_checks()->void:
    var guide=root.guide
    var modes:Dictionary=root.campus.manifest.modes
    var district:Dictionary=modes.zhiyuan
    var geo:Dictionary=modes.plans[5]
    check(district.block_count==24 and district.courts.size()==10,"24 building outlines, 10 court rectangles")
    check(guide.MAPS.size()==9 and guide.PAGES.size()==9 and modes.plans.size()==9,"nine map pages")
    for i in district.landmarks.size():
        var v:Dictionary=district.landmarks[i]
        guide.open(guide.GUIDE)
        guide.activate("zy"+str(i))
        await tick(22)
        var pos:=Vector3(v.approach[0],v.approach[1],v.approach[2])
        check(p.is_on_floor() and p.position.distance_to(pos)<.283 and guide._active_tab()==5,"pin "+str(v.label))
        check(pos.x>=geo.x and pos.x<=geo.x+geo.width and pos.z>=geo.z and pos.z<=geo.z+geo.height,"pin bounds "+str(i))
    for row in district.courts:
        var c:=Vector3(row.centre[0],1.618,row.centre[2])
        var post_hits:=0
        for side in [1.,-1.]:
            var along:=Vector3(-.01147,0.,1.).normalized()*float(side)
            var post:=ray(c,c+along*16.45)
            if not post.is_empty() and c.distance_to(post.position)>14.:post_hits+=1
        check(post_hits==2,"two posts "+str(row.osm))
        var start:=Vector3(c.x-6.75,.12,c.z-.064)
        guide.travel(start,-PI*.5,-.066)
        await tick(23)
        var ok:bool=await go(c.x+6.75,c.z+.064,"mid-court "+str(row.osm))
        check(ok and p.is_on_floor(),"midcourt unobstructed "+str(row.osm))
        if ok and p.is_on_floor():court_count+=1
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
    root.guide.activate("boxue4")
    await tick(28)
    var start:Vector3=p.position
    check(p.is_on_floor() and p.in_park() and root.guide._active_tab()==4,"Boxue West point")
    scoring=true
    uptime=0
    start_us=Time.get_ticks_usec()
    last=p.position
    for node in WALK_ZH.slice(1):
        if not await go(node[0],node[1],"Zhiyuan "+str(stops+1)):break
        stops+=1
        if node.size()>2:landing(int(node[2]))
    scoring=false
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    var ticks:=uptime
    check(stops==WALK_ZH.size()-1 and distance>1610. and p.position.distance_to(start)<.73,"western loop %.2f m"%distance)
    check(observed.size()==19 and seals==18,"eighteen door checks and basketball centre")
    check(falls==0 and teleports==0 and off_floor==0 and low>-.052 and high<.1,"continuous ground without falls")
    await independent_checks()
    var file:=FileAccess.open(dir.path_join("zhiyuan.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"metres_xz":distance,"seconds_simulated":float(ticks)/60.,"seconds_wall":elapsed,"ticks":ticks,
        "stops":stops,"points":observed,"entrances":seals,"courts":court_count,"falls":falls,
        "off_floor":off_floor,"discontinuities":teleports,"low":low,"high":high,
        "failures":failures,"samples":path_log,"graphics_validated":false}))
    file.close()
    print("END ZHIYUAN failures=",failures," stops=",stops," metres=",distance," time=",elapsed)
    root.sound.set_process(false)
    for channel in root.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    for drain in 20:
        OS.delay_msec(10)
        await get_tree().process_frame
    get_tree().quit(0 if failures==0 else 1)

