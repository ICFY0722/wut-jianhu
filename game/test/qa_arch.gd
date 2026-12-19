extends "res://test/qa_me.gd"
## Check only the added East07 area. Fixed physics steps are not actual FPS.
const TRACK="arc_to_lime_court"
var scene:Dictionary
var traces:Array=[]
var arrivals:Array=[]
var camera_note:Array=[]
var mesh_note:Dictionary={}
var slopes:Array=[]
var support_count:=0

func xyz(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

func setup_check()->void:
    var key0:String=play.ARCH_PIN
    var b:Dictionary=scene.buildings[key0]
    eq(play.arch_art.name==&"ME_LimeCourtOverlay" and play.forum_art.name==&"ME_ForumOverlay","both East 06 and East 07 active")
    eq(scene.buildings.size()==1 and play.removed_visuals.size()==7 and play.labs.distant_proxies.size()==36,"a single additional footprint promoted")
    var old:=play.labs_art.find_child(b.retired,true,false) as MeshInstance3D
    eq(old!=null and not old.is_visible_in_tree() and old.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"previous nonphysical silhouette cannot render or shadow")
    var art:=play.arch_art.find_child(b.mesh,true,false) as MeshInstance3D
    eq(art!=null and art.is_visible_in_tree() and art.mesh.get_surface_count()>=8,"new building visible with relief and materials")
    var corners:=0
    var peak:=0.
    for i in range(art.mesh.get_surface_count()):
        if art.mesh.surface_get_material(i).resource_name!=&"roof":continue
        var verts:PackedVector3Array=art.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
        for a:Array in b.footprint:
            var expected:=Vector3(a[0],b.model_cap_m,a[1])
            var nearest:=999.
            for v:Vector3 in verts:nearest=minf(nearest,(art.global_transform*v).distance_to(expected))
            if nearest<.001:corners+=1
            peak=maxf(peak,nearest)
    eq(corners==8,"all eight imported nonconvex corners match source to under 1mm (not survey accuracy)")
    var bodies:=0
    for o:StaticBody3D in play.campus.static_objects:
        if o.get_meta("evidence","")==key0:bodies+=1
    eq(bodies==1,"one main collision body")
    var contacts:=0
    for c:Dictionary in scene.collisions:
        if c.source!=key0:continue
        var pt:=Vector3.ZERO
        for n in range(3,6):pt+=xyz(c.points[n])/3.
        var hit:=ray(pt+Vector3.UP,pt-Vector3.UP*.475,1)
        if not hit.is_empty() and hit.collider.get_meta("evidence","")==key0 and absf(hit.position.y-pt.y)<.012:contacts+=1
    eq(contacts==6,"six roof triangles produce actual Jolt solids")
    mesh_note={"id":key0,"max_import_vertex_error_m":peak,"corners":corners,"roof_contacts":contacts,"visible":art.is_visible_in_tree()}
    eq(play.campus.active_bounds.get_child_count()==12 and play.campus.floor.get_child_count()==1,"single continuous floor and twelve-edge perimeter")
    for x in [-145.,-95.,-65.,-58.6,-50.,-33.,-18.,-7.,1.,23.]:
        var hit:=ray(Vector3(x,1.11,-533.4),Vector3(x,1.11,-535.83),1)
        eq((hit.get("collider")==play.campus.active_bounds)==(x< -60.34 or x> -2.6),"north gate aperture X "+str(x))
    for x in [-57.,-34.,-17.,-4.]:
        var h:=ray(Vector3(x,1.,-590.11),Vector3(x,1.,-593.27),1)
        eq(h.get("collider")==play.campus.active_bounds,"new northern edge X "+str(x))
        for z in [-534.22,-534.86,-550.,-570.,-590.]:
            var down:=ray(Vector3(x,.255,z),Vector3(x,-.197,z),2)
            if down.get("collider")==play.campus.floor and absf(down.position.y)<.006:support_count+=1
    eq(support_count==20,"continuous ground below new slice including prior boundary")
    var f:Dictionary=scene.entry_frame
    for mark:Array in [[0.,1.013,.616],[0.,2.523,.338],[-3.825,3.3,.309],[3.772,3.3,.309]]:
        var at:Vector3=xyz(f.origin)+xyz(f.along)*mark[0]+xyz(f.outward)*mark[1]
        var hit:=ray(at+Vector3.UP,at-Vector3.UP*.21,2)
        var ok:=not hit.is_empty() and absf(float(hit.position.y)-float(mark[2]))<.035
        slopes.append({"at":[mark[0],mark[1]],"y":float(hit.position.y) if hit else -1.,"ok":ok})
        eq(ok,"landing or incline height "+str(mark))
    var missing:=""
    var all_text:String=play.ARCH_HINT+"水泥混凝土实验楼 · 门厅水泥楼 · 林荫小院水泥楼 · 北侧步道"
    for sign:Label3D in play.arch_labels:all_text+=sign.text
    for i in all_text.length():
        if not play.ARCH_FONT.has_char(all_text.unicode_at(i)):missing+=all_text.substr(i,1)
    eq(play.arch_labels.size()==6 and missing=="","inscriptions and cues covered by local font: "+missing)
    eq(play.arch_mats.size()==5,"five tile / overlight / door material instances")
    var inner:=play.arch_art.find_child("LC_Reveal",true,false) as MeshInstance3D
    eq(is_instance_valid(inner) and inner.mesh.get_surface_count()>5 and play.arch_mats.lc_dark_glass.shader==play.ARCH_PANE,"optical backing and separate pane material present")
    var initial:bool=play.cinematic
    for i in range(2):
        key(KEY_F7)
        await t(4)
        var sun:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        var live:=0
        for mat:ShaderMaterial in play.arch_mats.values():
            if mat.get_shader_parameter("sun_dir").distance_to(sun)<.0002 and mat.get_shader_parameter("sky_atlas")==play.campus.CLOUDS and mat.get_shader_parameter("cinematic")==play.cinematic and is_equal_approx(float(mat.get_shader_parameter("dusk")),play.lighting.dusk):live+=1
        eq(live==5 and play.cinematic==(not initial if i==0 else initial),"F7 maintains all sun bindings "+str(i))
    eq(info.routes.has("glazed_eaves_to_arc") and info.routes.has(TRACK),"old and new itineraries coexist")

func cameras()->void:
    key(KEY_C)
    await t(38)
    var g:Dictionary=scene.gates.C
    eq(p.camera.is_current() and p.control_enabled and p.is_on_floor() and xz(p.position-xyz(g.point)).length()<.044,"C reaches courtyard arrival")
    eq(play.landing.text=="水泥混凝土实验楼 · 门厅","C context label")
    eq(ray(p.camera.global_position,p.camera.global_position.lerp(xyz(g.look),.86),1).is_empty(),"C arrival center clear")
    var start_mode:int=play.lighting.period
    for index in range(3):
        key(KEY_L)
        await t(144)
        var mode:int=play.lighting.period
        var matched:=0
        var target:=Vector2(0. if mode==0 else 1.,1. if mode==2 else 0.)
        var sun:Vector3=play.lighting.sky_material.get_shader_parameter("sun_direction")
        for mat:ShaderMaterial in play.arch_mats.values():
            var sampled:=Vector2(float(mat.get_shader_parameter("dusk")),float(mat.get_shader_parameter("night")))
            if sampled.distance_to(target)<.0001 and mat.get_shader_parameter("sun_dir").distance_to(sun)<.0002:matched+=1
        eq(matched==5 and mode==(start_mode+1+index)%3,"L day/dusk/night cohort "+str(mode))
    key(KEY_P)
    await t(6)
    for token:String in scene.views:
        var shot:Dictionary=scene.views[token]
        var eye:=xyz(shot.at)
        var dir:=xyz(shot.target)-eye
        var hit:=ray(eye,eye+dir*.842,1)
        var pose:bool=play.postcard.global_position.distance_to(eye)<.007 and -play.postcard.global_basis.z.dot(dir.normalized())>.9998 and absf(play.postcard.fov-float(shot.vertical_fov))<.004
        eq(play.postcard.is_current() and not p.control_enabled and pose,token+" calibrated lens")
        eq(hit.is_empty(),token+" physical center ray, first 84.2 percent unobstructed")
        camera_note.append({"name":token,"pose":pose,"clear842":hit.is_empty(),"hit":str(hit.collider.name) if hit else ""})
        key(KEY_TAB)
        await t(4)
    key(KEY_P)
    await t(4)
    eq(p.camera.is_current() and p.control_enabled and p.visual.visible,"C photos return to real avatar")
    key(KEY_M)
    await t(26)
    eq(xz(p.position-xyz(play.forum.gates.M.point)).length()<.04 and not play.arch_active,"M still uses 06 arrival")
    key(KEY_N)
    await t(35)
    eq(xz(p.position-xyz(scene.gates.N.point)).length()<.04 and p.is_on_floor(),"N still starts 06 north court")
    key(KEY_P)
    await t(4)
    var pin:Dictionary=play.forum.views[play.forum_cards.N[0]]
    eq(play.postcard.global_position.distance_to(xyz(pin.at))<.005,"N original photo group restored")
    key(KEY_P)
    await t(5)
    eq(p.is_on_floor() and p.control_enabled and p.camera.is_current() and not play.arch_active,"N walking start ready")

func sample(i:int)->Array:
    return [i,snappedf(p.position.x,.0001),snappedf(p.position.y,.0001),snappedf(p.position.z,.0001)]

func walk()->void:
    var seq:Array=info.routes[TRACK]
    var base:=play.respawns as int
    var high_y:=0.
    play.landmark_visits.clear()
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
    var old:=last.z< -534.5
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
            if remaining<.178:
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
            var inside:=p.position.z< -534.5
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
            if not p.is_on_floor():
                if floating<3:print("FLOAT ",i," ",p.position)
                floating+=1
            if p.is_on_wall():
                if bumps<3:print("CONTACT ",i," ",p.position)
                bumps+=1
            if not p.visual.visible:
                if hidden<3:print("CLOSE ",i," ",p.position," ",p.arm)
                hidden+=1
            high_y=maxf(high_y,p.position.y)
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
    eq(complete==seq.size()-1 and end_error<.395,"N to portal and inner court then back to N fully on foot")
    eq(crest<.113 and base==play.respawns and warps==0 and zero_input==0,"continuous movement; no warps, gaps or resets")
    eq(floating==0 and falls==0 and p.is_on_floor(),"every sampled physics step supported")
    eq(bumps==0 and hidden==0 and nearest_arm>.683,"no contact or hidden avatar during travel")
    eq(crossings==4 and lowest_z< -586. and added>140.,"crossed old limit in both directions onto new region")
    eq(play.step_count-feet>240 and sprint_frames>640,"real walking and sprint actions")
    var sections:=0
    for label in ["水泥混凝土实验楼 · 门厅","水泥楼 · 林荫小院","水泥楼 · 北侧步道","东院 · 弧廊树影"]:
        if play.landmark_visits.has(label):sections+=1
    eq(sections==4,"all four cues appeared during movement")
    eq(high_y>.59 and high_y<.661,"landing actually reached by controls")
    report={"route":TRACK,"start":str(arrival_position),"end":str(p.position),"end_offset_m":snappedf(end_error,.0001),
       "goals":complete,"expected":seq.size()-1,"walked_m":snappedf(length,.01),"inside_extension_m":snappedf(added,.01),
       "frames":elapsed,"sprint_frames":sprint_frames,"footsteps":play.step_count-feet,"lost_input":zero_input,
       "falls":falls,"off_ground_frames":floating,"wall_frames":bumps,"hidden_actor_frames":hidden,"resets":play.respawns-base,
       "max_step_m":snappedf(crest,.0001),"min_arm_m":snappedf(nearest_arm,.001),"crossings":crossing_records,
       "peak_y":snappedf(high_y,.001),"min_z":snappedf(lowest_z,.001),"trace_samples":traces.size(),"test_scene":str(play.scene_file_path)}


func _work()->void:
    var entry:=str(ProjectSettings.get_setting("application/run/main_scene"))
    play=load(entry).instantiate()
    root.add_child(play)
    p=play.player
    info=play.campus.info
    scene=play.arch
    await t(34)
    eq(entry=="res://mafangshan_east_arch.tscn" and play.name==&"MafangshanEastArch" and play.test_mode,"standalone actual main scene")
    eq(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics" and Engine.physics_ticks_per_second==60,"Jolt fixed 60 Hz, not FPS data")
    await setup_check()
    await cameras()
    if fails==0:await walk()
    report["passed"]=passes
    report["failed"]=fails
    report["reasons"]=fails_list
    report["camera_pins"]=camera_note
    report["sections"]=mesh_note
    report["floor_samples"]=support_count
    report["grade_samples"]=slopes
    report["engine"]=Engine.get_version_info().string
    report["mode"]="headless / fixed_delta / geometry and controls only"
    print("LC_REPORT ",JSON.stringify(report))
    print("LC_SAMPLES ",JSON.stringify({"columns":["physics_step","x","y","z"],"map":scene.map.attribution,"license":scene.map.license,"samples":traces,"arrivals":arrivals}))
    play.queue_free()
    await t(3)
    quit(1 if fails>0 else 0)
