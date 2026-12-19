extends "res://test/qa_me.gd"
## Fixed-step Jolt input test; no GPU pixel claims, no route teleportation or controller substitution.
const TRACK="glazed_eaves_to_arc"
var scene:Dictionary
var camera_count:=0
var cap_count:=0
var floor_count:=0
var traces:Array=[]
var arrivals:Array=[]
var camera_note:Array=[]
var section_checks:Array=[]

func xyz(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

func visual_contract()->void:
    eq(play.forum_art.name==&"ME_ForumOverlay","new artwork installed in the actual East world")
    eq(scene.buildings.size()==6 and play.removed_visuals.size()==6,"six replacements, never counted on top of old art")
    eq(play.labs.distant_proxies.size()==37,"five optically distant proxies replaced; other 37 left as backdrop")
    for id:String in scene.buildings:
        var row:Dictionary=scene.buildings[id]
        var node:=play.campus.find_child(str(row.retired),true,false) as MeshInstance3D
        eq(node!=null and not node.is_visible_in_tree() and node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"retired mesh cannot render or shadow "+id)
        var art:=play.forum_art.find_child(str(row.mesh),true,false) as MeshInstance3D
        eq(art!=null and art.is_visible_in_tree() and art.mesh.get_surface_count()>2,"authored replacement visible "+id)
        var walls:=0
        for body:StaticBody3D in play.campus.static_objects:
            if body.get_meta("evidence","")==id and body.name!=&"FE_TowerCap":walls+=1
        eq(walls==1,"one primary solid body "+id)
        var pinned:=0
        var peak:=0.
        for i in range(art.mesh.get_surface_count()):
            var source:Material=art.mesh.surface_get_material(i)
            if source.resource_name!=&"roof":continue
            var pts:PackedVector3Array=art.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
            for corner:Array in row.footprint:
                var nearest:=9999.
                for pt:Vector3 in pts:
                    nearest=minf(nearest,(art.global_transform*pt).distance_to(Vector3(corner[0],row.model_cap_m,corner[1])))
                if nearest<.001:pinned+=1
                peak=maxf(peak,nearest)
        eq(pinned==row.footprint.size(),"Godot-imported ground plan matches every corner "+id)
        var contacts:=0
        for cell:Dictionary in scene.collisions:
            if str(cell.source)!=id or not str(cell.name).begins_with("FE_"+id+"."):continue
            var top:=Vector3.ZERO
            for j in range(3,6):top+=xyz(cell.points[j])/3.
            # On the tower only, a second physical cap rides atop the original deck.
            var hit:=ray(top+Vector3.UP*6.,top-Vector3.UP*.295,1)
            if not hit.is_empty() and hit.collider.get_meta("evidence","")==id and (absf(hit.position.y-top.y)<.012 or (id=="w264580780" and absf(hit.position.y-22.982)<.012)):
                contacts+=1
        eq(contacts==row.footprint.size()-2,"Jolt solid contact above each plan triangle "+id)
        cap_count+=contacts
        section_checks.append({"id":id,"imported_vertices":pinned,"max_import_vertex_error_m":peak,"contacts":contacts})
    eq(play.campus.active_bounds.get_child_count()==8 and play.campus.floor.get_child_count()==1,"one stepped perimeter and one continuous floor")
    for x in [-216.,-165.,-2.,4.,28.,49.,97.]:
        var p0:=Vector3(x,1.214,-433.081)
        var hit:=ray(p0,p0-Vector3(0,0,4.9),1)
        var wall:bool=hit.get("collider")==play.campus.active_bounds
        eq(wall==(x< -171. or x>38.),"old stop retired only within opening at X "+str(x))
    for x in [-163.,-137.,-55.,-9.,2.,31.]:
        var hit:=ray(Vector3(x,1.31,-532.9),Vector3(x,1.31,-536.2),1)
        eq(hit.get("collider")==play.campus.active_bounds,"north return edge "+str(x))
        for z in [-434.,-437.,-458.,-486.,-511.,-533.]:
            var whole:=ray(Vector3(x,.37,z),Vector3(x,-.223,z),2)
            if whole.get("collider")==play.campus.floor and absf(whole.position.y)<.008:floor_count+=1
    eq(floor_count==36,"continuous physical ground at 36 old and new stations")
    eq(play.forum_labels.size()==scene.labels.size(),"exterior lettering exists")
    var glyphs:=play.FORUM_HINT as String
    for word:Label3D in play.forum_labels:glyphs+=word.text
    var omitted:=""
    for i in glyphs.length():
        if not play.FORUM_FONT.has_char(glyphs.unicode_at(i)):omitted+=glyphs.substr(i,1)
    eq(omitted=="","font covers current markers and hotkeys; omitted="+omitted)
    eq(play.forum_mats.size()==8,"masonry and glazed ceramic channels bound")
    var initial:bool=play.cinematic
    for i in range(2):
        key(KEY_F7)
        await t(4)
        var raydir:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        var ok:=0
        for mat:ShaderMaterial in play.forum_mats.values():
            if mat.get_shader_parameter("sun_dir").distance_to(raydir)<.0002 and is_equal_approx(float(mat.get_shader_parameter("dusk")),play.lighting.dusk) and mat.get_shader_parameter("sky_atlas")==play.campus.CLOUDS and mat.get_shader_parameter("cinematic")==play.cinematic:ok+=1
        eq(ok==8 and play.cinematic==(not initial if i==0 else initial),"F7 binds current sun, atlas and grade to each new finish "+str(i))

func views(group:String,code:int)->void:
    key(code)
    await t(42)
    var gate:Dictionary=scene.gates[group]
    eq(p.camera.is_current() and p.control_enabled and p.is_on_floor() and xz(p.position-xyz(gate.point)).length()<.038,group+" ordinary player shortcut on ground")
    eq(play.landing.text==("机电楼 · 青瓦长廊" if group=="M" else "东院 · 弧廊树影"),group+" contextual area title")
    eq(ray(p.camera.global_position,p.camera.global_position.lerp(xyz(gate.look),.86),1).is_empty(),group+" spawn foreground clear")
    key(KEY_P)
    await t(4)
    for name0:String in play.forum_cards[group]:
        var v:Dictionary=scene.views[name0]
        var pos:=xyz(v.at)
        var dir:=xyz(v.target)-pos
        var hit:=ray(pos,pos+dir*.842,1)
        var eye:bool=play.postcard.global_position.distance_to(pos)<.006 and -play.postcard.global_basis.z.dot(dir.normalized())>.9998 and absf(play.postcard.fov-float(v.vertical_fov))<.003
        eq(play.postcard.is_current() and eye and not p.control_enabled,name0+" key-selected lens and pose")
        eq(hit.is_empty(),name0+" foreground clear on center ray")
        camera_note.append({"name":name0,"clear842":hit.is_empty(),"pose":eye,"hit":str(hit.collider.name) if hit else ""})
        camera_count+=1
        key(KEY_TAB)
        await t(4)
    key(KEY_P)
    await t(5)
    eq(p.camera.is_current() and p.control_enabled and p.visual.visible,group+" return to walking")

func sample(i:int)->Array:
    return [i,snappedf(p.position.x,.0001),snappedf(p.position.y,.0001),snappedf(p.position.z,.0001)]

func walk()->void:
    var seq:Array=info.routes[TRACK]
    var base:=play.respawns as int
    var feet:=play.step_count as int
    var elapsed:=0
    var complete:=0
    var bumps:=0
    var floating:=0
    var warps:=0
    var hidden:=0
    var crossings:=0
    var zero_input:=0
    var crest:=0.
    var length:=0.
    var added:=0.
    var nearest_arm:=99.
    var lowest_z:=p.position.z
    var last:=p.position
    var crossing_records:Array=[]
    var arrival_position:Vector3=p.position
    var old:=last.z< -435.5
    var sprint:=false
    var sprint_frames:=0
    traces.append(sample(0))
    arrivals.append(0)
    # Gaze and action only. The same CharacterBody3D applies acceleration / gravity / collision.
    p.pitch=-.082
    Input.action_press("go_up")
    for i in range(1,seq.size()):
        var goal:=xyz(seq[i])
        var budget:=ceili(xz(goal-p.position).length()*60./2.01)+137
        var reached:=false
        for j in range(budget):
            var delta_xz:=xz(goal-p.position)
            var remaining:=delta_xz.length()
            if remaining<.256:
                reached=true
                break
            var run_now:=remaining>4.1
            if run_now!=sprint:
                sprint=run_now
                if sprint:Input.action_press("sprint")
                else:Input.action_release("sprint")
            if sprint:sprint_frames+=1
            p.yaw=atan2(-delta_xz.x,-delta_xz.y)
            await physics_frame
            elapsed+=1
            var step:=xz(p.position-last).length()
            var inside:=p.position.z< -435.5
            if inside!=old:
                crossings+=1
                crossing_records.append(sample(elapsed))
                old=inside
            if inside:added+=step
            if not Input.is_action_pressed("go_up"):zero_input+=1
            length+=step
            crest=maxf(crest,p.position.distance_to(last))
            if p.position.distance_to(last)>.113:warps+=1
            if p.position.y< -1.:falls+=1
            if not p.is_on_floor():floating+=1
            if p.is_on_wall():bumps+=1
            if not p.visual.visible:hidden+=1
            lowest_z=minf(lowest_z,p.position.z)
            nearest_arm=minf(nearest_arm,p.arm)
            if elapsed%12==0:traces.append(sample(elapsed))
            last=p.position
        if not reached:
            eq(false,"stopped at target "+str(i)+" actual "+str(p.position)+" goal "+str(goal))
            break
        if int(traces[-1][0])!=elapsed:traces.append(sample(elapsed))
        arrivals.append(traces.size()-1)
        complete+=1
        eq(absf(p.position.y-goal.y)<.175,TRACK+" target "+str(i)+" reached at expected ground height")
    Input.action_release("go_up")
    Input.action_release("sprint")
    await t(24)
    var end_error:=xz(p.position-xyz(seq[-1])).length()
    eq(complete==seq.size()-1 and end_error<.438,"entire itinerary reached T on foot from M")
    eq(crest<.113 and base==play.respawns and warps==0 and zero_input==0,"continuous movement; no warps, gaps or resets")
    eq(floating==0 and falls==0 and p.is_on_floor(),"every sampled physics step supported")
    eq(bumps==0 and hidden==0 and nearest_arm>.683,"no contact or hidden avatar during travel")
    eq(crossings==2 and lowest_z< -504. and added>335.,"crossed old limit in both directions onto new region")
    eq(play.step_count-feet>630 and sprint_frames>2500,"real walking and sprint actions")
    var sections:=0
    for label in ["机电楼 · 青瓦长廊","东院 · 弧廊树影","东院 · 土木结构实验楼","复材楼 · 林间小路","东院 · 实验楼北庭"]:
        if play.landmark_visits.has(label):sections+=1
    eq(sections==5,"all five neighborhood cues appeared")
    report={"route":TRACK,"start":str(arrival_position),"end":str(p.position),"end_offset_m":snappedf(end_error,.0001),
       "goals":complete,"expected":seq.size()-1,"walked_m":snappedf(length,.01),"inside_extension_m":snappedf(added,.01),
       "frames":elapsed,"sprint_frames":sprint_frames,"footsteps":play.step_count-feet,"lost_input":zero_input,
       "falls":falls,"off_ground_frames":floating,"wall_frames":bumps,"hidden_actor_frames":hidden,"resets":play.respawns-base,
       "max_step_m":snappedf(crest,.0001),"min_arm_m":snappedf(nearest_arm,.001),"crossings":crossing_records,
       "min_z":snappedf(lowest_z,.001),"trace_samples":traces.size(),"test_scene":str(play.scene_file_path)}

func _work()->void:
    var entry:=str(ProjectSettings.get_setting("application/run/main_scene"))
    play=load(entry).instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    scene=play.forum
    await t(38)
    eq(entry=="res://mafangshan_east_forum.tscn" and play.name==&"MafangshanEastForum" and play.test_mode,"independent project starts through real main scene")
    eq(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics" and Engine.physics_ticks_per_second==60,"Jolt 60 fixed physics, not FPS data")
    await visual_contract()
    await views("N",KEY_N)
    key(KEY_T)
    await t(34)
    key(KEY_P)
    await t(6)
    eq(play.postcard.global_position.distance_to(xyz(play.labs.views.lab_rainline.at))<.01 and absf(play.postcard.fov-play.old_postcard_fov)<.001,"legacy laboratorial cards preserved")
    await views("M",KEY_M)
    if fails==0:
        await walk()
    report["passed"]=passes
    report["failed"]=fails
    report["reasons"]=fails_list
    report["camera_pins"]=camera_note
    report["cap_samples"]=cap_count
    report["floor_samples"]=floor_count
    report["sections"]=section_checks
    report["engine"]=Engine.get_version_info().string
    report["mode"]="headless / fixed_delta / geometry and controls only"
    print("FE_REPORT ",JSON.stringify(report))
    print("FE_SAMPLES ",JSON.stringify({"columns":["physics_step","x","y","z"],"map":scene.map.attribution,"license":scene.map.license,"samples":traces,"arrivals":arrivals}))
    play.queue_free()
    await t(3)
    quit(1 if fails>0 else 0)
