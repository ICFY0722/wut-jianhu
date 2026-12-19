extends Node

var root
var p
var folder: String
var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
    print(("PASS " if ok else "FAIL ") + message)

func wait_ticks(ticks: int) -> void:
    for _i in ticks:
        await get_tree().physics_frame

func shot(name: String) -> void:
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    check(img.save_png(folder.path_join(name+".png"))==OK,"capture "+name)

func run(scene: Node) -> void:
    root = scene
    p = root.player
    folder = OS.get_environment("WHUT_QA_DIR")
    if folder.is_empty(): folder="user://qa"
    DirAccess.make_dir_recursive_absolute(folder)
    print("WHUT QA: ",RenderingServer.get_video_adapter_name()," / ",get_window().size)
    var monitor:=AudioEffectCapture.new()
    monitor.buffer_length=2.0
    AudioServer.add_bus()
    var index:=AudioServer.bus_count-1
    AudioServer.set_bus_name(index,"SoundTest")
    AudioServer.add_bus_effect(index,monitor)
    for channel in root.sound.get_children():
        channel.bus="SoundTest"
    await wait_ticks(28)
    check(p.is_on_floor(),"stands on ground "+str(p.position))
    await shot("arrival")
    p.radius=2.30
    p.focus_height=1.048
    p.pitch=-.065
    await wait_ticks(8)
    await shot("back")
    p.yaw=PI
    await wait_ticks(10)
    await shot("front")
    p.yaw=PI/2.
    await wait_ticks(8)
    await shot("side")
    var view_key:=InputEventKey.new()
    view_key.device=17
    view_key.keycode=KEY_V
    view_key.physical_keycode=KEY_V
    view_key.pressed=true
    Input.parse_input_event(view_key)
    Input.flush_buffered_events()
    await wait_ticks(3)
    view_key=view_key.duplicate()
    view_key.pressed=false
    Input.parse_input_event(view_key)
    await wait_ticks(8)
    check(p.close_up and p.arm>.8 and absf(p.yaw)>3.0,"portrait camera key, arm %.2f yaw %.2f"%[p.arm,p.yaw])
    await shot("portrait")
    p.set_close_up(false)
    p.radius=4.85
    p.focus_height=1.96
    p.yaw=0.0
    p.pitch=-.04
    await wait_ticks(30)
    var start: Vector3 = p.position
    Input.action_press("go_up")
    await wait_ticks(60)
    var walk: float = start.distance_to(p.position)
    check(walk>2.1 and walk<2.8, "walk "+str(walk))
    check(root.sound.step_count>=2 and root.sound.sample_last.begins_with("stone"),"stone footfalls")
    var peak:=0.
    var n:=monitor.get_frames_available()
    if n>0:
        for value in monitor.get_buffer(n):
            peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
    print("MIX sample frames=",n," peak=",peak," driver=",AudioServer.get_driver_name())
    check(peak>.001 and peak<1.,"audio mixed in game")
    AudioServer.remove_bus_effect(index,0)
    Input.action_press("sprint")
    start = p.position
    await wait_ticks(60)
    await shot("sprint")
    var run_m: float = start.distance_to(p.position)
    check(run_m>5.4 and run_m<6.3,"run "+str(run_m))
    Input.action_press("hop")
    await wait_ticks(2)
    Input.action_release("hop")
    await wait_ticks(17)
    check(p.position.y>0.9 and not p.is_on_floor(),"jump "+str(p.position.y))
    await shot("jump")
    await wait_ticks(43)
    check(p.is_on_floor(),"lands")
    check(root.sound.land_count>0,"landing sound")
    Input.action_release("sprint")
    Input.action_release("go_up")
    p.respawn(Vector3(0.,.08,37.91),0.,.22)
    await wait_ticks(10)
    Input.action_press("go_up")
    await wait_ticks(102)
    check(p.is_on_floor() and p.position.y>.26,"ascends entrance steps "+str(p.position))
    await wait_ticks(557)
    Input.action_release("go_up")
    await wait_ticks(12)
    check(p.position.z>13.15 and p.position.z<13.7 and absf(p.position.y-6.12)<.02, "door collision "+str(p.position))
    var e := InputEventMouseMotion.new()
    e.device = 17
    e.relative = Vector2(PI/p.sensitivity,0)
    e.screen_relative = e.relative
    Input.parse_input_event(e)
    await wait_ticks(12)
    check(absf(p.yaw)>3.05 and p.arm<.7,"camera contracts at wall "+str(p.arm))
    Input.action_press("go_up")
    await wait_ticks(648)
    Input.action_release("go_up")
    check(p.position.z>37. and p.is_on_floor() and p.position.y<.08, "descends entrance steps "+str(p.position))
    check(p.arm>4.0,"camera clears wall")
    for pose in [["west",Vector3(24,.04,65.65),.81,.027],["lake",Vector3(-85.0,.05,127),1.65,-.054],
                 ["wave",Vector3(-1.,.04,47.),.63,.155],["spirit",Vector3(-15.,.05,33.3),.23,.45],
                 ["court",Vector3(0.,.05,72.91),.0,.035],["tree",Vector3(-54.,.05,84.8),1.142,-.065],
                 ["door",Vector3(-3.1,6.37,21.05),-.19,.33],["avenue",Vector3(-94,.1,75),-1.475,.011],
                 ["bikes",Vector3(-54.56,.02,54.23),.49,-.065],["school",Vector3(-3.14,.02,85.),-2.78,-.045],
                 ["marker",Vector3(-94.32,.03,81.808),-2.72,-.081],
                 ["towers",Vector3(-117.35,.12,87.8),2.902,.272],
                 ["diamond",Vector3(-85.,.08,123.),2.398,.263],
                 ["annex",Vector3(-59.72,.05,70.5),.31,.15],
                 ["far",Vector3(10.7,.1,127),.08,.228]]:
        p.respawn(pose[1],pose[2],pose[3])
        await wait_ticks(10)
        await shot(pose[0])
    p.respawn(Vector3(-60,.05,130),1.13,-.06)
    await wait_ticks(10)
    Input.action_press("go_up")
    await wait_ticks(38)
    Input.action_release("go_up")
    check(root.sound.sample_last.begins_with("grass"),"grass footfalls")
    p.respawn(Vector3(-85,.05,127),1.65,-.054)
    await wait_ticks(43)
    check(root.sound.water_mix>.85,"lake audio fade-in %.03f"%root.sound.water_mix)
    p.respawn()
    await wait_ticks(44)
    check(root.sound.water_mix<.12,"lake audio fade-out %.03f"%root.sound.water_mix)
    p.control_enabled=false
    p.camera.global_position=Vector3(-19.4,8.35,63.)
    p.camera.look_at(Vector3(2.,5.5,23.))
    await wait_ticks(10)
    await shot("garden")
    root.campus.set_festival(false)
    p.camera.global_position=Vector3(0.,43.,148.)
    p.camera.look_at(Vector3(0.,43.,0.))
    p.camera.fov=41.
    await wait_ticks(12)
    await shot("aite")
    root.campus.set_festival(true)
    p.set_postcard(true)
    await wait_ticks(12)
    await shot("reference")
    p.set_postcard(false)
    for v in [["plaza",Vector3(0.,.15,61.7),0.,-.04],["willows",Vector3(-85,.05,127),1.9,-.032],
              ["towers",Vector3(-117.35,.12,87.8),2.902,.272],
              ["street",Vector3(-32.,.05,75.),1.623,-.06],["rose",Vector3(-80.,.07,127),1.89,-.035]]:
        p.control_enabled=true
        p.respawn(v[1],v[2],v[3])
        root.lighting.select(true,true)
        await wait_ticks(17)
        if v[0]=="rose":p.set_close_up(true)
        await wait_ticks(9)
        await shot("evening_"+v[0])
    p.respawn(Vector3(13.2,.05,54.76),.54,-.026)
    await wait_ticks(26)
    await shot("evening_court")
    check(root.lighting.lanterns.size()>=39 and root.lighting.lanterns[0].visible and root.campus.style_cache.has("warmglass"),"evening lights")
    root.lighting.select(false,true)
    var target:Node3D=root.walkers.crowd[0].root
    var start_walk:Vector3=target.position
    p.control_enabled=false
    for actor_id in [0,1,2]:
        target=root.walkers.crowd[actor_id].root
        var v:Vector3=target.global_transform.basis.z.normalized()
        p.camera.global_position=target.position+Vector3.UP*1.23+v*3.4+v.cross(Vector3.UP)*1.93
        p.camera.look_at(target.position+Vector3.UP*.95)
        await wait_ticks(7)
        await shot("walker"+str(actor_id))
    check(root.walkers.crowd[0].root.position.distance_to(start_walk)>.2,"pedestrian motion")
    print("END QA failures=",failures)
    get_tree().quit(0 if failures==0 else 1)
