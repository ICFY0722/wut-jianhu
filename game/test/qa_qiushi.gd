extends "res://test/qa_academic.gd"
## Black-box extension QA. Reuses the 0.3.2 route driver and checks the same
## 11 routes inside THIS scene; six new itineraries also verify clear headroom.
var qd:Dictionary
var bridges:Dictionary={}
var approach:Dictionary={}
var probe_counts:Dictionary={}
var visit_report:Dictionary={}
var q_distance:=0.
var q_goals:=0
var route_keys:={"hongyi_to_south_landing":KEY_J,"library_to_dorm7":KEY_B,"hongyi_to_eastern_walk":KEY_J}

func xyz(a:Array)->Vector3:
    return play.campus.xyz(a)

func probe_bridge(uid:String)->void:
    var row:Dictionary=qd.skywalks[uid]
    var a:=xyz([row.source_line[0][0],0.,row.source_line[0][1]])
    var b:=xyz([row.source_line[1][0],0.,row.source_line[1][1]])
    var mid:=xyz(row.sample)
    var tangent:=xyz(row.tangent).normalized()
    var side:=Vector3(tangent.z,0.,-tangent.x)
    eq(absf((b-a).length()-float(row.source_length_m))<.0002 and (b-a).normalized().distance_to(tangent)<.0001,uid+" source road centreline retained")
    var head:=ray(mid+Vector3.UP*1.641,mid+Vector3.UP*6.4,1)
    eq(not head.is_empty() and head.collider.get_meta("evidence","")=="w265392953" and absf(head.position.y-4.38)<.009,uid+" elevated physical soffit")
    var deck:=ray(mid+Vector3.UP*25.,mid+Vector3.UP*9.,1)
    eq(not deck.is_empty() and deck.collider.get_meta("evidence","")=="w265392953" and absf(deck.position.y-16.18)<.012,uid+" distinct elevated roof")
    for d:float in [-1.06,-.53,0.,.53,1.06]:
        for y:float in [.324,1.613,2.295,3.818]:
            var offset:=side*d+Vector3.UP*y
            eq(ray(a+offset,b+offset,1).is_empty(),uid+" clear longitudinal chord "+str(d)+"/"+str(y))
        var floor_hit:=ray(mid+side*d+Vector3.UP,mid+side*d-Vector3.UP,2)
        eq(floor_hit.get("collider")==play.campus.floor,uid+" continuous grade across projected passage "+str(d))
    for s:float in [-1.,1.]:
        var origin:=mid+Vector3.UP*1.043
        var flank:=ray(origin,origin+side*s*15.,1)
        eq(not flank.is_empty() and flank.collider.get_meta("evidence","")=="w265392953" and flank.position.distance_to(origin)>1.39,uid+" built flanking wall "+str(s))
    var n:=0
    var under:=0
    var ground:=0
    var estimate:=0.
    var previous:=false
    for j in range(121):
        var foot:=a.lerp(b,float(j)/120.)
        var roof:=ray(foot+Vector3.UP*2.091,foot+Vector3.UP*6.334,1)
        var hit:=ray(foot+Vector3.UP*.623,foot-Vector3.UP*.603,2)
        if hit.get("collider")==play.campus.floor:ground+=1
        if not roof.is_empty() and roof.collider.get_meta("evidence","")=="w265392953":
            under+=1
            if absf(roof.position.y-4.38)>.012:n+=1
            if previous:estimate+=(b-a).length()/120.
            previous=true
        else:previous=false
    eq(ground==121 and n==0,uid+" all ground samples and roof heights verified")
    eq(under>23 and under<108,uid+" only the intersecting portion is modelled as covered")
    probe_counts[uid]={"ground":ground,"soffit":under,"roof_samples":121,"covered_chord_m_approx":snappedf(estimate,.01)}

