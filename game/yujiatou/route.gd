extends Node
## Simulated intent only. The unmodified player script consumes the normal movement actions;
## no teleport, transform writes, direct velocity steering, collision disable or gravity override.
var scene
var player
var failures:Array=[]
var stops:Array=[]
var checks:Array=[]
var distance_m:=0.
var feet_min:=100.
var feet_max:=-100.
var falls:=0
var peak_tick_m:=0.
var airborne_ticks:=0
var ticks:=0
var last:=Vector3.ZERO
var previous_grounded:=false
var tracking:=false
var collisions:=0
var wall_contacts:=0
var during_jump:=false
var jump_peak:=0.

func _physics_process(_delta:float)->void:
    if not tracking:return
    ticks+=1
    var p:Vector3=player.position
    var d:=Vector2(p.x-last.x,p.z-last.z).length()
    distance_m+=d
    peak_tick_m=maxf(peak_tick_m,d)
    last=p
    feet_min=minf(feet_min,p.y)
    feet_max=maxf(feet_max,p.y)
    if p.y < -.25:falls+=1
    if not player.is_on_floor():airborne_ticks+=1
    if during_jump:jump_peak=maxf(jump_peak,p.y)
    if player.is_on_wall():wall_contacts+=1
    if player.get_slide_collision_count()>0:collisions+=1
    previous_grounded=player.is_on_floor()

func check(name_:String,ok:bool)->void:
    checks.append(name_)
    if not ok:
        failures.append(name_)
        print("YT_CHECK_FAIL ",name_," p=",player.position)

func frames(n:int)->void:
    for i in n:await get_tree().physics_frame

func press(key:Key)->void:
    var event:=InputEventKey.new()
    event.device=17
    event.physical_keycode=key
    event.pressed=true
    Input.parse_input_event(event)
    await frames(2)
    event=event.duplicate()
    event.pressed=false
    Input.parse_input_event(event)
    await frames(1)

func face(to:Vector2)->void:
    var v:=to-Vector2(player.position.x,player.position.z)
    player.yaw=atan2(-v.x,-v.y)

func walk(label:String,x:float,z:float,y:=0.,speed_run:=true)->bool:
    var target:=Vector2(x,z)
    var start:=Vector2(player.position.x,player.position.z)
    var budget:=ceili(start.distance_to(target)*(13. if speed_run else 29.))+167
    var best:=9999.
    var stale:=0
    var now:=0
    var m0:=distance_m
    Input.action_press("go_up")
    if speed_run:Input.action_press("sprint")
    for frame in budget:
        var delta:=target-Vector2(player.position.x,player.position.z)
        var d:=delta.length()
        if d<(.532 if speed_run else .168):break
        if d+.011<best:best=d;stale=0
        else:stale+=1
        if stale>76:break
        face(target)
        await frames(1)
        now+=1
    Input.action_release("go_up")
    Input.action_release("sprint")
    await frames(20)
    var residual:=target.distance_to(Vector2(player.position.x,player.position.z))
    var hit:bool=residual<.462 and absf(player.position.y-y)<.11 and player.is_on_floor()
    stops.append({"name":label,"x":snappedf(player.position.x,.001),"y":snappedf(player.position.y,.001),
        "z":snappedf(player.position.z,.001),"error_m":snappedf(residual,.001),
        "ticks":now,"metres":snappedf(distance_m-m0,.001),"hit":hit})
    check("walk:"+label,hit)
    print("YT_STOP ",label," ",player.position," hit=",hit)
    return hit

func door(label:String,x:float)->void:
    if not await walk(label+"_inside_bay",x,1.09,1.68,false):return
    face(Vector2(x,-5))
    var count:=wall_contacts
    Input.action_press("go_up")
    await frames(55)
    Input.action_release("go_up")
    await frames(12)
    check(label+"_backstop_solid",player.position.z>.491 and player.position.z<.75 and absf(player.position.y-1.68)<.06 and wall_contacts>count)
    # Rotate the normal orbit camera into a close wall; the sweep must shorten the arm.
    player.yaw=PI
    player.pitch=.0
    await frames(9)
    check(label+"_camera_wall",player.arm<.42 and player.camera.global_position.z>0.34)
    await walk(label+"_out",x,4.41,1.68,false)

