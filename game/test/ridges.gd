extends Node
## Independent traversal checks. Inspect six representative angled rows and each
## group in collision space, then walk a continuous three-row section at two speeds.
var p
var main
var failures:=0
var out_dir:String

func frame(n:int):
    for i in n:await get_tree().physics_frame

func snap(label:String):
    await RenderingServer.frame_post_draw
    var im:=get_viewport().get_texture().get_image()
    check(im.save_png(out_dir.path_join(label+".png"))==OK,"capture "+label)

func check(ok:bool,reason:String)->void:
    if not ok:failures+=1
    print(("PASS " if ok else "FAIL ")+reason)

func across(running:bool,jumping:bool,backward:bool=false)->void:
    var origin:=Vector3(-88.,.1,75.31) if not backward else Vector3(-77.2,.1,75.22)
    p.respawn(origin,-PI*.5+.015+(PI if backward else .0),-.197)
    await frame(21)
    var counted:int=main.sound.rubber_count
    if not running:await snap("speedbumps")
    var ticks:=115 if running else 257
    Input.action_press("go_up")
    if running:Input.action_press("sprint")
    var peak:=0.
    var y0:float=p.camera.global_position.y
    var jolt:=0.
    var floor_misses:=0
    var first:=true
    var crests:=0
    var high:=false
    var slowest:=100.
    for i in ticks:
        if jumping and i==12:Input.action_press("hop")
        if jumping and i==14:Input.action_release("hop")
        await frame(1)
        peak=maxf(peak,p.position.y)
        if not p.is_on_floor():floor_misses+=1
        if i>22:slowest=minf(slowest,p.moving_speed)
        jolt=maxf(jolt,absf(p.camera.global_position.y-y0))
        if not high and p.position.y>.048:
            crests+=1
            high=true
        if p.position.y<.012:high=false
        if first and (p.position.y>.049 if not jumping else p.position.y>.99):
            first=false
            await snap("clear_jump" if jumping else ("bump_run" if running else "bump_step"))
    Input.action_release("go_up")
    Input.action_release("sprint")
    await frame(20)
    var difference:int=main.sound.rubber_count-counted
    print("RIDGES run=",running," jump=",jumping," reverse=",backward," peak_m=",peak,
        " camera_delta_m=",jolt," speed_min=",slowest," contacts=",difference," airborne_ticks=",floor_misses)
    check(p.is_on_floor() and absf(p.position.x-origin.x)>10.1 and p.position.y<.01,"traversal and rest")
    if not jumping:
        check(crests==3 and peak>.05 and peak<.075 and floor_misses==0,"three continuous arcs")
        check(slowest>(5.35 if running else 2.26),"no blocking")
        check(jolt<.014,"stable camera")
        check(difference==3,"one tap per crossing")
    else:
        check(peak>.94 and difference==2,"jump clears first ridge without false contact")

func run(scene:Node):
    main=scene
    p=main.player
    out_dir=OS.get_environment("WHUT_QA_DIR")
    if out_dir=="":out_dir="user://qa"
    DirAccess.make_dir_recursive_absolute(out_dir)
    await frame(8)
    var hits:=0
    var rows:Array=main.campus.manifest.modes.ridges
    for r in rows:
        for shift in [-.72,.0,.72]:
            var center:Vector3=Vector3(r[0],0.,r[1])+Vector3.RIGHT.rotated(Vector3.UP,r[2])*r[3]*shift
            var query:=PhysicsRayQueryParameters3D.create(center+Vector3.UP*.17,center-Vector3.UP*.04,1)
            var hit:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(query)
            if not hit.is_empty() and absf(hit.position.y-.058)<.003:hits+=1
    check(hits==rows.size()*3 and rows.size()>=21,"Jolt surface samples "+str(hits)+" / "+str(rows.size()*3))
    await across(false,false)
    await across(true,false,true)
    await across(true,true)
    p.respawn(Vector3(-86.9,.08,78.36),1.58,-.21)
    await frame(14)
    p.control_enabled=false
    p.camera.global_position=Vector3(-84.48,.36,73.77)
    p.camera.look_at(Vector3(-85.64,.035,75.1))
    await frame(3)
    await snap("bump_detail")
    print("END RIDGES failures=",failures)
    get_tree().quit(0 if failures==0 else 1)