func door_check(id:String,run:bool)->void:
    var row:Dictionary=qd.entries[id]
    var base:=xyz(row.at)
    var outward:=xyz(row.facing).normalized()
    var start:=xyz(row.ground)
    var rise:=float(row.rise_m)
    var landing:=float(row.landing_m)
    var ramp:=float(row.run_m)
    var hits:=0
    var up:=0
    var down:=0
    var floor_lost:=0
    var gap_min:=100.
    var gap_max:=-100.
    var ymin:=100.
    var ymax:=-100.
    var warp:=0.
    var resets:int=play.respawns
    var token:=id+("_sprint" if run else "_walk")
    for r:float in [.11,.37,.68,.94]:
        var foot:=base+outward*(landing+ramp*r)
        var hit:=ray(foot+Vector3.UP,foot-Vector3.UP,2)
        eq(not hit.is_empty() and hit.collider.get_meta("evidence","")==id+"_stair_pitch" and absf(hit.position.y-rise*(1.-r))<.01,token+" ramp supported "+str(r))
    var lip:=base+outward*1.42
    var canopy:=ray(lip+Vector3.UP*1.98,lip+Vector3.UP*5.6,1)
    eq(not canopy.is_empty() and canopy.collider.get_meta("evidence","")==id+"_canopy",token+" solid porch canopy")
    var wall:=ray(lip+Vector3.UP,base+Vector3.UP-outward*.939,1)
    eq(not wall.is_empty() and wall.collider.get_meta("evidence","")==id+"_closed_public_exterior",token+" public exterior remains closed")
    p.respawn(start+Vector3.UP*.112)
    await t(19)
    var heading:=atan2(outward.x,outward.z)
    for step in range(3):
        p.yaw=heading
        var prev:=p.position
        if run:Input.action_press("sprint")
        Input.action_press("go_up")
        var ticks:=136 if run else 237
        for i in range(ticks):
            await physics_frame
            warp=maxf(warp,p.position.distance_to(prev))
            prev=p.position
            if not p.is_on_floor():floor_lost+=1
            if i>=ticks-32:
                if p.is_on_wall():hits+=1
                gap_min=minf(gap_min,(p.position-base).dot(outward))
                gap_max=maxf(gap_max,(p.position-base).dot(outward))
                ymin=minf(ymin,p.position.y)
                ymax=maxf(ymax,p.position.y)
        if p.is_on_floor() and absf(p.position.y-rise)<.013:up+=1
        Input.action_release("go_up")
        Input.action_release("sprint")
        await t(6)
        prev=p.position
        Input.action_press("go_down")
        if run:Input.action_press("sprint")
        for i in range(ticks):
            await physics_frame
            warp=maxf(warp,p.position.distance_to(prev))
            prev=p.position
            if not p.is_on_floor():floor_lost+=1
            if (p.position-base).dot(outward)>(start-base).dot(outward)-(.43 if run else .11):break
        Input.action_release("go_down")
        Input.action_release("sprint")
        await t(20)
        if p.is_on_floor() and absf(p.position.y)<.019:down+=1
    eq(up==3 and down==3,token+" three full ascents and descents")
    eq(hits==96 and gap_min>.46 and gap_max<.63,token+" cannot enter closed glass even under pressure")
    eq(ymax-ymin<.005 and gap_max-gap_min<.005,token+" 5 mm pose stability under pressure")
    eq(warp<.114 and floor_lost==0 and play.respawns==resets,token+" no warp, fall or corrective respawn")
    approach[token]={"up":up,"down":down,"wall_frames":hits,"gap_min":gap_min,"gap_max":gap_max,"y_jitter":ymax-ymin,"lost_floor":floor_lost,"max_step":warp}
    print("QS_PRESSURE ",token," ",JSON.stringify(approach[token]))

func trace_point(frame:int,pos:Vector3)->Array:
    return [frame,snappedf(pos.x,.001),snappedf(pos.y,.001),snappedf(pos.z,.001)]

