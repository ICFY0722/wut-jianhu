extends Node
var main
var p
var ui
var dir:String
var failures:=0

func check(ok:bool,message:String):
    if not ok:failures+=1
    print(("PASS " if ok else "FAIL ")+message)

func frame(count:int=3):
    for i in count: await get_tree().process_frame

func shot(label:String):
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    check(img.save_png(dir.path_join(label+".png"))==OK,"capture "+label)

func key(id:Key):
    for down in [true,false]:
        var e:=InputEventKey.new()
        e.device=17
        e.keycode=id
        e.physical_keycode=id
        e.pressed=down
        Input.parse_input_event(e)
        Input.flush_buffered_events()
        await frame(2)

func move_test(code:Key,axis:Vector3,description:String)->void:
    var start:Vector3=p.position
    var event:=InputEventKey.new()
    event.device=17
    event.keycode=code
    event.physical_keycode=code
    event.pressed=true
    Input.parse_input_event(event)
    Input.flush_buffered_events()
    await frame(20)
    event=event.duplicate()
    event.pressed=false
    Input.parse_input_event(event)
    Input.flush_buffered_events()
    await frame(9)
    var delta:Vector3=p.position-start
    check(delta.dot(axis)>.64 and delta.length()<1.05 and absf(delta.y)<.04,description+" "+str(delta))

func scroll(button:MouseButton)->void:
    var event:=InputEventMouseButton.new()
    event.device=17
    event.position=ui.size*.5
    event.button_index=button
    event.pressed=true
    get_viewport().push_input(event,true)
    await frame(3)

func click(id:String):
    if not ui.buttons.has(id):
        check(false,"no control "+id)
        return
    var where:Vector2=ui.buttons[id].get_center()
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.device=17
        e.position=where
        e.global_position=where
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=down
        get_viewport().push_input(e,true)
        await frame(2)

