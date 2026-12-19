extends SceneTree
## Independent black-box gameplay controls. Run at --fixed-fps 60 to exercise all steps.
var play:Node3D
var p:CharacterBody3D
var info:Dictionary
var passes:=0
var fails:=0
var fails_list:Array[String]=[]
var falls:=0
var total_length:=0.
var route_report:Dictionary={}
var report:Dictionary={}
var home_calls:=0

func _initialize()->void:
    call_deferred("_work")

func eq(ok:bool,label:String)->void:
    if ok:
        passes+=1
        print("PASS ",label)
    else:
        fails+=1
        fails_list.append(label)
        print("FAIL ",label)

func key(code:int)->void:
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.pressed=true
    e.device=17
    Input.parse_input_event(e)

func t(wait_frames:int)->void:
    for _i in range(wait_frames):await physics_frame

func ray(at:Vector3,to:Vector3,layers:int)->Dictionary:
    var query:=PhysicsRayQueryParameters3D.create(at,to,layers,[p.get_rid()])
    return p.get_world_3d().direct_space_state.intersect_ray(query)

func xz(a:Vector3)->Vector2:
    return Vector2(a.x,a.z)

func route(id:String)->void:
    var points:Array=info.routes[id]
    var s:=play.campus.xyz(points[0]) as Vector3
    if id=="gate_to_archive":
        key(KEY_G)
    elif id=="bike_side_walk" or id=="archive_to_library":
        p.respawn(s)
    else:play._reset_spawn()
    await t(28)
    eq(xz(p.position).distance_to(xz(s))<.09,id+" starts at actual player spawn")
    var ypeak:=p.position.y
    var last:=p.position
    var dist:=0.
    var reached:=0
    var cam_min:=100.
    var time_steps:=0
    var feet_before:int=play.step_count
    var first_respawn:int=play.respawns
    var last_go:=Vector3.ZERO
    Input.action_press("go_up")
    if id in ["north_walk","sports_loop"]:Input.action_press("sprint")
    for i in range(1,points.size()):
        var target:=play.campus.xyz(points[i]) as Vector3
        var allowed:=ceili(xz(p.position).distance_to(xz(target))*60./2.07)+155
        var got:=false
        var ticks:=0
        for k in range(allowed):
            ticks+=1
            var d:=xz(target-p.position)
            if (d.length()<.31):
                got=true
                break
            p.yaw=atan2(-d.x,-d.y)
            await physics_frame
            var pos:=p.position
            ypeak=maxf(ypeak,pos.y)
            var grounded:=p.is_on_floor()
            if grounded:cam_min=minf(cam_min,p.camera.global_position.distance_to(pos+Vector3.UP*1.96))
            dist+=xz(pos).distance_to(xz(last))
            last=pos
            if pos.y<-1.:
                falls+=1
                break
            if k>25 and xz(pos).distance_to(xz(last_go))<.04:break
            if k%30==0:last_go=pos
        time_steps+=ticks
        if got:
            reached+=1
            eq(absf(p.position.y-target.y)<.42,"%s waypoint %d height y=%.3f expected %.2f" % [id,i,p.position.y,target.y])
        else:
            eq(false,"%s did not reach point %d; at=%s expected=%s, ticks %d"%[id,i,str(p.position),str(target),ticks])
            break
    Input.action_release("go_up")
    Input.action_release("sprint")
    await t(20)
    eq(reached==points.size()-1,id+" reached all route waypoints")
    eq(play.respawns==first_respawn,id+" did not respawn")
    eq(p.is_on_floor(),id+" ends grounded")
    eq(play.step_count>feet_before+5,id+" footstep events from actual input motion")
    eq(cam_min>.62,id+" camera clears actor on route")
    if id in ["west_entry","east_entry"]:
        eq(ypeak>3.29 and ypeak<3.56,id+" walks both reconstructed stair levels")
    route_report[id]={"distance":snappedf(dist,.01),"goals":reached,"expected_goals":points.size()-1,
       "peak_y":snappedf(ypeak,.001),"cam_min":snappedf(cam_min,.001),"frames":time_steps,
       "footsteps":play.step_count-feet_before, "final_pos":str(p.position)}
    total_length+=dist
    print("ROUTE ",JSON.stringify(route_report[id])," ",id)