func q_route(id:String)->void:
    var seq:Array=qd.routes[id]
    var cmd:int=route_keys.get(id,KEY_K)
    key(cmd)
    await t(36)
    eq(xz(p.position).distance_to(xz(xyz(seq[0])))<.068,id+" starts from the actual shortcut")
    var speed:=id in ["qiushi_double_reverse","hongyi_to_eastern_walk"]
    var reached:=0
    var distance:=0.
    var hits:=0
    var airborne:=0
    var max_step:=0.
    var min_cam:=100.
    var dropped:=0
    var frames0:=0
    var landings:Array[String]=[]
    var resets:int=play.respawns
    var previous:=p.position
    var track:Array=[trace_point(0,p.position)]
    var checkpoints:Array=[0]
    var count0:int=play.step_count
    var detected:Array[String]=[]
    var min_wall:Dictionary={}
    var bridge_ticks:Dictionary={}
    Input.action_press("go_up")
    if speed:Input.action_press("sprint")
    for i in range(1,seq.size()):
        var end:=xyz(seq[i])
        var limit:=ceili(xz(end-p.position).length()*60./2.04)+90
        var got:=false
        for j in range(limit):
            var d:=xz(end-p.position)
            if d.length()<(.365 if speed else .284):
                got=true
                break
            p.yaw=atan2(-d.x,-d.y)
            await physics_frame
            frames0+=1
            # Capture measured game positions every ~1.1 m, plus all actual
            # arrivals, rather than claiming ideal waypoints as the travelled path.
            if frames0%(10 if speed else 25)==0:
                track.append(trace_point(frames0,p.position))
            max_step=maxf(max_step,previous.distance_to(p.position))
            min_cam=minf(min_cam,p.camera.global_position.distance_to(p.position+Vector3.UP*p.focus_height))
            distance+=xz(p.position-previous).length()
            previous=p.position
            if not p.is_on_floor():airborne+=1
            if p.is_on_wall():hits+=1
            if p.position.y< -1.:
                dropped+=1
                break
            if p.position.z< -285. and p.position.z> -316.:
                for uid:String in qd.skywalks:
                    var m:=xyz(qd.skywalks[uid].sample)
                    if xz(m-p.position).length()<5.:
                        var tap:=ray(p.position+Vector3.UP*2.16,p.position+Vector3.UP*5.9,1)
                        if not tap.is_empty() and tap.collider.get_meta("evidence","")=="w265392953":
                            if uid not in detected:detected.append(uid)
                            bridge_ticks[uid]=int(bridge_ticks.get(uid,0))+1
                            min_wall[uid]=minf(float(min_wall.get(uid,100.)),tap.position.y-p.position.y)
        if not got:
            eq(false,id+" blocked at "+str(i)+" player="+str(p.position)+" target="+str(end))
            break
        if int(track[-1][0])!=frames0:track.append(trace_point(frames0,p.position))
        checkpoints.append(track.size()-1)
        eq(absf(end.y-p.position.y)<.19,id+" ground height at "+str(i))
        for door:String in qd.entries:
            var row:Dictionary=qd.entries[door]
            if xz(xyz(row.threshold)-end).length()<.025 and grounded_at_threshold(row):landings.append(door)
        reached+=1
    Input.action_release("go_up")
    Input.action_release("sprint")
    await t(23)
    eq(reached==seq.size()-1,id+" all waypoints on foot")
    eq(resets==play.respawns and max_step<.114,id+" continuity without warp")
    eq(airborne==0 and p.is_on_floor() and dropped==0,id+" no unsupported frames")
    eq(hits==0,id+" no wall contact")
    eq(play.step_count>count0+7,id+" footsteps generated by real movement")
    eq(min_cam>.62,id+" continuous third-person camera separation")
    if id in ["qiushi_double_walk","qiushi_north_square","qiushi_double_reverse"]:
        var expected:=["w479212134","w479212133"]
        if id=="qiushi_double_reverse":expected.reverse()
        eq(detected==expected,id+" entered both covered passages in order")
        for uid in expected:
            eq(int(bridge_ticks.get(uid,0))>25 and absf(float(min_wall.get(uid,100.))-4.38)<.018,id+" actual in-motion ground-to-deck clearance "+uid)
    if id in ["hongyi_to_eastern_walk","qiushi_north_square"]:
        eq(landings==["QS_North"],id+" north steps and landing physically reached")
    if id=="hongyi_to_south_landing":
        eq(landings==["QS_South"],id+" south steps and landing physically reached")
    falls+=dropped
    total_length+=distance
    q_goals+=reached
    q_distance+=distance
    var result:={"max_tick_m":snappedf(max_step,.0001),"wall_contact_frames":hits,"off_floor_frames":airborne,
        "respawns":play.respawns-resets,"supported_landings":landings,"distance":snappedf(distance,.01),"goals":reached,
        "expected_goals":seq.size()-1,"cam_min":snappedf(min_cam,.001),"frames":frames0,"footsteps":play.step_count-count0,
        "passage_order":detected,"covered_ticks":bridge_ticks,"minimum_clearance":min_wall,"sprint":speed}
    route_report[id]=result
    print("QS_ROUTE ",id," ",JSON.stringify(result))
    print("QS_TRACE ",JSON.stringify({"id":id,"samples":track,"arrivals":checkpoints}))

