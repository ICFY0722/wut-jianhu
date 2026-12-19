extends "res://test/qa_qiushi.gd"
## Real input and Jolt collision checks for East05, including historical tests
## inside this new assembly. No gameplay substitution, screen data or GPU claim.
var ld:Dictionary
var lab_goals:=0
var lab_distance:=0.

func probe_qiushi_parent()->void:
    eq(not qd.is_empty() and qd.schema=="wut.me.qiushi/0.4.0","new entry loads")
    eq(play.campus.info.origin_xz_m==[768.,-768.],"East origin preserved")
    eq(play.campus.get_node_or_null("ME_QiushiOverlay")==play.qiushi_art and play.qiushi_art.get_child_count()>=25,"source model loaded")
    eq(play.campus.get_node_or_null("ME_AcademicOverlay")!=null and play.campus.get_node_or_null("ME_FrontageOverlay")!=null,"retained south overlays")
    eq(play.campus.floor.get_child_count()==1 and absf(play.campus.floor.get_child(0).shape.size.z-816.)<.004,"one extended floor")
    eq(play.campus.active_bounds.get_child_count()==4,"one perimeter")
    eq(ray(Vector3(-61.,1.,-249.),Vector3(-61.,1.,-253.),1).is_empty(),"old perimeter removed on Wugong approach")
    eq(ray(Vector3(4.,1.,-379.),Vector3(4.,1.,-389.),1).is_empty(),"old north map limit removed")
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
    eq(play.landing.text=="求实楼 · 南庭水景" and play.gate_hint.text==play.LAB_HELP,"new zone HUD active")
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

func lab_blend()->void:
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
            for mat:ShaderMaterial in play.qiushi_mats.values()+play.labs_mats.values():
                e1=maxf(e1,sun.distance_to(mat.get_shader_parameter("sun_dir")))
                e1=maxf(e1,absf(mat.get_shader_parameter("dusk")-t0))
                e1=maxf(e1,absf(mat.get_shader_parameter("night")-n0))
            if e0>.0006 or e1>.0006:mismatch+=1
            max_light=maxf(max_light,e0)
            max_material=maxf(max_material,e1)
        eq(play.lighting.period==target and moving>115,"L transitions through all 2.15 s weights to "+str(target))
        eq(mismatch==0,"same-frame sky, physical sun, pane, lamps and pool "+str(target))
        rows.append({"to":target,"frames":151,"changing":moving,"mismatched":mismatch,"sun_peak":max_light,"material_peak":max_material})
    print("LB_TWEEN ",JSON.stringify(rows))
    var mode:bool=play.detailed
    key(KEY_Q)
    await t(5)
    eq(play.detailed!=mode,"Q low-detail mode reachable")
    key(KEY_Q)
    await t(5)
    eq(play.detailed==mode,"Q high-detail mode restored")