func ray(from:Vector3,to:Vector3,mask:=1)->Dictionary:
    var query:=PhysicsRayQueryParameters3D.create(from,to,mask)
    return scene.get_world_3d().direct_space_state.intersect_ray(query)

func run(level:Node3D)->void:
    scene=level
    player=scene.player
    await frames(30)
    var site=scene.campus
    var rig=scene.lighting
    check("normal_player_and_camera",player.is_on_floor() and player.camera.current and player.visual.skeleton.get_bone_count()>10)
    check("named_footprints",site.buildings.size()==13 and not site.buildings.has("w1073158159"))
    for key in ["w158669493","w158671112","w158671113","portico","courts"]:
        check("import:"+key,site.buildings.has(key))
    var letters:=""
    var glyphs_ready:=true
    for item in site.text_nodes:
        letters+=item.mesh.text
        glyphs_ready=glyphs_ready and item.mesh.font.has_char(item.mesh.text.unicode_at(0)) and item.mesh.get_aabb().size.y>1. and item.mesh.get_aabb().size.z>.04
    check("eight_portico_letters",letters=="厚德博学追求卓越" and glyphs_ready and site.text_nodes.size()==8)
    var cam_start:Camera3D=player.camera
    check("start_composition",cam_start.is_position_in_frustum(Vector3(0,27.86,-4.86)) and cam_start.is_position_in_frustum(Vector3(0,.1,48.33)))
    for item in site.text_nodes:
        var glyph_low:Vector3=item.global_position+item.mesh.get_aabb().position
        var ray_t:float=(3.52-glyph_low.z)/(cam_start.global_position.z-glyph_low.z)
        var at_lip:Vector3=glyph_low.lerp(cam_start.global_position,ray_t)
        check("motto_clearance_"+item.name,at_lip.y>9.79 and cam_start.is_position_in_frustum(glyph_low))
    check("road_and_grass",site.hard_surface(Vector3(0,0,21)) and not site.hard_surface(Vector3(45,0,44)))
    check("occlusion_texture",site.ambient_field.get_width()>500 and site.ambient_field.get_height()>500)
    check("bridges_clear_ground",ray(Vector3(-97.6,.96,-14.),Vector3(-97.6,.96,-17.)).is_empty() and ray(Vector3(85.6,.96,-10.),Vector3(85.6,.96,-16.)).is_empty())
    for pair in [Vector2(-97.6,-15.62),Vector2(85.61,-12.64)]:
        var hit:=ray(Vector3(pair.x,1.,pair.y),Vector3(pair.x,7.,pair.y))
        check("overhead:"+str(pair.x),not hit.is_empty() and hit.position.y>3.9 and hit.position.y<4.6)
    for wall in [[Vector3(32.,1.,5.),Vector3(32.,1.,-1.)],
                 [Vector3(-111.,1.,7.),Vector3(-111.,1.,1.)],
                 [Vector3(104.,1.,15.),Vector3(104.,1.,6.)]]:
        check("structure_wall:"+str(wall[0].x),not ray(wall[0],wall[1]).is_empty())
    check("slice_limits",not ray(Vector3(99.,1.,20.),Vector3(113.,1.,20.),2).is_empty())
    check("warm_start",rig.period==1 and rig.warm_grade and rig.portico_bulbs.size()==4 and rig.lanterns.size()>10)
    var cam:Transform3D=player.camera.global_transform
    await press(KEY_F7)
    check("F7_off_same_camera",not rig.warm_grade and player.camera.global_position.distance_to(cam.origin)<.02)
    await press(KEY_F7)
    check("F7_on",rig.warm_grade)
    await press(KEY_T)
    await frames(140)
    check("night_tween",rig.period==2 and rig.night>.999 and rig.portico_bulbs[0].visible)
    await press(KEY_T)
    await frames(140)
    check("day_tween",rig.period==0 and rig.dusk<.001 and not rig.portico_bulbs[0].visible)
    rig.set_time(1,true)
    for i in range(1,5):
        await press(KEY_P)
        check("P_camera_"+str(i),scene.view_index==i%4 and scene.look.current==(i!=4) and player.control_enabled==(i==4))
        if i<3:
            check("setback_visible_"+str(i),scene.look.is_position_in_frustum(Vector3(0.,27.86,-4.86)) and scene.look.is_position_in_frustum(Vector3(0.,1.68,4.41)))
        elif i==3:
            check("portico_visible",scene.look.is_position_in_frustum(Vector3(0.,4.46,2.72)))
    last=player.position
    tracking=true
    var key:=InputEventKey.new()
    key.device=17
    key.physical_keycode=KEY_W
    key.pressed=true
    Input.parse_input_event(key)
    await frames(38)
    key=key.duplicate()
    key.pressed=false
    Input.parse_input_event(key)
    await frames(12)
    check("physical_W_advances",player.position.z<47.1 and player.position.z>46.3)
    await walk("north_park_road",0.,20.71)
    await walk("approach",0.,10.61)
    await walk("climb_center",0.,4.41,1.68,false)
    await door("center_panel",0.)
    await walk("west_portico",-3.65,4.41,1.68,false)
    await door("west",-3.65)
    await walk("east_portico",3.65,4.41,1.68,false)
    await door("east",3.65)
    await walk("descent",3.65,11.5)
    await walk("forecourt",.0,13.7,false)
    during_jump=true
    Input.action_press("hop")
    await frames(2)
    Input.action_release("hop")
    await frames(52)
    during_jump=false
    check("jump_and_land",jump_peak>.86 and player.is_on_floor() and player.position.y<.04)
    await walk("crossing",.0,20.71)
    await walk("west_junction",-97.991,21.031)
    await walk("west_underpass",-97.6,-15.62)
    await walk("west_turn",-97.13,-61.11)
    await walk("lake_road",-6.,-60.72)
    await walk("east_turn",86.664,-60.407)
    await walk("east_underpass",85.61,-12.64)
    await walk("east_junction",84.865,22.302)
    await walk("south_inlet",83.124,102.208)
    await walk("south_park_road",65.60,101.7)
    await walk("garden_path",57.50,87.90)
    await walk("garden_fork",35.,61.4)
    var soft_start:int=scene.soft_steps
    await walk("garden_lawn",45.,44.)
    check("grass_step_events",scene.soft_steps>soft_start+3)
    await walk("garden_bend",28.90,51.60)
    await walk("garden_exit",2.305,46.70)
    await walk("return",.0,48.33,false)
    tracking=false
    check("metres_over_600",distance_m>600.)
    check("no_fall_or_respawn",falls==0 and feet_min>-.06 and peak_tick_m<.155 and scene.reset_count==0)
    check("stairs_reached",feet_max>1.621 and feet_max<1.824)
    check("ground_and_steps",collisions>ticks*.95 and scene.steps>200)
    check("qa_hud_hidden",not scene.unlocked and scene.hud.visible==false)
    var report={"engine":Engine.get_version_info().string,"render":DisplayServer.get_name(),"tick_rate":Engine.physics_ticks_per_second,
        "checks":checks,"failures":failures,"check_count":checks.size(),"stops":stops,"stop_count":stops.size(),
        "ticks":ticks,"distance_m":snappedf(distance_m,.001),"largest_tick_m":snappedf(peak_tick_m,.0001),
        "falls":falls,"floor_min_m":snappedf(feet_min,.001),"floor_max_m":snappedf(feet_max,.001),
        "jump_apex_m":snappedf(jump_peak,.001),"air_ticks_including_jump":airborne_ticks,
        "collision_ticks":collisions,"wall_ticks":wall_contacts,"steps":scene.steps,"hard_steps":scene.hard_steps,
        "soft_steps":scene.soft_steps,"reset_count":scene.reset_count,"test":"original character controller; actions + camera heading; no mid-route resets"}
    print("YT_QA_JSON ",JSON.stringify(report))
    print("YT_QA_DONE failures=",failures.size()," stops=",stops.size()," distance_m=",snappedf(distance_m,.001))
    get_tree().quit(0 if failures.is_empty() else 1)