func inspect_overlay()->void:
    eq(not qd.is_empty() and qd.schema=="wut.me.qiushi/0.4.0","new entry loads")
    eq(play.campus.info.origin_xz_m==[768.,-768.],"East origin preserved")
    eq(play.campus.get_node_or_null("ME_QiushiOverlay")==play.qiushi_art and play.qiushi_art.get_child_count()>=25,"source model loaded")
    eq(play.campus.get_node_or_null("ME_AcademicOverlay")!=null and play.campus.get_node_or_null("ME_FrontageOverlay")!=null,"retained south overlays")
    eq(play.campus.floor.get_child_count()==1 and absf(play.campus.floor.get_child(0).shape.size.z-764.)<.004,"one extended floor")
    eq(play.campus.active_bounds.get_child_count()==4,"one perimeter")
    eq(ray(Vector3(-61.,1.,-249.),Vector3(-61.,1.,-253.),1).is_empty(),"old perimeter removed on Wugong approach")
    eq(ray(Vector3(4.,1.,-379.),Vector3(4.,1.,-389.),1).get("collider")==play.campus.active_bounds,"new north map limit present")
    eq(qd.buildings.size()==7 and qd.buildings.w265392953.sections.size()==9,"nine distinct sections, six more context outlines")
    for row:Dictionary in qd.collisions:
        if not qd.buildings.has(str(row.source)):continue
        var lo:=100.
        var hi:=-100.
        var center:=Vector3.ZERO
        for point:Array in row.points:
            var a:=xyz(point)
            lo=minf(lo,a.y)
            hi=maxf(hi,a.y)
            center+=a
        center/=float(row.points.size())
        center.y=hi
        var roof:=ray(center+Vector3.UP*.449,center-Vector3.UP*.317,1)
        eq(not roof.is_empty() and roof.collider.get_meta("evidence","")==str(row.source) and absf(roof.position.y-hi)<.013,"physical cap "+str(row.name))
    for key_name:String in qd.garden:
        var row:Dictionary=qd.garden[key_name]
        var loc:=xyz(row.at)
        var contact:=ray(loc+Vector3.UP*1.786,loc-Vector3.UP*.12,1)
        eq(not contact.is_empty() and contact.collider.get_meta("evidence","")==key_name,key_name+" physical curb instead of walk-through")
    for uid:String in qd.skywalks:probe_bridge(uid)
    key(KEY_K)
    await t(43)
    eq(xz(p.position-xyz(qd.portal)).length()<.05 and p.is_on_floor() and p.camera.is_current(),"K opens at the pool promenade")
    eq(play.landing.text=="求实楼 · 南庭水景" and play.gate_hint.text==play.Q_TEXT,"new zone HUD active")
    var aim:=xyz(qd.look_target)
    eq(-p.camera.global_basis.z.dot((aim-p.camera.global_position).normalized())>.997,"K faces the central facade")
    eq(ray(p.camera.global_position,aim,1).is_empty(),"K hero sightline clear")
    key(KEY_P)
    await t(4)
    for token in play.Q_POINTS:
        var shot:Dictionary=qd.views[token]
        var gaze:Vector3=xyz(shot.target)-play.postcard.global_position
        eq(play.postcard.is_current() and play.postcard.global_position.distance_to(xyz(shot.at))<.006 and -play.postcard.global_basis.z.dot(gaze.normalized())>.999,token+" actual camera transform")
        var hit:=ray(xyz(shot.at),xyz(shot.at)+gaze*.765,1)
        eq(hit.is_empty(),token+" clear hero foreground")
        if not hit.is_empty():print("VIEW_HIT ",token," ",hit.collider.name," ",hit.position)
        key(KEY_TAB)
        await t(4)
    key(KEY_J)
    await t(36)
    eq(not play.scene_snap and p.control_enabled and p.camera.is_current() and play.landing.text=="弘毅楼 · 南广场","J leaves postcards at original spot")
    key(KEY_P)
    await t(4)
    eq(play.postcard.global_position.distance_to(xyz(info.lookouts.hongyi.at))<.009,"previous postcard set retained")
    key(KEY_R)
    await t(32)
    eq(not play.scene_snap and p.control_enabled and p.camera.is_current(),"R returns to first spawn")
    var starting:bool=play.cinematic
    key(KEY_F7)
    await t(5)
    eq(play.cinematic!=starting,"F7 toggles grade")
    grade_check("F7 reversed")
    key(KEY_F7)
    await t(5)
    eq(play.cinematic==starting,"F7 restores grade")
    grade_check("F7 restored")
    eq(play.qiushi_mats.size()==6,"two glass tints, warm and frosted glass, lamps and pool")
    var schema:Array[String]=[]
    for item:Dictionary in play.Q_LIGHT.get_shader_uniform_list():schema.append(str(item.name))
    schema.sort()
    eq(schema==["base_tint","cinematic","dusk","kind","night","sky_atlas","sun_dir"],"Godot reflects all shader uniforms")
    for j in [0,2,1]:
        play.lighting.set_time(j,true)
        await t(7)
        var sun:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        for tag:String in play.qiushi_mats:
            var mat:ShaderMaterial=play.qiushi_mats[tag]
            var clean:bool=mat.get_shader_parameter("sun_dir").distance_to(sun)<.0006
            clean=clean and absf(mat.get_shader_parameter("dusk")-play.lighting.dusk)<.001 and absf(mat.get_shader_parameter("night")-play.lighting.night)<.001
            eq(clean and mat.get_shader_parameter("sky_atlas")==play.campus.CLOUDS,tag+" matches sky and time "+str(j))
        eq(play.local_fixtures[-1].visible==(j!=0),"garden fixture follows light period "+str(j))
    play.lighting.set_time(1 if starting else 0,true)
    await t(5)
    play.home_requested.connect(func():home_calls+=1)
    key(KEY_F6)
    await t(4)
    eq(home_calls==1 and is_instance_valid(play),"F6 existing return hook still fires once")

