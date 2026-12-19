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
    if id=="gate_to_archive" or id=="gate_academic_loop":
        key(KEY_G)
    elif id=="hongyi_to_pergola":
        key(KEY_J)
    elif id=="library_to_siyuan":
        key(KEY_B)
    elif id=="bike_side_walk" or id=="archive_to_library":
        p.respawn(s)
    else:play._reset_spawn()
    await t(28)
    eq(xz(p.position).distance_to(xz(s))<.09,id+" starts at actual player spawn")
    var ypeak:=p.position.y
    var last:=p.position
    var dist:=0.
    var reached:=0
    var speed_jump:=.0
    var low_y:=p.position.y
    var off_floor:=0
    var hits:=0
    var supported_marks:Array[String]=[]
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
            speed_jump=maxf(speed_jump,pos.distance_to(last))
            low_y=minf(low_y,pos.y)
            if not grounded:off_floor+=1
            if p.is_on_wall():hits+=1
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
            for uid:String in play.academic.entries:
                var ent:Dictionary=play.academic.entries[uid]
                if xz(target).distance_to(xz(play.campus.xyz(ent.threshold)))<.025:
                    if grounded_at_threshold(ent):supported_marks.append(uid)
                    else:eq(false,id+" did not stand on "+uid+" landing")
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
    if id in ["hongyi_to_pergola","library_to_siyuan","sports_to_hongyi","gate_academic_loop"]:
        eq(speed_jump<.115,id+" no warp or jump between physics ticks")
        eq(low_y>-.04,id+" never dipped below the floor")
        eq(hits==0,id+" no wall slide on the academic route")
        eq(off_floor<4,id+" continuous stair and street contacts")
        if id=="hongyi_to_pergola":
            eq(supported_marks==["w278454933"],"crossed pergola then climbed Wugong porch")
        elif id!="library_to_siyuan":
            eq(supported_marks==(["w264580791"] if id=="sports_to_hongyi" else ["w264580791","w278454933"]),id+" all requested forecourts reached on foot")
        else:
            eq(xz(p.position).distance_to(Vector2(-183.4,-201.7))<.38,"west context has walkable continuation past Siyuan")
    route_report[id]={"max_tick_m":snappedf(speed_jump,.0001),"wall_contact_frames":hits,"off_floor_frames":off_floor,"respawns":play.respawns-first_respawn,"supported_landings":supported_marks,"distance":snappedf(dist,.01),"goals":reached,"expected_goals":points.size()-1,
       "peak_y":snappedf(ypeak,.001),"cam_min":snappedf(cam_min,.001),"frames":time_steps,
       "footsteps":play.step_count-feet_before, "final_pos":str(p.position)}
    total_length+=dist
    print("ROUTE ",JSON.stringify(route_report[id])," ",id)

func grounded_at_threshold(ent:Dictionary)->bool:
    var a:=p.position
    var phase:=ray(a+Vector3.UP*.22,a-Vector3.UP*.12,2)
    return p.is_on_floor() and absf(a.y-float(ent.rise_m))<.03 and not phase.is_empty() and phase.collider.get_meta("evidence","")==str(ent.source)+"_forecourt"

