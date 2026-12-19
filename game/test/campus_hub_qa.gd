extends SceneTree
## Cross-scene regressions use real keyboard events and original CharacterBody3D.
var checks:=0
var failures:=0
var steps:Array=[]
var states:Array=[]
var router:Node

func _initialize()->void:
    call_deferred("run")

func ok(flag:bool,note:String)->void:
    checks+=1
    if not flag:failures+=1
    print(("PASS " if flag else "FAIL ")+note)
    steps.append({"pass":flag,"name":note})

func ticks(n:int)->void:
    for i in n:await physics_frame

func send_key(k:Key,on:bool,shift:=false,ctrl:=false)->void:
    var e:=InputEventKey.new()
    e.keycode=k
    e.physical_keycode=k
    e.pressed=on
    e.device=0
    e.shift_pressed=shift
    e.ctrl_pressed=ctrl
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func tap(k:Key,shift:=false,ctrl:=false)->void:
    send_key(k,true,shift,ctrl)
    await process_frame
    send_key(k,false,shift,ctrl)
    await process_frame

func wait_scene(want:String)->bool:
    for i in 180:
        if router.active_id==want and not router.busy:
            await ticks(17)
            return true
        await process_frame
    return false

func camera_live(scene:Node)->bool:
    var c:Camera3D=root.get_camera_3d()
    return is_instance_valid(c) and scene.is_ancestor_of(c) and c.global_position.is_finite()

func walk_on_spawn(name:String,actor:CharacterBody3D)->void:
    var old:Vector3=actor.position
    if paused:
        await tap(KEY_ESCAPE)
        await ticks(8)
    # Verify the original W binding and then exercise its mapped action.
    # Physical press/release is covered by the embedded component QA runners.
    var binding:=InputEventKey.new()
    binding.physical_keycode=KEY_W
    ok(InputMap.event_is_action(binding,"go_up"),name+" W remains bound")
    Input.action_press("go_up")
    await ticks(58)
    Input.action_release("go_up")
    await ticks(16)
    var dist:=old.distance_to(actor.position)
    ok(dist>1.7 and dist<3.3 and actor.is_on_floor(),name+" walking physics from mapped action, displacement %.2fm"%dist)

func hub_return(old_id:String,via:Key=KEY_F2)->void:
    var old:WeakRef=weakref(current_scene)
    await tap(via)
    var done:=await wait_scene("HUB")
    ok(done and current_scene.scene_file_path=="res://campus_hub/hub.tscn",old_id+" returns to hub via F2")
    ok(old.get_ref()==null and root.get_camera_3d()==null,old_id+" unloads old scene/camera")
    ok(current_scene.chosen==old_id,"hub restores "+old_id+" selection")