func grade_check(label:String)->void:
    var sky:ShaderMaterial=play.lighting.sky_material
    var keys:Array[String]=[]
    for w:Dictionary in sky.shader.get_shader_uniform_list():keys.append(str(w.name))
    keys.sort()
    eq(keys==["cinematic","clouds","dusk","night","sun_direction"],label+" sky shader schema")
    eq(sky.get_shader_parameter("clouds")==play.campus.CLOUDS,label+" actual cloud atlas")
    eq(sky.get_shader_parameter("cinematic")==play.cinematic,label+" visible sky profile")
    var ok:=true
    var n:=0
    for surface:ShaderMaterial in play.qiushi_mats.values():
        ok=ok and surface.get_shader_parameter("cinematic")==play.cinematic
        n+=1
    eq(ok and n==6,label+" six reflective or emissive materials on same profile")
    var shared:=FileAccess.file_exists("res://campus_hub/east_sun.gd")
    var prefix:="res://addons/wut_me_qiushi/"
    var expect_rig:="res://campus_hub/east_sun.gd" if shared else prefix+"qiushi_sun.gd"
    var expect_sky:="res://shaders/summer.gdshader" if shared else prefix+"qiushi_sky.gdshader"
    eq(play.lighting.get_script().resource_path==expect_rig and sky.shader.resource_path==expect_sky,label+" existing Hub rig or standalone adapter")
    print("QS_PROFILE ",JSON.stringify({"grade":play.cinematic,"scene":label,"rig":expect_rig,"sky":expect_sky,"materials":n}))

func live_tween()->void:
    grade_check("initial")
    # L uses a real SceneTree tween, not a direct set_time(immediate=true).
    # Check physical/simulated sky and six surfaces on the same sampled frame,
    # including duplicate terminal weights after the engine's deferred tween.
    var rows:Array[Dictionary]=[]
    for blend in range(3):
        var from_period:int=play.lighting.period
        var target:=posmod(from_period+1,3)
        key(KEY_L)
        var mismatch:=0
        var moving:=0
        var max_light:=0.
        var max_material:=0.
        var old:=Vector2(play.lighting.dusk,play.lighting.night)
        for j in range(151):
            await physics_frame
            var t0:float=play.lighting.dusk
            var n0:float=play.lighting.night
            var now:=Vector2(t0,n0)
            if now.distance_to(old)>.000001:moving+=1
            old=now
            var sun:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
            var direct:Vector3=play.sunlight.global_basis.z.normalized()
            var e0:=sun.distance_to(direct)
            if play.cinematic:
                var az:=lerpf(.97,-.72,t0)
                var el:=lerpf(.745,.208,t0)
                var goal:=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),n0)
                e0=maxf(e0,goal.distance_to(sun))
            var e1:=maxf(absf(play.lighting.sky_material.get_shader_parameter("dusk")-t0),absf(play.lighting.sky_material.get_shader_parameter("night")-n0))
            for mat:ShaderMaterial in play.qiushi_mats.values():
                e1=maxf(e1,sun.distance_to(mat.get_shader_parameter("sun_dir")))
                e1=maxf(e1,absf(mat.get_shader_parameter("dusk")-t0))
                e1=maxf(e1,absf(mat.get_shader_parameter("night")-n0))
            if e0>.0006 or e1>.0006:mismatch+=1
            max_light=maxf(max_light,e0)
            max_material=maxf(max_material,e1)
        eq(play.lighting.period==target and moving>115,"L transitions through all 2.15 s weights to "+str(target))
        eq(mismatch==0,"same-frame sky, physical sun, pane, lamps and pool "+str(target))
        rows.append({"to":target,"frames":151,"changing":moving,"mismatched":mismatch,"sun_peak":max_light,"material_peak":max_material})
    print("QS_TWEEN ",JSON.stringify(rows))
    var mode:bool=play.detailed
    key(KEY_Q)
    await t(5)
    eq(play.detailed!=mode,"Q low-detail mode reachable")
    key(KEY_Q)
    await t(5)
    eq(play.detailed==mode,"Q high-detail mode restored")