func lab_route(id:String)->void:
    var seq:Array=ld.routes[id]
    var cmd:int=KEY_K if ld.route_origins[id]=="K" else KEY_T
    key(cmd)
    await t(36)
    eq(xz(p.position).distance_to(xz(xyz(seq[0])))<.068,id+" starts from the actual shortcut")
    var speed:bool=id in ld.sprint
    var reached:=0
    var distance:=0.
    var hits:=0
    var airborne:=0
    var max_step:=0.
    var min_cam:=100.
    var hidden_model_ticks:=0
    var min_arm:=100.
    var dropped:=0
    var frames0:=0
    var landings:Array[String]=[]
    var resets:int=play.respawns
    var previous:=p.position
    var track:Array=[trace_point(0,p.position)]
    var checkpoints:Array=[0]
    var count0:int=play.step_count
    var start:Vector3=p.position
    var crossed:=0
    var last_inside:=p.position.z< -383.5
    var deepest:=p.position.z
    var inner_distance:=0.
    var zero_input:=0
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
            var inside:bool=p.position.z< -383.5
            if inside!=last_inside:crossed+=1
            if inside:inner_distance+=xz(p.position-previous).length()
            if not Input.is_action_pressed("go_up"):zero_input+=1
            last_inside=inside
            deepest=minf(deepest,p.position.z)
            max_step=maxf(max_step,previous.distance_to(p.position))
            var separation:float=p.camera.global_position.distance_to(p.position+Vector3.UP*p.focus_height)
            if separation<=.7 and separation<min_cam:
                var debug_hit:=ray(p.position+Vector3.UP*p.focus_height,p.position+Vector3.UP*p.focus_height+p.camera.global_basis.z*4.,1)
                print("LB_CLOSE ",id," [",i,"] ",p.position," ",snappedf(separation,.001)," ",debug_hit.collider.name if debug_hit else "???"," ",p.camera.global_position)
            min_cam=minf(min_cam,separation)
            min_arm=minf(min_arm,p.arm)
            if not p.visual.visible:hidden_model_ticks+=1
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
        for door:String in ld.entries:
            var row:Dictionary=ld.entries[door]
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
    eq(min_cam>.72 and min_arm>.68 and hidden_model_ticks==0,id+" continuous third-person camera separation")
    if id in ["k_lab_sweep","k_lab_reverse"]:
        var expected:=["w479212134","w479212133"]
        if id=="k_lab_reverse":expected.reverse()
        eq(detected==expected,id+" entered both covered passages in order")
        for uid in expected:
            eq(int(bridge_ticks.get(uid,0))>25 and absf(float(min_wall.get(uid,100.))-4.38)<.018,id+" actual in-motion ground-to-deck clearance "+uid)
    var expected_landings:Array={"k_lab_sweep":["LB_A","LB_C"],"k_lab_reverse":["LB_C","LB_A"],
        "t_optics_apron":["LB_O"],"t_coating_loop":["LB_C"]}.get(id,[])
    eq(landings==expected_landings,id+" expected raised forecourts reached on foot")
    var drift:=xz(p.position-start).length()
    eq(drift<.45 and zero_input==0,id+" physically stopped back at origin")
    eq(crossed>=2 and posmod(crossed,2)==0 and deepest< -389.,id+" physically crosses old north limit in and out")
    falls+=dropped
    total_length+=distance
    lab_goals+=reached
    lab_distance+=distance
    var result:={"origin_key":ld.route_origins[id],"closure_m":snappedf(drift,.0001),
        "beyond_old_edge_m":snappedf(inner_distance,.01),"deepest_z":snappedf(deepest,.001),"crossings":crossed,
        "input_gaps":zero_input,"trace_samples":track.size(),
        "max_tick_m":snappedf(max_step,.0001),"wall_contact_frames":hits,"off_floor_frames":airborne,
        "respawns":play.respawns-resets,"supported_landings":landings,"distance":snappedf(distance,.01),"goals":reached,
        "expected_goals":seq.size()-1,"cam_min":snappedf(min_cam,.001),"arm_min":snappedf(min_arm,.001),"invisible_ticks":hidden_model_ticks,"frames":frames0,"footsteps":play.step_count-count0,
        "passage_order":detected,"covered_ticks":bridge_ticks,"minimum_clearance":min_wall,"sprint":speed}
    route_report[id]=result
    print("LB_ROUTE ",id," ",JSON.stringify(result))
    print("LB_TRACE ",JSON.stringify({"id":id,"samples":track,"arrivals":checkpoints,"settled":trace_point(frames0+23,p.position)}))

