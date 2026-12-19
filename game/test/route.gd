extends Node
## Closed-loop input test using real Godot physical key and relative-mouse events.
## It never warps the character along the walking route.
var p
var root
var dir: String
var failures:=0
var distance:=0.0
var falls:=0
var uptime:=0
var path_log: Array=[]
var last: Vector3
var worst_ms:=0.
var captures:=0
var start_us:int

func check(ok: bool, note: String) -> void:
    if not ok: failures+=1
    print(("PASS " if ok else "FAIL ") +note)

func key(code: Key,down: bool) -> void:
    var e:=InputEventKey.new()
    e.device=17
    e.keycode=code
    e.physical_keycode=code
    e.pressed=down
    if code==KEY_SHIFT:
        e.shift_pressed=down
    Input.parse_input_event(e)

func look(angle: float,tilt: float) -> void:
    var mouse:=InputEventMouseMotion.new()
    mouse.device=17
    mouse.relative=Vector2(angle_difference(angle,p.yaw),p.pitch-tilt)/p.sensitivity
    mouse.screen_relative=mouse.relative
    Input.parse_input_event(mouse)

func tick(n=1) -> void:
    for i in n:
        await get_tree().physics_frame
        var now:Vector3=p.position
        distance+=Vector2(last.x-now.x,last.z-now.z).length()
        if now.y<-.1:falls+=1
        if uptime%20==0:
            path_log.append([uptime,snappedf(now.x,.01),snappedf(now.y,.01),snappedf(now.z,.01)])
        last=now
        uptime+=1

func shot(s: String) -> void:
    if DisplayServer.get_name()=="headless":
        print("SKIP GPU capture: ",s)
        return
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    check(img.save_png(dir.path_join(s+".png"))==OK,"capture "+s)
    captures+=1

func go(x: float,z: float,name: String) -> bool:
    var t:=Vector2(x,z)
    var start:=Vector2(p.position.x,p.position.z)
    var angle:=atan2(-(x-start.x),-(z-start.y))
    look(angle,-.061)
    await tick(5)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    var budget:=int(start.distance_to(t)/4.5*60.)+61
    for i in budget:
        var remaining:=t-Vector2(p.position.x,p.position.z)
        if remaining.length()<.69:break
        if i%12==0:
            look(atan2(-remaining.x,-remaining.y),-.061)
        await tick()
    key(KEY_W,false)
    key(KEY_SHIFT,false)
    await tick(14)
    var diff:=t.distance_to(Vector2(p.position.x,p.position.z))
    check(diff<.68 and p.is_on_floor(),"continuous route: "+name+" at "+str(p.position))
    return diff<.68

func run(scene: Node) -> void:
    root=scene
    p=root.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    last=p.position
    await tick(26)
    start_us=Time.get_ticks_usec()
    print("WALK TEST ",RenderingServer.get_video_adapter_name()," ",get_window().size)
    for stop in [[0.,21.94,"stairs"],[0.,75.51,"crossing"],[-54.95,75.61,"lane"],
                 [-115.75,76.5,"crosswalk"],[-115.55,85.59,"pond"]]:
        if not await go(stop[0],stop[1],stop[2]):
            await shot("route_failure")
            break
        if stop[2]=="lane":
            await shot("route_lane")
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    check(distance>212 and falls==0,"swept distance = %.2f m; out-of-bounds frames = %d" % [distance,falls])
    print("ROUTE SIM ticks=",uptime," time_s=%.3f"%elapsed)
    look(PI,-.089)
    await tick(30)
    await shot("route_water")
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    await tick(120)
    key(KEY_W,false)
    key(KEY_SHIFT,false)
    await tick(14)
    check(p.position.z>87.0 and p.position.z<92.20 and p.position.y>=-.06,"rail holds "+str(p.position))
    var at_wall:float=p.position.z
    key(KEY_SPACE,true)
    key(KEY_W,true)
    await tick(2)
    key(KEY_SPACE,false)
    await tick(48)
    key(KEY_W,false)
    await tick(12)
    check(absf(p.position.z-at_wall)<.23 and p.position.y<.06 and p.is_on_floor(),"cannot jump onto or over rail "+str(p.position))
    var file:=FileAccess.open(dir.path_join("route.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"distance_m":distance,"falls":falls,"samples":path_log}))
    file.close()
    print("END ROUTE failures=",failures)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)

func drain_test_audio()->void:
    if DisplayServer.get_name()!="headless":return
    root.sound.set_process(false)
    for channel in root.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    for drain in 20:
        OS.delay_msec(10)
        await get_tree().process_frame