func imported_caps()->void:
    # Inspect Godot's actual imported mesh, not only the source GLB. Detect
    # importer compression, local scale and transforms that could shift roofs.
    var seen:=0
    var imported:=0
    var worst:=0.
    for id:String in qd.buildings:
        var row:Dictionary=qd.buildings[id]
        var node:=play.qiushi_art.find_child(str(row.mesh),true,false) as MeshInstance3D
        if node==null:
            eq(false,"missing imported geometry "+id)
            continue
        var v:Array[Vector2]=[]
        for i in range(node.mesh.get_surface_count()):
            var material:Material=node.mesh.surface_get_material(i)
            if material.resource_name!="roof":continue
            var arrays:=node.mesh.surface_get_arrays(i)
            for pos:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
                v.append(xz(node.global_transform*pos))
        var maximum:=0.
        for a:Array in row.footprint:
            var min_d:=1000.
            for world:Vector2 in v:min_d=minf(min_d,world.distance_to(Vector2(a[0],a[1])))
            maximum=maxf(maximum,min_d)
            seen+=1
        worst=maxf(worst,maximum)
        eq(maximum<.001,"imported roof within 1 mm of game coordinates "+id+" max="+str(maximum))
        imported+=v.size()
    print("QS_IMPORTED ",JSON.stringify({"source_vertices":seen,"roof_vertices":imported,"worst_m":worst}))

func _work()->void:
    play=load("res://mafangshan_east_qiushi.tscn").instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    qd=play.qiushi
    await t(36)
    eq(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics","Jolt backend selected")
    eq(play.cinematic!=OS.get_cmdline_user_args().has("--classic"),"requested daylight or cinematic scene")
    imported_caps()
    await live_tween()
    if OS.get_cmdline_user_args().has("--qs-light"):
        print("QS_LIGHT ",JSON.stringify({"passes":passes,"fails":fails}))
        play.queue_free()
        await t(9)
        quit(1 if fails else 0)
        return
    await inspect_overlay()
    for uid:String in qd.entries:
        await door_check(uid,false)
        await door_check(uid,true)
    if not OS.get_cmdline_user_args().has("--qs-probes"):
        for id:String in qd.routes:await q_route(id)
        for spot:String in ["求实楼 · 南庭水景","求实楼 · 西连廊","求实楼 · 东连廊","求实楼 · 北广场","求实楼 · 南门厅","东院七舍 · 林间小路"]:
            eq(play.landmark_visits.has(spot),"gameplay visited "+spot)
        if not OS.get_cmdline_user_args().has("--qs-new-only"):
            for id in ["hongyi_to_pergola","library_to_siyuan","sports_to_hongyi","gate_academic_loop","west_entry","east_entry","sports_loop","north_walk","gate_to_archive","bike_side_walk","archive_to_library"]:
                await route(id)
    print("ME_QIUSHI_QA ",JSON.stringify({"passes":passes,"fails":fails,"failures":fails_list,
        "routes":route_report,"probe_counts":probe_counts,"approach":approach,"new_goals":q_goals,
        "new_distance_m":snappedf(q_distance,.01),"distance_m":snappedf(total_length,.01),"falls":falls,
        "physics":ProjectSettings.get_setting("physics/3d/physics_engine"),"rendered":false}))
    play.queue_free()
    await t(12)
    quit(1 if fails else 0)