func run()->void:
    router=root.get_node_or_null("WutCampusHub")
    if router==null:
        push_error("Missing WutCampusHub autoload")
        quit(1);return
    router.reached.connect(func(id,scene):states.append({"id":id,"scene":scene.scene_file_path}))
    var load_ok:=change_scene_to_file("res://campus_hub/hub.tscn")
    if load_ok!=OK:quit(1);return
    await scene_changed
    await process_frame
    ok(ProjectSettings.get_setting("application/run/main_scene")=="res://campus_hub/hub.tscn","merged project opens hub by default")
    ok(current_scene.cards.size()==23 and current_scene.chosen=="NN","twenty-three destinations and North focus")
    var code:="NN"
    for info:Dictionary in router.entries:
        code=str(info.id)
        ok(router.available(code) and not current_scene.cards[code].disabled,code+" real scene and active card")
        ok(current_scene.overview.shapes[code].size()>=72,code+" local atlas shapes accessible")
    ok(not router.visit("UNKNOWN") and router.active_id=="HUB" and not router.busy,"unknown destinations cannot initiate a switch")
    for id in ["ME07","ME06","YT05","NG08","MW04","ML07","NN09","NN08","MEL","YTW","MEQ","NN7","MWY","YTN"]:
        await tap(KEY_UP)
        ok(current_scene.chosen==id and current_scene.overview.selected==id,"Up wraps and focuses "+id)
    for i in 14:await tap(KEY_DOWN)
    ok(current_scene.chosen=="NN" and current_scene.overview.selected=="NN","last Down wraps to first card and refreshes atlas")
    var east_ready:bool=router.available("ME")
    if east_ready:
        ok(not current_scene.cards.ME.disabled,"East card enabled only with real scene")
    else:
        ok(current_scene.cards.ME.disabled and not router.available("ME"),"East grayed and unavailable")
        var before:Node=current_scene
        await tap(KEY_5)
        await ticks(8)
        ok(before==current_scene and router.active_id=="HUB" and current_scene.note.text.contains("还没有"),"East numeric input cannot fake a completed visit")
    await tap(KEY_1)
    ok(not router.visit("YT"),"another visit is refused while loading")
    var arrived:=await wait_scene("NN")
    ok(arrived and current_scene.scene_file_path=="res://main.tscn" and camera_live(current_scene),"1 enters original North gameplay")
    var p:CharacterBody3D=current_scene.player
    ok(p.is_on_floor() and p.position.distance_to(p.START)<.35,"North spawn stays at Aite plaza")
    await walk_on_spawn("North",p)
    paused=true
    await hub_return("NN")
    ok(not paused and not Input.is_action_pressed("go_up"),"hub escapes scene pause and clears movement")
    await tap(KEY_2)
    arrived=await wait_scene("NS")
    ok(arrived and current_scene.scene_file_path=="res://main.tscn" and camera_live(current_scene),"2 opens South in the linked North–South scene")
    p=current_scene.player
    var summit:Array=current_scene.campus.manifest.modes.hill.summit
    var high:=Vector3(summit[0],summit[1],summit[2])
    ok(p.is_on_floor() and p.position.distance_to(high)<.53,"South at verified Bole Hill summit")
    var tunnel:Dictionary=current_scene.campus.manifest.modes.tunnel
    ok(tunnel.stations.size()>20 and tunnel.reconstructed_pedestrian_lane and p.has_method("in_link"),"South merge retained real gameplay passage dataset")
    ok(current_scene.campus.manifest.modes.has("boxue"),"South retains South 03 Boxue route")
    ok(current_scene.campus.manifest.modes.boxue.landmarks.size()==9,"integrated South uses the pinned nine Boxue landmarks")
    await hub_return("NS")
    await tap(KEY_2,true)
    arrived=await wait_scene("NS")
    ok(arrived and camera_live(current_scene),"Shift+2 loads South with a live camera")
    if not arrived:quit(1);return
    p=current_scene.player
    var modes:Dictionary=current_scene.campus.manifest.modes
    ok(modes.zhiyuan.landmarks.size()==19 and modes.sports.landmarks.size()==17 and modes.plans.size()==9 and modes.southeast.landmarks.size()==13 and modes.southeast.portals.size()==3,"three districts and nine map tabs preserved")
    var arena:Dictionary=modes.sports.landmarks[13]
    var dest:=Vector3(arena.approach[0],arena.approach[1],arena.approach[2])
    ok(arena.label=="体育馆北门" and p.position.distance_to(dest)<.29 and p.is_on_floor(),"Shift+2 first step is grounded at arena north")
    await tap(KEY_M)
    ok(current_scene.guide.page==current_scene.guide.GUIDE and current_scene.guide.tab==7 and paused,"M opens sports centre tab and pauses")
    await tap(KEY_TAB)
    ok(current_scene.guide.tab==8 and current_scene.guide.PAGES[8]=="卓园与越园","Tab from arena opens the southeast map")
    await tap(KEY_TAB)
    ok(current_scene.guide.tab==0,"Tab wraps from ninth map to first")
    await tap(KEY_M)
    ok(not paused and current_scene.guide.page==current_scene.guide.WALK,"M closes and releases pause")
    await hub_return("NS")
    ok(not router.visit("NS",true,true) and not router.visit("NN",false,true),"ambiguous or misplaced modifiers refused")
    await tap(KEY_2,true,true)
    await tap(KEY_1,false,true)
    ok(not router.busy and router.active_id=="HUB","Ctrl+Shift+2 and Ctrl+1 leave the hub untouched")
    await tap(KEY_2,false,true)
    arrived=await wait_scene("NS")
    ok(arrived and camera_live(current_scene),"Ctrl+2 reaches South with a live camera")
    if not arrived:quit(1);return
    p=current_scene.player
    var se:Array=current_scene.campus.manifest.modes.southeast.landmarks
    var selected:Dictionary=router.entry("NS").civil
    var idx:int=router.landmark_index(se,selected)
    ok(idx==12 and se[idx].label=="土木工程教学实验中心","civil shortcut binds the named OSM site")
    var shuffled:Array=se.duplicate()
    shuffled.reverse()
    ok(router.landmark_index(shuffled,selected)==0 and router.landmark_index(shuffled+shuffled,selected)==-1 and router.landmark_index([],selected)==-1,"civil shortcut order-independent; refuse missing or duplicate doors")
    var exp:=Vector3(-830.739,.0,692.499)
    ok(p.is_on_floor() and p.position.distance_to(exp)<.12 and absf(p.yaw+1.58766)<.001,"Ctrl+2 grounded west forecourt and door facing: "+str(p.position))
    await tap(KEY_M)
    ok(paused and current_scene.guide.tab==8 and current_scene.guide.page==current_scene.guide.GUIDE,"M opens ninth map directly at the forecourt")
    await tap(KEY_M)
    await walk_on_spawn("Civil",p)
    await hub_return("NS")
    current_scene.select("MW")
    await process_frame
    await tap(KEY_ENTER)
    arrived=await wait_scene("MW")
    ok(arrived and current_scene.scene_file_path=="res://mafangshan_west.tscn" and camera_live(current_scene),"focused West card activates on Enter")
    if not arrived:quit(1);return
    p=current_scene.player
    ok(p.is_on_floor() and current_scene.campus.data.zone=="MW" and current_scene.fall_resets==0,"West at real Pegasus Court spawn")
    await walk_on_spawn("West",p)
    var west_ref:WeakRef=weakref(current_scene)
    await tap(KEY_F6)
    arrived=await wait_scene("NN")
    ok(arrived and west_ref.get_ref()==null and current_scene.scene_file_path=="res://main.tscn","integrated West F6 returns to North")
    await hub_return("NN")
    await tap(KEY_4)
    arrived=await wait_scene("YT")
    ok(arrived and current_scene.scene_file_path=="res://yujiatou/demo.tscn" and camera_live(current_scene),"4 enters pinned Yujiatou v0.1.1")
    p=current_scene.player
    if DisplayServer.get_name()=="headless":
        # Dummy display has no captured mouse. YT intentionally auto-pauses
        # in that case. Enable only its test actor for the spawn/motion check.
        current_scene.set_process(false)
        current_scene.call("_release",false)
        await ticks(24)
    ok(p.is_on_floor() and absf(p.position.x)<.15 and absf(p.position.z-48.33)<.3,"Yujiatou grounded at local heritage slice")
    await walk_on_spawn("Yujiatou",p)
    await hub_return("YT")
    if east_ready:
        await tap(KEY_5)
        arrived=await wait_scene("ME")
        ok(arrived and current_scene.scene_file_path==str(router.entry("ME").scene) and camera_live(current_scene),"5 enters the East slice")
        if not arrived:quit(1);return
        var e:CharacterBody3D=current_scene.player
        ok(e.is_on_floor() and current_scene.campus.info is Dictionary,"East grounded at local landmark slice")
        await walk_on_spawn("East",e)
        await hub_return("ME")
        await tap(KEY_5)
        arrived=await wait_scene("ME")
        ok(arrived,"East can be entered again after unloading")
        if not arrived:quit(1);return
        var east_ref:WeakRef=weakref(current_scene)
        await tap(KEY_F6)
        arrived=await wait_scene("NN")
        ok(arrived and east_ref.get_ref()==null,"integrated East F6 returns to North")
        await hub_return("NN")
    var additions:=[["MWL",KEY_6,Vector2(-97.114,-108.830)],["MEF",KEY_7,Vector2(-248.8307,17.5703)],["YTS",KEY_8,Vector2(-8.6556,674.3286)],["MEA",KEY_9,Vector2(105.,-137.)],["YTN",KEY_0,Vector2(174.78,-173.88)],["MWY",KEY_Y,Vector2(198.14,-76.22)],["NN7",KEY_N,Vector2(69.1575,-317.5261)],["MEQ",KEY_K,Vector2(-21.8774,-244.96435)],["YTW",KEY_U,Vector2(-183.96,94.72)],["MEL",KEY_T,Vector2(-103.50466,-376.11294)]]
    for spec in additions:
        code=spec[0]
        await tap(spec[1])
        arrived=await wait_scene(code)
        ok(arrived and current_scene.scene_file_path==str(router.entry(code).scene) and camera_live(current_scene),code+" direct scene, live camera")
        if not arrived:quit(1);return
        p=current_scene.player
        if code in ["YTS","YTN","YTW"] and DisplayServer.get_name()=="headless":
            current_scene.set_process(false)
            current_scene.call("_release",false)
            await ticks(24)
        var initial:=Vector2(p.position.x,p.position.z)
        ok(p.is_on_floor() and initial.distance_to(spec[2])<.30,code+" distinct landmark spawn "+str(p.position))
        ok(p.control_enabled and p.camera.current and p.camera.global_position.distance_to(p.global_position)<7.,code+" begins in player view, no instant camera jump")
        await walk_on_spawn(code,p)
        if code in ["YTS","YTN"]:
            var was:bool=current_scene.guide.visible
            await tap(KEY_TAB)
            ok(current_scene.guide.visible!=was,code+" Tab toggles maritime route")
            await tap(KEY_TAB)
            ok(current_scene.guide.visible==was,code+" Tab restores maritime route")
        if code=="YTW":
            ok(router.westwalk_ready(current_scene,router.entry("YTW")) and current_scene.west.buildings.size()==10,"west connection, two seams and five exterior structures")
            await tap(KEY_TAB)
            ok(current_scene.guide.visible and current_scene.guide.reading==-1,"YTW Tab opens western route map")
            await tap(KEY_ESCAPE)
            ok(not current_scene.guide.visible and p.control_enabled,"YTW first Escape returns to player")
            await tap(KEY_P)
            ok(current_scene.view_index==1 and current_scene.look.current and not p.control_enabled,"YTW postcard cam")
            await tap(KEY_R)
            await ticks(20)
            ok(current_scene.view_index==0 and p.control_enabled and p.camera.current and p.is_on_floor() and Vector2(p.position.x,p.position.z).distance_to(initial)<.05,"YTW R returns from postcard to grounded western origin")
        if code=="YTN":
            await tap(KEY_E)
            ok(current_scene.guide.visible and current_scene.guide.reading==0,"YTN shore field note opened")
            await tap(KEY_ESCAPE)
            ok(not current_scene.guide.visible and current_scene.guide.reading==-1,"YTN note closes to play")
            await tap(KEY_P)
            ok(current_scene.view_index==1 and not p.control_enabled and current_scene.look.current,"YTN first waterfront postcard")
            await tap(KEY_ESCAPE)
            ok(current_scene.view_index==0 and p.control_enabled and p.camera.current,"YTN controls restored")
        if code in ["MEF","MEA","MEQ","MEL"]:
            await tap(KEY_B)
            await ticks(26)
            ok(p.is_on_floor() and p.position.z< -74.,code+" B arrives at library")
            await tap(KEY_G)
            await ticks(26)
            ok(p.is_on_floor() and Vector2(p.position.x,p.position.z).distance_to(Vector2(-243.6368,16.51533))<.25,code+" G returns to gate")
        if code in ["MEA","MEQ","MEL"]:
            var plates:=0
            for label:Label3D in current_scene.campus.find_children("*","Label3D",true,false):
                if label.has_meta("hub04_tablet"):plates+=1
            ok(plates==2,code+" gate retains both corrected tablets")
            await tap(KEY_J)
            await ticks(26)
            ok(p.is_on_floor() and Vector2(p.position.x,p.position.z).distance_to(Vector2(88.18596,-177.68728))<.25,code+" J advances to Hongyi close view")
        if code=="MEQ":
            await tap(KEY_K)
            await ticks(24)
            ok(current_scene.q_active and current_scene.landing.text=="求实楼 · 南庭水景" and p.position.distance_to(Vector3(initial.x,0.,initial.y))<.05 and p.is_on_floor(),"MEQ K restores south garden")
        if code=="MEL":
            ok(router.labs_ready(current_scene,router.entry("MEL")) and current_scene.campus.info.routes.size()==23,"MEL linked campus and all prior East routes")
            await tap(KEY_K)
            await ticks(25)
            ok(current_scene.q_active and not current_scene.lab_postcards and current_scene.landing.text=="求实楼 · 南庭水景","MEL inherited Qiushi camera and title")
            await tap(KEY_P)
            await ticks(3)
            ok(current_scene.scene_snap and current_scene.postcard.current and not p.control_enabled,"MEL shared K deck")
            await tap(KEY_T)
            await ticks(25)
            ok(p.camera.current and p.control_enabled and p.visual.visible and not current_scene.scene_snap and not current_scene.q_active and current_scene.lab_postcards and current_scene.lab_index==0 and p.is_on_floor() and p.position.distance_to(Vector3(initial.x,0.,initial.y))<.05,"MEL T restores the lab street from Qiushi postcard")
        if code=="NN7":
            ok(current_scene.campus.nn_active and current_scene.campus.lane_meshes.size()==3 and current_scene.campus.manifest.boxes.size()==4594,"NN7 uses local northern extension, not Aite fallback")
            await tap(KEY_M)
            ok(paused and current_scene.guide.tab==1 and current_scene.guide.buttons.has("hall14"),"M opens north guide at Xuehai-7")
        if code=="MWY":
            ok(current_scene.campus.data.yifu.plan_uid=="w265390614" and current_scene.campus.data.buildings.size()==50,"MWY real Yifu geometry, not Library fallback")
            await tap(KEY_R)
            await ticks(26)
            ok(p.is_on_floor() and Vector2(p.position.x,p.position.z).distance_to(initial)<.06,"MWY R resets to Luoying Road")
        if code=="MWL":
            await tap(KEY_R)
            await ticks(26)
            ok(p.is_on_floor() and Vector2(p.position.x,p.position.z).distance_to(initial)>60.,code+" R returns to Pegasus Court")
        await hub_return(code)
        if code in ["MEF","MWL","MEA","MWY","MEQ","MEL"]:
            await tap(spec[1])
            arrived=await wait_scene(code)
            ok(arrived,code+" revisited by keyboard")
            if not arrived:quit(1);return
            var origin:WeakRef=weakref(current_scene)
            await tap(KEY_F6)
            arrived=await wait_scene("NN")
            ok(arrived and origin.get_ref()==null and camera_live(current_scene),code+" F6 back to North with camera handoff")
            if not arrived:quit(1);return
            await hub_return("NN")
    await tap(KEY_KP_0)
    arrived=await wait_scene("YTN")
    ok(arrived and camera_live(current_scene),"numpad 0 recalls Waterline")
    if not arrived:quit(1);return
    await hub_return("YTN")
    for pair in [["NN08",KEY_C],["NN09",KEY_J],["ML07",KEY_M],["MW04",KEY_B],["NG08",KEY_G],["YT05",KEY_P],["ME06",KEY_V],["ME07",KEY_E]]:
        await tap(pair[1])
        arrived=await wait_scene(pair[0])
        ok(arrived and camera_live(current_scene) and router.trail_ready(current_scene,pair[0],router.entry(pair[0])),pair[0]+" measured walk opens")
        if not arrived:quit(1);return
        await hub_return(pair[0])
    ok(states.size()==74,"transition count covers all scene cycles")
    var out:=OS.get_environment("WUT_HUB_QA")
    if not out.is_empty():
        DirAccess.make_dir_recursive_absolute(out)
        var f:=FileAccess.open(out.path_join("hub-qa.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify({"pass":checks-failures,"fail":failures,"transitions":states,"assertions":steps,"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"gpu":RenderingServer.get_video_adapter_name()},"  "))
        f.close()
    print("END HUB QA passes=",checks-failures," failures=",failures," transitions=",states.size())
    quit(0 if failures==0 else 1)