func _work()->void:
    play=load("res://mafangshan_east_frontages.tscn").instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    await t(32)
    eq(not info.is_empty(),"standalone player scene has data")
    eq(root.get_node_or_null("MafangshanEastFrontages")!=null,"standalone scene entry point")
    eq(play.campus.surfaces.has("glass"),"GLB materials imported into glass override")
    eq(play.campus.glasses.size()==1 and play.campus.foliage.size()==2,"surface, glass and two alpha-cut foliage shader kinds")
    eq(play.campus.static_objects.size()>80,"site fixture has independent walls and paths")
    eq(play.campus.info.venue.lane_count==8,"eight track lanes")
    eq(play.player.camera.is_current(),"existing game controller provides active camera")
    eq(p.is_on_floor(),"known v0.1 default spawn stands on ground")
    eq(play.campus.get_node_or_null("ME_FrontageOverlay")!=null,"additive extension visibility")
    eq(play.campus.get_node_or_null("ME_Artwork")!=null,"v0.1 core still present")
    eq(play.campus.get_node_or_null("SliceBoundary")==null and play.campus.get_node_or_null("ExtendedSliceBoundary")!=null,"west gameplay border moved, site outline remains source")
    eq(play.campus.info.origin_xz_m==[768.,-768.],"local map origin unchanged")
    eq(play.campus.frontage.gate.main_gate_exact_structure_dimensions==null,"estimated dimensions not reported as actual gate data")
    var basep:=p.position
    key(KEY_B)
    await t(37)
    eq(absf(p.position.z+79.09)<15. and p.is_on_floor(),"B reaches playable library plaza")
    key(KEY_R)
    await t(31)
    eq(xz(p.position).distance_to(xz(basep))<.04,"R returns to same pre-extension spawn")
    eq(play.lighting.period==(0 if OS.get_cmdline_user_args().has("--classic") else 1),"entry has requested classic/day or cinematic/dusk period")
    var first:=play.cinematic as bool
    key(KEY_F7)
    await t(5)
    eq(play.cinematic!=first,"F7 toggles grades without swapping scene")
    key(KEY_F7)
    await t(5)
    eq(play.cinematic==first,"F7 restores exact grade state")
    key(KEY_L)
    await t(138)
    eq(play.lighting.period==(1 if OS.get_cmdline_user_args().has("--classic") else 2),"L cycles selected time")
    play.lighting.set_time(1,true)
    await t(3)
    var expected:=Vector3(sin(-.72)*cos(.208),sin(.208),cos(-.72)*cos(.208))
    if first:
        var dir:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        eq(dir.distance_to(expected)<.0004,"regional sunset sky follows expected orientation")
        eq(play.sunlight.global_basis.z.normalized().distance_to(dir)<.0004,"runtime sun and sky share same direction")
    var quality:=play.detailed as bool
    key(KEY_Q)
    await t(5)
    eq(play.detailed!=quality,"Q changes quality only")
    key(KEY_Q)
    await t(5)
    eq(play.detailed==quality,"Q recovers exact prior quality")
    key(KEY_P)
    await t(6)
    var snap0:Vector3=play.postcard.global_position
    eq(play.postcard.is_current() and not p.control_enabled,"P switches to architectural postcard view")
    key(KEY_TAB)
    await t(6)
    eq(play.postcard.global_position.distance_to(snap0)>4.,"Tab cycles actual postcard cameras")
    key(KEY_P)
    await t(6)
    eq(p.camera.is_current() and p.control_enabled,"P returns to gameplay")
    play.home_requested.connect(func():home_calls+=1)
    key(KEY_F6)
    await t(4)
    eq(home_calls==1 and is_instance_valid(play),"F6 uses additive return hook once without teardown races")
    if first:
        play.lighting.set_time(0,true)
        await t(6)
        expected=Vector3(sin(.97)*cos(.745),sin(.745),cos(.97)*cos(.745))
        var noon:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        eq(noon.distance_to(expected)<.0004,"East daytime sun and sky use consistent high-angle clear light")
        eq(play.sunlight.global_basis.z.normalized().distance_to(noon)<.0004,"day physical sun shares backdrop direction")
        eq(play.world.environment.fog_density<.00108 and play.sunlight.light_energy>1.60,"clear-day visibility and directional separation")
    for id in ["west_entry","east_entry","sports_loop","north_walk","gate_to_archive","bike_side_walk","archive_to_library"]:
        await route(id)
    var hall:Dictionary=info.venue
    var front:=play.campus.xyz(hall.front_direction) as Vector3
    var midpoint:=Vector3.ZERO
    for pt in [hall.footprint_xz[1],hall.footprint_xz[2]]:
        midpoint+=Vector3(pt[0],0,pt[1])*.5
    var col:=ray(midpoint+front*1.8+Vector3.UP*5.,midpoint-front*2.+Vector3.UP*5.,1)
    eq(not col.is_empty() and col.collider.get_meta("evidence","")=="w264580783","collision from mapped sports hall shell")
    var gate:Dictionary=play.campus.frontage.gate
    var gx:Vector3=play.campus.xyz(gate.entry_xz_approx)
    var forward:Vector3=play.campus.xyz(gate.axis)
    var across:Vector3=play.campus.xyz(gate.side_axis)
    var fg:=ray(gx-forward*11.+across*11.83+Vector3.UP,gx+forward*.2+across*11.83+Vector3.UP,1)
    eq(not fg.is_empty() and fg.collider.get_meta("evidence","")=="gate_composition_dimensions_inferred","physical side masonry is present, not a no-clip prop")
    var inside:=ray(gx+Vector3.UP*1.13-forward*7.0,gx+Vector3.UP*1.13+forward*6.,1)
    eq(inside.is_empty(),"public gate center permits character movement")
    play._reset_spawn()
    await t(19)
    p.yaw=0.
    Input.action_press("hop")
    var peak:=p.position.y
    for j in range(81):
        await physics_frame
        peak=maxf(peak,p.position.y)
        if j==2:Input.action_release("hop")
    eq(peak>.76 and peak<1.27,"jump responds naturally")
    eq(p.is_on_floor(),"jump lands normally")
    eq(falls==0,"zero falling events")
    print("ME_FRONT_QA ",JSON.stringify({"passes":passes,"fails":fails,"failures":fails_list,"routes":route_report,
        "distance_m":snappedf(total_length,.01),"falls":falls,"physics":"Jolt Physics","rendered":false}))
    play.queue_free()
    await t(9)
    quit(1 if fails else 0)