func architectural_probes()->void:
    var data:Dictionary=play.academic
    eq(data.buildings.size()==6,"six source-traced footprints above the north extension")
    eq(data.buildings.w264580791.visual_courses==14. and data.buildings.w264580792.visual_courses==9.,"distinct tower and lower photo-inferred wing")
    eq(data.buildings.w264580792.source_levels==14.,"disputed adjacent source tag retained, not silently overwritten")
    eq(play.campus.get_node_or_null("ME_AcademicOverlay")!=null and play.lecture_art.get_child_count()>15,"third visible mesh layer is loaded")
    eq(play.campus.active_bounds.get_child_count()==4 and play.campus.active_bounds.is_inside_tree(),"one new closed perimeter")
    var floor_shape:CollisionShape3D=play.campus.floor.get_child(0)
    eq(play.campus.floor.get_child_count()==1 and absf(floor_shape.shape.size.z-636.)<.01,"single floor extends the old south plate")
    eq(play.special_surfaces.size()==6,"three glass tints, warm rooms, ceiling lamps, opal globes")
    eq(play.signed_letters.size()==4,"three separate gold tower letters and a Wugong caption")
    var title:=""
    for letter:Label3D in play.signed_letters:
        for i:int in range(letter.text.length()):
            eq(letter.font.has_char(letter.text.unicode_at(i)),"font contains "+letter.text.substr(i,1))
        eq(letter.global_basis.z.normalized().z>.87,"letter faces southern forecourt: "+letter.text)
        if letter.get_meta("evidence")=="hongyi_cylinder_caption":title+=letter.text
    eq(title=="弘毅楼","correct order on convex facade")
    for sample:String in ["弘毅楼 · 南广场","武工楼 · 南侧门廊","东院图书馆 · 南广场",play.SUMMARY]:
        var has_all:=true
        for j:int in range(sample.length()):
            if not play.ACADEMIC_FONT.has_char(sample.unicode_at(j)):has_all=false
        eq(has_all,"academic UI can render "+sample)
    var ground_hit:=ray(Vector3(57.,.91,-239.),Vector3(57.,-1.,-239.),2)
    eq(ground_hit.get("collider")==play.campus.floor,"floor ray on extension")
    eq(data.buildings.w278454933.visual_courses==3. and data.buildings.w278454933.roof.reference_id=="WG-photo-2024","Wugong three window courses and sloped roof")
    var lane:Vector3=play.campus.xyz(data.wugong_garden.centre)
    var along:Vector3=play.campus.xyz(data.entries.w278454933.tangent)
    var across:Vector3=play.campus.xyz(data.entries.w278454933.facing)
    var headroom:=ray(lane+Vector3.UP*1.79,lane+Vector3.UP*4.3,1)
    eq(not headroom.is_empty() and headroom.collider.get_meta("evidence","")=="trellis_headroom" and absf(headroom.position.y-3.062)<.009,"walkable pergola has camera/head clearance")
    for side:float in [-.61,.0,.61]:
        var probe:=lane+Vector3.UP*1.28+across*side
        eq(ray(probe+along*17.5,probe-along*17.5,1).is_empty(),"trellis longitudinal opening "+str(side))
    for i in range(-6,7):
        var a:=lane+along*float(i)*2.8+Vector3.UP*1.2
        for side:float in [-1.,1.]:
            var gate:=ray(a,a+across*side*2.34,1)
            eq(not gate.is_empty() and gate.collider.get_meta("evidence","")=="white_trellis_estimate","white trellis pier "+str(i)+" "+str(side))
    var old_seam:=ray(Vector3(-37.,.91,-155.),Vector3(-37.,.91,-161.),1)
    eq(old_seam.is_empty(),"removed old z = -158 collision barrier")
    var border:=ray(Vector3(4.,.91,-248.),Vector3(4.,.91,-254.),1)
    eq(border.get("collider")==play.campus.active_bounds,"new north guard is active")
    for uid:String in data.buildings:
        var rec:Dictionary=data.buildings[uid]
        var centre:=Vector3.ZERO
        for it:Array in rec.footprint:centre+=Vector3(it[0],0,it[1])
        centre/=float(rec.footprint.size())
        var expected:=float(rec.roof_estimate_m)
        var hit:=ray(centre+Vector3.UP*(expected+2.),centre,1)
        eq(not hit.is_empty() and hit.collider.get_meta("evidence","")==uid and absf(hit.position.y-expected)<.05,uid+" closed source-shaped exterior at gameplay roof height")
    for uid:String in data.entries:
        var row:Dictionary=data.entries[uid]
        var centre:Vector3=play.campus.xyz(row.at)
        var n:Vector3=play.campus.xyz(row.facing)
        var a:Vector3=play.campus.xyz(row.supported)
        var k:Vector3=play.campus.xyz(row.tangent)
        var barrier:=ray(a+Vector3.UP,centre+Vector3.UP-n,1)
        eq(not barrier.is_empty() and barrier.collider.get_meta("evidence","")==uid+"_closed_public_exterior",uid+" holds the player outside the vestibule")
        var pavement:=ray(a+Vector3.UP,a-Vector3.UP,2)
        eq(not pavement.is_empty() and absf(pavement.position.y-float(row.rise_m))<.012,uid+" porch floor physically matches its mesh")
        for ratio:float in [.1,.36,.7,.9]:
            var place:=centre+n*(float(row.landing_m)+float(row.run_m)*ratio)
            var hit:=ray(place+Vector3.UP,place-Vector3.UP,2)
            eq(not hit.is_empty() and absf(hit.position.y-float(row.rise_m)*(1.-ratio))<.018,uid+" stair slope ray at "+str(ratio))
        var test_height:=centre+Vector3.UP*(float(row.rise_m)+1.42)
        for delta in [-.72,0.,.72]:
            var pos:Vector3=test_height+k*delta
            var clear:=ray(pos+n*8.2,pos+n*.84,1)
            eq(clear.is_empty(),uid+" unobstructed approach lane "+str(delta))
        var top:=ray(a+Vector3.UP*1.76,a+Vector3.UP*8.2,1)
        eq(not top.is_empty() and top.collider.get_meta("evidence","")==uid+"_canopy",uid+" canopy is solid above head height")
    # This chord crosses the draft's omitted adjacent building and must NOT be a valid route.
    var old_cut:=ray(Vector3(115.,1.,-241.5),Vector3(117.,1.,-208.2),1)
    eq(not old_cut.is_empty() and old_cut.collider.get_meta("evidence","")=="w264580792","obsolete east shortcut actually blocked by adjacent wing")
    key(KEY_J)
    await t(37)
    var focus:Vector3=play.campus.xyz(data.look_target)
    var expected:Vector3=play.campus.xyz(data.portal)
    eq(xz(p.position).distance_to(xz(expected))<.04 and p.is_on_floor(),"J route lands on walkable grade")
    eq(play.landing.text=="弘毅楼 · 南广场","HUD uses correct landmark")
    var alignment:float= -p.camera.global_basis.z.dot((focus-p.camera.global_position).normalized())
    eq(alignment>.997,"J faces the actual cyan cylinder, not the map origin")
    var near_object:=ray(p.camera.global_position,focus,1)
    eq(near_object.is_empty(),"J sightline to the dedication is clear")
    key(KEY_P)
    await t(4)
    var observed:Array[String]=[]
    for i in range(play.POINTS.size()):
        var token:String=play.POINTS[(play.point_index-1)%play.POINTS.size()]
        observed.append(token)
        var planned:Dictionary=info.lookouts[token]
        var gaze:Vector3=play.campus.xyz(planned.target)-play.postcard.global_position
        eq(play.postcard.is_current() and play.postcard.global_position.distance_to(play.campus.xyz(planned.at))<.005 and -play.postcard.global_basis.z.dot(gaze.normalized())>.999,token+" postcard transform")
        if data.views.has(token):
            var sight:=ray(play.postcard.global_position,play.postcard.global_position+gaze*.76,1)
            eq(sight.is_empty(),token+" postcard physical foreground clearance")
        key(KEY_TAB)
        await t(3)
    key(KEY_J)
    await t(16)
    eq(not play.scene_snap and p.control_enabled and p.camera.is_current(),"J exits postcard mode")
    for j in [2,0,1]:
        play.lighting.set_time(j,true)
        await t(7)
        var sun:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        for tag:String in play.special_surfaces:
            var mat:ShaderMaterial=play.special_surfaces[tag]
            var match_grade:bool=mat.get_shader_parameter("sun_dir").distance_to(sun)<.0006
            match_grade=match_grade and absf(mat.get_shader_parameter("dusk")-play.lighting.dusk)<.001
            match_grade=match_grade and absf(mat.get_shader_parameter("night")-play.lighting.night)<.001
            eq(match_grade,tag+" tracks sky and grade "+str(j))
        eq(play.local_fixtures[-1].visible==(j!=0),"academic fixture responds to period "+str(j))
    key(KEY_R)
    await t(24)