func inspect_lab_caps()->void:
    var imported:=0
    var seen:=0
    var peak:=0.
    var seen_caps:=0
    var horizon_ok:=0
    for key0:String in ld.distant_proxies:
        var rec:Dictionary=ld.distant_proxies[key0]
        var art:=play.labs_art.find_child(str(rec.mesh),true,false) as MeshInstance3D
        if art==null:
            eq(false,"missing distant skyline "+key0)
            continue
        var bb:AABB=art.global_transform*art.get_aabb()
        var beyond:bool=bb.end.z< -437.86 or bb.position.x>182.84
        var visual:bool=art.visible and not rec.physical and art.mesh.get_surface_count()==1
        var physical:=false
        for cell:Dictionary in ld.collisions:
            if str(cell.source)==key0:physical=true
        if visual and beyond and not physical and art.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            horizon_ok+=1
        else:
            eq(false,"background scope "+key0)
    eq(horizon_ok==42 and ld.distant_proxies.size()==42,"optical backdrop outside the active rectangle, no physical claims")
    for id:String in ld.buildings:
        var row:Dictionary=ld.buildings[id]
        var yifu:=id=="w265390614"
        var node:MeshInstance3D
        if yifu:
            node=play.west_body.find_children("*","MeshInstance3D",true,false)[0]
        else:
            node=play.labs_art.find_child(str(row.mesh),true,false) as MeshInstance3D
        if node==null:
            eq(false,"missing imported geometry "+id)
            continue
        var points:Array[Vector3]=[]
        for i in range(node.mesh.get_surface_count()):
            var material:Material=node.mesh.surface_get_material(i)
            if material.resource_name!=("westroof" if yifu else "roof"):continue
            var arrays:=node.mesh.surface_get_arrays(i)
            for pos:Vector3 in arrays[Mesh.ARRAY_VERTEX]:points.append(node.global_transform*pos)
        var maximum:=0.
        for part:Dictionary in row.sections.values():
            for a:Array in part.ring:
                var expected:=Vector3(a[0],part.roof_m,a[1])
                var gap:=1000.
                for world:Vector3 in points:gap=minf(gap,world.distance_to(expected))
                maximum=maxf(maximum,gap)
                seen+=1
        peak=maxf(peak,maximum)
        eq(maximum<.001,"imported roof in 3D within 1 mm "+id+" max="+str(maximum))
        imported+=points.size()
    for row:Dictionary in ld.collisions:
        if not ld.buildings.has(str(row.source)):continue
        var hi:=-100.
        var c:=Vector3.ZERO
        for coord:Array in row.points:
            var v:=xyz(coord)
            c+=v
            hi=maxf(hi,v.y)
        c/=float(row.points.size())
        c.y=hi
        var hit:=ray(c+Vector3.UP*.33,c-Vector3.UP*.38,1)
        var valid:bool=hit.get("collider")!=null and str(hit.collider.get_meta("evidence",""))==row.source
        eq(valid and absf(hit.position.y-hi)<.014,"inside triangular Jolt cap "+str(row.name))
        seen_caps+=1
    print("LB_IMPORTED ",JSON.stringify({"source_section_vertices":seen,"vertices":imported,"worst_m":peak,"physical_caps":seen_caps,"background_nodes":horizon_ok}))

func inspect_lab_lights()->void:
    var uniforms:Array[String]=[]
    for u:Dictionary in play.LAB_LIGHT.get_shader_uniform_list():uniforms.append(str(u.name))
    uniforms.sort()
    eq(uniforms==["cinematic","dusk","ink","kind","night","sky_atlas","sun_dir"],"lab shader reflection complete")
    var shapes:Dictionary={}
    var visible_count:=0
    for art:Node3D in [play.labs_art,play.west_body,play.west_detail]:
        for inst:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
            for i in range(inst.mesh.get_surface_count()):
                var tag:=str(inst.mesh.surface_get_material(i).resource_name)
                if not play.ART_TYPES.has(tag):continue
                var m:Material=inst.get_surface_override_material(i)
                if m==play.labs_mats.get(tag) and m is ShaderMaterial and m.shader==play.LAB_LIGHT:
                    var kind:int=m.get_shader_parameter("kind")
                    shapes[str(kind)]=int(shapes.get(str(kind),0))+1
                    visible_count+=1
    eq(shapes.size()==11 and visible_count>=166 and int(shapes.get("10",0))==42,"all eleven surface classes including keyed background")
    eq(play.labs_mats.size()>=16,"shared window, cladding, brick, trim and porcelain materials")
    for phase:int in [0,1,2]:
        play.lighting.set_time(phase,true)
        await t(7)
        var actual:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        for key0:String in play.labs_mats:
            var m:ShaderMaterial=play.labs_mats[key0]
            var synced:bool=m.get_shader_parameter("cinematic")==play.cinematic and m.get_shader_parameter("sky_atlas")==play.campus.CLOUDS
            synced=synced and m.get_shader_parameter("sun_dir").distance_to(actual)<.0006
            synced=synced and absf(float(m.get_shader_parameter("dusk"))-play.lighting.dusk)<.0003
            synced=synced and absf(float(m.get_shader_parameter("night"))-play.lighting.night)<.0003
            eq(synced,"surface follows sky grade and period "+key0+" "+str(phase))
        var lit:=0
        for i in range(ld.art_lanterns.size()):
            var lamp:OmniLight3D=play.local_fixtures[-1-i]
            if lamp.visible and lamp.light_energy>.0:lit+=1
        eq(lit==(0 if phase==0 else ld.art_lanterns.size()),"twilight path and canopy lamps "+str(phase))
    play.lighting.set_time(1 if play.cinematic else 0,true)
    await t(5)
    print("LB_MATERIAL ",JSON.stringify({"film":play.cinematic,"materials":play.labs_mats.size(),"surfaces":visible_count,"types":shapes}))