func run(scene:Node):
    main=scene
    ui=scene.guide
    p=scene.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir=="":dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    await frame(24)
    print("UI RUN ",get_window().size," ",ui.size)
    await shot("hud")
    await move_test(KEY_A,Vector3.LEFT,"A left")
    await move_test(KEY_D,Vector3.RIGHT,"D right")
    await move_test(KEY_S,Vector3.BACK,"S back")
    await move_test(KEY_W,Vector3.FORWARD,"W forward")
    var radius:float=p.radius
    await scroll(MOUSE_BUTTON_WHEEL_UP)
    check(p.radius<radius,"closer wheel")
    await scroll(MOUSE_BUTTON_WHEEL_DOWN)
    check(is_equal_approx(p.radius,radius),"restore camera wheel")
    await key(KEY_ESCAPE)
    check(get_tree().paused and ui.page==ui.PAUSE,"Esc pauses")
    await shot("pause")
    var old:Vector3=p.position
    Input.action_press("go_up")
    await frame(9)
    Input.action_release("go_up")
    check(p.position.distance_to(old)<.001,"player still while paused")
    await click("light")
    check(main.lighting.evening,"click sunset")
    await click("quality")
    check(not main.lighting.high_quality and not main.lake.quality,"performance mode")
    await click("quality")
    check(main.lighting.high_quality and main.lake.quality,"full reflections restored")
    var old_sens:float=p.sensitivity
    await click("faster")
    check(p.sensitivity>old_sens,"mouse sensitivity")
    await click("slower")
    await click("audio")
    check(not main.sound.enabled,"mute")
    await click("audio")
    await click("music")
    check(main.sound.enabled and not main.sound.score,"music independent")
    await key(KEY_N)
    await click("guide")
    check(ui.page==ui.GUIDE and get_tree().paused,"mouse opens guide")
    await shot("guide")
    await click("map2")
    await frame(14)
    check(not get_tree().paused and p.is_on_floor() and absf(p.position.z-127.)<.45 and p.position.x< -83.,"map pin to lake")
    await shot("hud_lake")
    await key(KEY_M)
    await shot("map_lake")
    await key(KEY_2)
    await frame(18)
    check(not get_tree().paused and absf(p.position.x+94)<.21 and p.is_on_floor(),"2 to avenue")
    await key(KEY_M)
    await click("jump3")
    await frame(14)
    check(p.is_on_floor() and absf(p.position.x-10.7)<.21,"click garden")
    await key(KEY_M)
    await key(KEY_5)
    await frame(13)
    check(p.is_on_floor() and absf(p.position.x+117.35)<.21,"5 to twin tower overlook")
    await key(KEY_M)
    await key(KEY_TAB)
    check(ui.tab==1 and ui.buttons.has("map8"),"map tab to residential grounds")
    await shot("map_north")
    await click("map8")
    await frame(16)
    check(p.is_on_floor() and p.position.z< -143.,"9 to Xuehai")
    await shot("xuehai")
    await key(KEY_M)
    await click("tab2")
    await shot("map_park")
    await click("map5")
    await frame(18)
    check(p.is_on_floor() and p.in_park(),"park pin")
    await key(KEY_C)
    check(p.postcard and not p.control_enabled,"postcard shortcut")
    await frame(8)
    await shot("viewfinder")
    await key(KEY_F12)
    await frame(5)
    var vertical:=Image.load_from_file(ui.latest)
    check(absf(float(vertical.get_width())/vertical.get_height()-p.PHOTO_RATIO)<.002,"postcard crop "+str(vertical.get_size()))
    await key(KEY_ESCAPE)
    check(p.control_enabled and not p.postcard and ui.page==ui.WALK,"return from postcard")
    for id in [KEY_6,KEY_7,KEY_8,KEY_0,KEY_1]:
        await key(KEY_M)
        await key(id)
        await frame(18)
        var i:int=9 if id==KEY_0 else id-KEY_1
        var stop:Vector3=ui.STOPS[i][2]
        check(ui.page==ui.WALK and p.is_on_floor() and p.position.distance_to(stop)<.25,"destination "+str(id)+" "+str(p.position))
        await shot("spot"+str((i+1)%10))
    for index in 16:
        await key(KEY_M)
        var page:int=0 if index<4 else 1
        if ui.tab!=page:await click("tab"+str(page))
        await click("hall"+str(index))
        await frame(16)
        var house:Array=main.campus.manifest.modes.houses[index]
        var at:=Vector3(house[3][0],.0,house[3][2])
        check(p.position.distance_to(at)<.26 and p.is_on_floor() and p.arm>3.3 and ui.headline==house[0],"hall "+str(index)+" "+ui.headline+" arm "+str(p.arm))
        if index in [1,4,12,14,15]:await shot("hall"+str(index))
    await key(KEY_R)
    await frame(15)
    check(p.is_on_floor() and p.position.distance_to(p.START)<.25,"reset")
    await key(KEY_G)
    check(not main.campus.exhibit.visible and main.campus.exhibit_body.collision_layer==0,"festival hidden with physics")
    await key(KEY_L)
    await frame(139)
    check(main.lighting.night>.99 and main.lighting.period==2,"night transition")
    await shot("night_plaza")
    await key(KEY_L)
    await frame(139)
    check(main.lighting.dusk<.01 and not main.lighting.lanterns[0].visible,"time transition")
    await key(KEY_H)
    check(not ui.show_hud,"hide HUD")
    await shot("classic")
    p.respawn(Vector3(-18.24,.1,26.92))
    await frame(12)
    await key(KEY_G)
    check(not main.campus.exhibit.visible,"cannot spawn stage under avatar")
    await key(KEY_R)
    await key(KEY_H)
    await key(KEY_G)
    check(main.campus.exhibit.visible and main.campus.exhibit_body.collision_layer==1,"festival physics restored")
    await key(KEY_V)
    await frame(15)
    check(p.close_up,"portrait shortcut")
    await key(KEY_F12)
    await frame(5)
    var photo:=Image.load_from_file(ui.latest)
    check(is_instance_valid(photo) and photo.get_size()==get_window().size,"F12 photo saved at native resolution "+str(photo.get_size()))
    Input.action_press("go_up")
    await frame(4)
    Input.action_release("go_up")
    check(not p.close_up,"moving exits close-up")
    p.respawn(Vector3(.0,-4.,40.))
    await frame(15)
    check(p.is_on_floor() and p.position.distance_to(p.START)<.23,"fall recovery")
    p.respawn(Vector3(-20.,.08,182.8))
    await frame(11)
    await shot("edge")
    ui._focus_lost()
    await frame(2)
    check(get_tree().paused,"focus loss handler")
    await click("resume")
    check(not get_tree().paused,"resume by click")
    print("END UI failures=",failures)
    get_tree().quit(0 if failures==0 else 1)