func door_pressure(uid:String,fast:bool)->void:
    # Isolated controller abuse test. This spawn is not counted in the route distance.
    var row:Dictionary=play.academic.entries[uid]
    var base:Vector3=play.campus.xyz(row.at)
    var outside:Vector3=play.campus.xyz(row.facing)
    var tangent:Vector3=play.campus.xyz(row.tangent)
    var initial:Vector3=play.campus.xyz(row.ground)
    var previous_reset:int=play.respawns
    p.respawn(initial+Vector3.UP*.119)
    await t(19)
    var gap_min:=100.
    var gap_max:=-100.
    var push_frames:=0
    var y_min:=100.
    var y_max:=-100.
    var lost_floor:=0
    var up_count:=0
    var down_count:=0
    var peak_tick:=0.
    var previous:=p.position
    var toward:=atan2(outside.x,outside.z)
    var arrival_ticks:=235 if not fast else 135
    for rep in range(3):
        p.yaw=toward
        Input.action_press("go_up")
        if fast:Input.action_press("sprint")
        for tick in range(arrival_ticks):
            await physics_frame
            var dist:float=(p.position-base).dot(outside)
            peak_tick=maxf(peak_tick,p.position.distance_to(previous))
            previous=p.position
            if not p.is_on_floor():lost_floor+=1
            if tick>arrival_ticks-33:
                if p.is_on_wall():push_frames+=1
                gap_min=minf(gap_min,dist)
                gap_max=maxf(gap_max,dist)
                y_min=minf(y_min,p.position.y)
                y_max=maxf(y_max,p.position.y)
        if p.is_on_floor() and absf(p.position.y-float(row.rise_m))<.02:up_count+=1
        Input.action_release("go_up")
        Input.action_release("sprint")
        await t(6)
        previous=p.position
        Input.action_press("go_down")
        if fast:Input.action_press("sprint")
        for tick in range(arrival_ticks):
            await physics_frame
            peak_tick=maxf(peak_tick,p.position.distance_to(previous))
            previous=p.position
            if not p.is_on_floor():lost_floor+=1
            if (p.position-base).dot(outside)>(initial-base).dot(outside)-(.49 if fast else .08):break
        Input.action_release("go_down")
        Input.action_release("sprint")
        await t(19)
        previous=p.position
        if p.is_on_floor() and absf(p.position.y)<.02:down_count+=1
    var prefix:=uid+(" sprint " if fast else " walk ")
    eq(up_count==3 and down_count==3,prefix+"three full stair round trips without jumps")
    eq(push_frames>84 and gap_min>.48 and gap_max<.64,prefix+"actual held forward input cannot cross the closed glass")
    eq(y_max-y_min<.004 and gap_max-gap_min<.005,prefix+"threshold jitter < 5 mm while pressing the door")
    eq(absf((p.position-initial).dot(tangent))<.045,prefix+"no diagonal drift between porch piers")
    eq(peak_tick<.114 and lost_floor==0 and play.respawns==previous_reset,prefix+"every movement frame grounded and continuous")
    print("PRESSURE ",JSON.stringify({"uid":uid,"sprint":fast,"up":up_count,"down":down_count,"wall_frames":push_frames,
            "gap_min":gap_min,"gap_max":gap_max,"lost_floor":lost_floor,"peak_tick":peak_tick,"height_spread":y_max-y_min}))

func _work()->void:
    play=load("res://mafangshan_east_academic.tscn").instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    await t(32)
    eq(not info.is_empty(),"standalone player scene has data")
    eq(root.get_node_or_null("MafangshanEastAcademic")!=null,"standalone scene entry point")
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
    await architectural_probes()
    for uid in ["w264580791","w278454933"]:
        await door_pressure(uid,false)
        await door_pressure(uid,true)
    if OS.get_cmdline_user_args().has("--mea-door-only"):
        print("ME_DOOR_ONLY ",JSON.stringify({"passes":passes,"fails":fails}))
        play.queue_free()
        await t(9)
        quit(1 if fails else 0)
        return
    for id in ["hongyi_to_pergola","library_to_siyuan","sports_to_hongyi","gate_academic_loop","west_entry","east_entry","sports_loop","north_walk","gate_to_archive","bike_side_walk","archive_to_library"]:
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
    print("ME_ACADEMIC_QA ",JSON.stringify({"passes":passes,"fails":fails,"failures":fails_list,"routes":route_report,
        "distance_m":snappedf(total_length,.01),"falls":falls,"physics":"Jolt Physics","rendered":false}))
    play.queue_free()
    await t(9)
    quit(1 if fails else 0)