func inspect_labs()->void:
    eq(play.campus.active_bounds.get_child_count()==4 and play.campus.floor.get_child_count()==1,"one shared perimeter and grade")
    eq(play.campus.active_bounds.name==&"ExtendedSliceBoundary","earlier perimeter removed in place")
    eq(play.campus.info.routes.size()==23,"all East routes retained without duplicates")
    eq(play.campus.info.lookouts.size()==27,"old and current postcard views")
    eq(play.letters.size()==8 and play.letters[0].text=="马" and play.letters[4].text=="厦","vertical tower title")
    var named:=0
    for i in range(5,8):
        var label:Label3D=play.letters[i]
        var placed:Dictionary=ld.labels[i]
        var source:String=ld.entries[str(placed.entry)].owner
        if label.text==ld.buildings[source].name and label.get_meta("evidence","")=="illustrative_wayfinding_not_photographed":named+=1
        var axis:=xyz(placed.facing).normalized()
        eq(label.global_basis.z.dot(axis)>.999 and label.global_position.distance_to(xyz(placed.at))<.001,"outward plaque "+label.text)
    eq(named==3,"three map-derived wayfinding names, not outdoor photo claims")
    for label:Label3D in play.letters:
        for glyph in label.text.length():eq(label.font.has_char(label.text.unicode_at(glyph)),"licensed CJK glyph for "+label.text+" "+str(glyph))
    for code in play.LAB_HELP.length():
        eq(play.LAB_FONT.has_char(play.LAB_HELP.unicode_at(code)),"hint glyph "+str(code))
    var count:=0
    var hits:=0
    for x in [-220.,-165.,-151.,-99.,-79.,-26.,-11.,4.,26.,57.,109.]:
        var point:=Vector3(x,0.,-383.5)
        var c:=ray(point+Vector3(0.,1.46,2.1),point+Vector3(0.,1.46,-2.1),1)
        if c.get("collider")==play.campus.active_bounds:hits+=1
        for dz in [-46.9,-36.,-18.,-4.,-1.,0.,1.,3.]:
            var g:=point+Vector3(0.,.27,dz)
            if ray(g,g-Vector3.UP*.53,2).get("collider")==play.campus.floor:count+=1
    eq(hits==0 and count==88,"eleven old seams open; 88 actual floor taps")
    for x in [-223.,-165.,-23.,6.,39.,63.,96.,105.]:
        var wall:=ray(Vector3(x,1.07,-433.93),Vector3(x,1.07,-437.11),1)
        eq(wall.get("collider")==play.campus.active_bounds,"outer stop exists at "+str(x))
    # Here the international residence straddles the edge. The building
    # itself, not the boundary behind it, must be the first physical stop.
    var edge_hit:=ray(Vector3(162.,1.07,-431.),Vector3(162.,1.07,-437.11),1)
    eq(edge_hit.has("collider") and edge_hit.collider.get_meta("evidence","")=="w546952962","dormitory edge blocks before outer stop")
    var post:=0
    var checked:=0
    for k:String in ld.roads:
        var road:Dictionary=ld.roads[k]
        for s:Array in road.sections_xz_nxz_miter_laneL_totalL_laneR_totalR:
            var where:=Vector3(s[0],0.,s[1])
            if where.x< -277.65 or where.x>180.65 or where.z< -435.15:continue
            var floor_hit:=ray(where+Vector3.UP*.327,where-Vector3.UP*.188,2)
            if floor_hit.get("collider")==play.campus.floor:post+=1
            checked+=1
    eq(checked>750 and post==checked,"walkable grade beneath sampled in-bound road centers")
    print("LB_SEAM ",JSON.stringify({"supported_road_stations":post,"road_stations":checked,"seam_taps":count,"unexpected_old_stops":hits}))
    key(KEY_T)
    await t(41)
    eq(not play.scene_snap and p.control_enabled and p.camera.is_current() and p.is_on_floor(),"T starts a free walk")
    eq(xz(p.position-xyz(ld.portal)).length()<.032,"T uses intended lab-court portal")
    eq(play.landing.text=="东院综合实验楼 · 街前","lab HUD resolves")
    var gaze:=xyz(ld.look_target)
    eq(-p.camera.global_basis.z.dot((gaze-p.camera.global_position).normalized())>.996,"T points at the general lab rain hood")
    eq(ray(p.camera.global_position,gaze,1).is_empty(),"T entrance gaze clear")
    key(KEY_P)
    await t(5)
    for name0:String in play.LAB_STILLS:
        var view:Dictionary=ld.views[name0]
        var origin:=xyz(view.at)
        var dir:=xyz(view.target)-origin
        var current:bool=play.postcard.is_current() and play.postcard.global_position.distance_to(origin)<.006
        eq(current and -play.postcard.global_basis.z.dot(dir.normalized())>.999,"lab postcard "+name0)
        var h:=ray(origin,origin+dir*.783,1)
        eq(h.is_empty(),"clear postcard foreground "+name0)
        if not h.is_empty():print("LB_SIGHT ",name0," ",h.collider.name," ",h.position)
        key(KEY_TAB)
        await t(4)
    eq(play.postcard.global_position.distance_to(xyz(ld.views.lab_rainline.at))<.006,"Tab cycles all eight")
    key(KEY_K)
    await t(39)
    eq(p.camera.is_current() and not play.lab_postcards and play.q_active,"K returns to inherited scene controls")
    key(KEY_F7)
    await t(6)
    await inspect_lab_lights()
    key(KEY_F7)
    await t(6)
    await inspect_lab_lights()

func _work()->void:
    var opts:=OS.get_cmdline_user_args()
    play=load("res://mafangshan_east_labs.tscn").instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    qd=play.qiushi
    ld=play.labs
    await t(36)
    eq(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics","Jolt backend selected")
    eq(play.cinematic!=opts.has("--classic"),"requested daylight or cinematic scene")
    eq(ld.schema=="wut.me.labs/0.5.0" and ld.buildings.size()==14,"ME full and edge support + MW context")
    eq(ld.boundary==[-278.,-435.5,181.,310.] and ld.ground_envelope==[-317.,-450.,222.,366.],"new rectangle and safety margin")
    if not opts.has("--lb-motion-only"):
        imported_caps()
        inspect_lab_caps()
        await lab_blend()
        await inspect_labs()
        await probe_qiushi_parent()
        qd=ld
        for uid:String in ld.entries:
            await door_check(uid,false)
            await door_check(uid,true)
        qd=play.qiushi
        if not opts.has("--lb-new-only"):
            for uid:String in qd.entries:
                await door_check(uid,false)
                await door_check(uid,true)
    if not opts.has("--lb-probes"):
        for id:String in ld.routes:await lab_route(id)
        for place:String in ["东院综合实验楼 · 街前","马房山大厦 · 弧廊","材料涂层实验室 · 前庭","东院 · 窄巷","老光纤楼2 · 前庭","东院 · 外围街区"]:
            eq(play.landmark_visits.has(place),"new route detected "+place)
        if not opts.has("--lb-new-only"):
            for id:String in qd.routes:await q_route(id)
            for spot:String in ["求实楼 · 南庭水景","求实楼 · 西连廊","求实楼 · 东连廊","求实楼 · 北广场","求实楼 · 南门厅","东院七舍 · 林间小路"]:
                eq(play.landmark_visits.has(spot),"old route detected "+spot)
            for id in ["hongyi_to_pergola","library_to_siyuan","sports_to_hongyi","gate_academic_loop","west_entry","east_entry","sports_loop","north_walk","gate_to_archive","bike_side_walk","archive_to_library"]:
                await route(id)
    print("ME_LABS_QA ",JSON.stringify({"passes":passes,"fails":fails,"failures":fails_list,
        "routes":route_report,"probe_counts":probe_counts,"approach":approach,"new_goals":lab_goals,
        "new_distance_m":snappedf(lab_distance,.01),"distance_m":snappedf(total_length,.01),"falls":falls,
        "physics":ProjectSettings.get_setting("physics/3d/physics_engine"),"rendered":false}))
    play.queue_free()
    await t(12)
    quit(1 if fails else 0)
