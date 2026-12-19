extends "res://yujiatou_north/route.gd"
## Uses the original Explorer, level collision and keyboard bindings. Facing is set by yaw as for mouse input;
## never set position, respawn, change a wall or edit player velocity in this harness.
var contacts:Array=[]
var lights:Array=[]
var step_heights:Array=[]
var spine:Array=[]
var key_distance:=0.
var west_metres:=0.
var original_metres:=0.
var last_y:=0.
var max_vertical:=0.
var outcome_names:Dictionary={}

func _physics_process(delta:float)->void:
    super._physics_process(delta)
    if not tracking:return
    if player.position.x< -111.6:west_metres+=distance_m-original_metres
    original_metres=distance_m
    max_vertical=maxf(max_vertical,absf(player.position.y-last_y))
    last_y=player.position.y
    if ticks%24==0:
        spine.append([snappedf(player.position.x,.01),snappedf(player.position.z,.01),snappedf(player.position.y,.01)])

func check(name_:String,ok:bool)->void:
    super.check(name_,ok)
    outcome_names[name_]=ok

func validate_scene()->void:
    var w=scene.west
    check("west_entry_scene",scene.scene_file_path=="res://yujiatou_west/demo.tscn" and scene.joined and w.manifest.format=="whut.yt.west/0.4")
    check("original_Explorer_rig",player.get_script().resource_path=="res://scripts/explorer.gd" and player.is_on_floor() and player.camera.current and player.visual.skeleton.get_bone_count()>10 and player.collision_mask==3)
    check("no_hub_replacement",ProjectSettings.get_setting("application/run/main_scene")=="res://campus_hub/hub.tscn")
    check("original_layers",scene.campus.buildings.size()==13 and scene.south.buildings.size()==14 and scene.north.manifest.probe_roofs.size()==32)
    check("northeast_seams",scene.campus.matched_limits==2 and scene.south.matched_limits==1 and scene.south.released_seam)
    check("west_seams",scene.campus.west_limits==1 and scene.south.west_limits==1 and scene.campus.clipped and scene.south.clipped)
    check("west_grove_replaced",scene.campus.west_posts==37 and scene.campus.west_trees==37 and scene.south.west_foliage==59)
    check("no_horizon_overlap",w.buildings.size()==10 and w.manifest.probe_roofs.size()==5)
    check("Jolt_60",ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics" and Engine.physics_ticks_per_second==60)
    for z:float in [20.72,96.77,357.,477.83,550.1]:
        check("open_west_passage:"+str(z),ray(Vector3(-108.,1.,z),Vector3(-117.,1.,z),2).is_empty())
    for z:float in [-32.,706.]:
        check("retained_west_end:"+str(z),not ray(Vector3(-108.,1.,z),Vector3(-117.,1.,z),2).is_empty())
    for z:float in [13.,343.,547.]:
        check("new_outer_guard:"+str(z),not ray(Vector3(-262.,1.,z),Vector3(-269.,1.,z),2).is_empty())
    check("new_north_guard",not ray(Vector3(-148.,.96,11.),Vector3(-148.,.96,6.),2).is_empty())
    check("new_south_guard",not ray(Vector3(-178.,.96,550.),Vector3(-178.,.96,554.),2).is_empty())
    for uv:Array in [[-207.055,94.5],[-206.945,94.5],[-113.98,357.],[-114.23,357.],[-114.14,477.77],[-114.07,477.77],
            [-211.07,135.449],[-211.07,135.551],[-146.,135.441],[-146.,135.556],[-252.,135.438],[-252.,135.561]]:
        var h:=ray(Vector3(uv[0],.69,uv[1]),Vector3(uv[0],-.61,uv[1]))
        check("floor:"+str(uv),not h.is_empty() and absf(h.position.y)<.01)
    for key:String in w.manifest.probe_roofs:
        var loc:Array=w.manifest.probe_roofs[key]
        var h:=ray(Vector3(loc[0],59.,loc[1]),Vector3(loc[0],.53,loc[1]))
        var ok:bool=w.buildings.has(key) and not h.is_empty() and h.collider==w.body and absf(h.position.y-float(loc[2]))<.021
        check("wall_mesh_and_physical_roof:"+key,ok)
        if ok:roof_count+=1
    var court:=ray(Vector3(-225.,26.,510.),Vector3(-225.,-.4,510.))
    check("garden_void",not court.is_empty() and absf(court.position.y)<.016)
    check("soft_turf_hard_lane",not w.hard_surface(Vector3(-180.,0.,236.)) and w.hard_surface(Vector3(-220.,0.,229.)))
    check("true_west_mask",w.crown_field.get_width()==w.ambient_field.get_width() and w.surface_mask.size()==w.samples.x*w.samples.y)
    check("map_roads_curves",w.manifest.roads.size()==10 and w.manifest.track_edge.size()>14)
    check("attribution_and_widgets",scene.guide.west.halls.size()==5 and scene.guide.WEST_NOTES.size()==4 and scene.guide.ESSAYS.size()==4)
    for mark:MeshInstance3D in w.text_nodes:
        var content:=mark.mesh as TextMesh
        var valid:=content.get_aabb().size.y>.134 and content.get_aabb().size.z>.011
        for symbol in content.text:
            if not content.font.has_char(symbol.unicode_at(0)):valid=false
        check("type_and_depth:"+content.text,valid)
    check("closed_entries_count",w.manifest.entries.size()==2)
    check("lamp_count",w.south_lamps.size()==22)
    for key:String in ["glass","rain","rubber","stripe","turf","net","grass","asphalt"]:
        check("surface_material:"+key,w.style_cache.has(key) and scene.lighting.materials.has("west/"+key))
    check("shared_reflected_sky",w.style_cache.rain.get_shader_parameter("sky_image")==scene.lighting.sky_texture and w.style_cache.glass.get_shader_parameter("sky_image")==scene.lighting.sky_texture)
    var s:Shader=w.style_cache.rain.shader
    var names:=s.get_shader_uniform_list().map(func(entry):return entry.name)
    for key:String in ["sky_image","crown_field","ambient_field","cinematic","dusk","night","sun_direction","anchor","foot_axis","finish","metric_size"]:
        check("language_frontend:"+key,names.has(key))
    var net_shader:Shader=w.style_cache.net.shader
    net_shader.get_shader_uniform_list()
    check("analytic_net_active",net_shader.resource_path=="res://yujiatou_west/net.gdshader")
    await press(KEY_TAB)
    check("west_map_open",scene.guide.visible and scene.guide.reading==-1 and scene.guide.anchor.x< -111.6)
    await press(KEY_TAB)
    check("west_map_closed",not scene.guide.visible)
    for i in scene.SHOTS.size():
        await press(KEY_P)
        var shot:Array=scene.SHOTS[i]
        check("postcard:"+str(i+1),scene.view_index==i+1 and scene.look.current and not player.control_enabled and scene.look.is_position_in_frustum(shot[1]))
        if i<6:
            var d:float=shot[0].distance_to(shot[1])
            var hit:=ray(shot[0],shot[0].lerp(shot[1],.72))
            check("postcard_collision_ray:"+str(i+1),hit.is_empty() or shot[0].distance_to(hit.position)>d*.64)
    await press(KEY_P)
    check("normal_walk_after_views",scene.view_index==0 and player.camera.current and player.control_enabled)
    for period in [2,0,1]:
        await press(KEY_T)
        await frames(143)
        var actual_n:float=scene.lighting.night
        var actual_d:float=scene.lighting.dusk
        var intended_d:=0. if period==0 else 1.
        var intended_n:=1. if period==2 else 0.
        var light:OmniLight3D=w.south_lamps.front()
        lights.append({"period":period,"night":actual_n,"dusk":actual_d,"lamp":light.light_energy,"visible":light.visible})
        check("time_cycle:"+str(period),scene.lighting.period==period and is_equal_approx(actual_d,intended_d) and is_equal_approx(actual_n,intended_n))
        check("day_lamp_off:"+str(period),light.visible==(period!=0) and (light.light_energy<.001 if period==0 else light.light_energy>1.2))
        for key:String in ["glass","rain","rubber","turf","stripe","satin","light"]:
            var mat:ShaderMaterial=w.style_cache[key]
            var sun:Vector3=mat.get_shader_parameter("sun_direction")
            check("sync:"+key+str(period),sun.is_equal_approx(scene.sunlight.global_basis.z.normalized()) and is_equal_approx(mat.get_shader_parameter("dusk"),actual_d) and is_equal_approx(mat.get_shader_parameter("night"),actual_n))
    await press(KEY_F7)
    check("ungraded",not scene.lighting.warm_grade and not scene.lighting.cinematic and not w.style_cache.glass.get_shader_parameter("cinematic") and not scene.north.style_cache.lake.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction==null)
    await press(KEY_F7)
    check("restore_V5",scene.lighting.warm_grade and scene.lighting.cinematic and w.style_cache.glass.get_shader_parameter("cinematic") and scene.north.style_cache.lake.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction!=null)
    check("standing_after_UI",player.position.distance_to(Vector3(scene.START_WEST.x,0.,scene.START_WEST.z))<.041)

func contact(uid:String,entry:Dictionary,label:String)->bool:
    var p:Array=entry.portal
    var stop:Array=entry.stop
    var normal:=Vector2(entry.normal[0],entry.normal[1])
    var want:=Vector2(p[0],p[1])
    var from:=Vector2(stop[0],stop[1])
    if not await walk(label+"_approach",from.x,from.y,.0,false):return false
    var prior:=wall_contacts
    face(want-normal*2.)
    Input.action_press("go_up")
    await frames(122)
    Input.action_release("go_up")
    await frames(13)
    var near:=Vector2(player.position.x,player.position.z)
    var gap:=normal.dot(near-want)
    var count:=wall_contacts-prior
    var ok:bool=player.is_on_floor() and count>=12 and gap>.137 and gap<.53
    check("capsule_block:"+label,ok)
    face(from)
    await frames(15)
    var cam:Vector3=player.camera.global_position
    var outside:=normal.dot(Vector2(cam.x,cam.z)-want)
    var probe:=PhysicsShapeQueryParameters3D.new()
    var ball:=SphereShape3D.new()
    ball.radius=.043
    probe.shape=ball
    probe.transform=Transform3D(Basis.IDENTITY,cam)
    probe.collision_mask=1
    var clear:bool=scene.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()
    check("camera_not_in_geometry:"+label,clear)
    if uid=="guard":
        # A .964 m railing is BELOW the camera: it should see over it until the stepped rows stop the arm.
        # Check the real sensor against the risers behind the rail, not a tall-door target.
        var top:=ray(cam+Vector3(.0,.13,.0),cam-Vector3(.0,3.,.0))
        var axis:Vector3=player.camera.global_basis.z
        var behind:=ray(cam,cam+axis*1.29)
        check("guard_camera_above_low_rail",cam.y>1.01 and outside<-.34 and player.arm>1. and player.arm<player.radius-.22)
        check("guard_camera_clear_of_risers",not top.is_empty() and cam.y-top.position.y>.14)
        check("guard_camera_blocker_beyond_sensor",not behind.is_empty() and cam.distance_to(behind.position)>.081)
    else:
        check("camera_sweep:"+label,player.arm<.642 and outside>.061)
    contacts.append({"test":label,"target":uid,"wall_ticks":count,"measured_gap_m":gap,"arm_m":player.arm,"camera_side_m":outside,"x":near.x,"z":near.y})
    print("WEST_CONTACT ",JSON.stringify(contacts.back()))
    return await walk(label+"_return",from.x,from.y,.0,false)

func stand_pair(first:String,second:String,read:bool)->bool:
    var label:="steps_"+first+"_to_"+second
    var w=scene.west
    var up:Array=w.manifest.stair_pts[first]
    var down:Array=w.manifest.stair_pts[second]
    for j in up.size():
        var q:Array=up[j]
        if not await walk(label+"_rise_"+str(j),q[0],q[1],q[2],false):return false
    step_heights.append(player.position.y)
    check(label+"_upper_rail",not ray(player.position+Vector3(0,.61,0),player.position+Vector3(-2.5,.61,0)).is_empty())
    if read:await read_note(5)
    for j in range(down.size()-1,-1,-1):
        var q:Array=down[j]
        if not await walk(label+"_down_"+str(j),q[0],q[1],q[2],false):return false
    return true

func physical_key()->void:
    face(Vector2(-200.,94.52))
    var before:Vector3=player.position
    var k:=InputEventKey.new()
    k.device=17
    k.physical_keycode=KEY_W
    k.pressed=true
    Input.parse_input_event(k)
    await frames(37)
    k=k.duplicate()
    k.pressed=false
    Input.parse_input_event(k)
    await frames(14)
    key_distance=before.distance_to(player.position)
    check("keyboard_W_drives_original_capsule",key_distance>.41 and player.is_on_floor())

func route_west()->bool:
    await physical_key()
    if not await track_path([["cross_gym",-204.861,94.21],["gym_apron",-204.89,83.5]]):return false
    await read_note(4)
    if not await contact("w158671326",scene.west.manifest.entries.w158671326,"gym"):return false
    if not await track_path([["gym_depart",-204.9,93.81],["ball_stop_gap",-211.32,94.043],["active_courts",-211.42,123.11],
        ["court_edge",-211.34,142.22],["red_north",-181.461,151.405],["first_grass",-180.835,192.343],["midfield",-180.704,235.882],["touchline",-216.1,217.396]]):return false
    if not await stand_pair("17.65","39.68",true):return false
    var g:Array=scene.west.manifest.guard
    var rail:={"portal":[g[0],g[1]],"normal":[.999739,.022816],"stop":[g[0]+2.751,g[1]+.0628]}
    if not await contact("guard",rail,"stand_guard"):return false
    if not await track_path([["booth_side",-226.492,234.6],["south_race",-226.587,254.61]]):return false
    if not await stand_pair("-17.65","-39.68",false):return false
    if not await track_path([["curve_exit",-226.347,301.617],["outer_exit",-232.42,307.193],["traffic_four",-254.351,305.593],
        ["four_south",-255.709,358.332],["shade_walk",-256.981,415.281],["court_approach",-232.76,416.699],
        ["court_garden",-232.66,393.04]]):return false
    await read_note(6)
    if not await track_path([["garden_exit",-232.514,416.77],["east_arcade",-201.64,416.816],["unnamed_long",-201.937,450.51],
        ["unnamed_narrow",-202.318,482.839],["hall_turn",-202.654,516.311]]):return false
    if not await contact("w158684084",scene.west.manifest.entries.w158684084,"activity"):return false
    await read_note(7)
    if not await track_path([["hall_leave",-202.679,516.307],["last_south_turn",-202.95,547.35],["west_meets_south",-147.82,548.76],
        ["old_traffic_1",-102.581,550.373],["old_south_1",-102.754,478.05],["old_south_2",-101.862,392.483],
        ["xuezi",-15.1124,394.0486],["library_north",-6.9016,394.1968],["library_turn",-7.2028,427.7237],
        ["library_plaza",4.89,443.78],["library_return",-7.2028,427.7237],["library_back",-6.9016,394.1968],
        ["avenue_north",-15.1124,394.0486],["traffic_2_s",-12.4447,331.885],["traffic_2_m",-11.5528,276.1543],
        ["traffic_2_n",-10.3324,216.7467],["south_join",-10.121,124.22],["main_join",-10.081,105.31],
        ["garden_return",-8.11,49.53],["main_plaza",.0,48.33]]):return false
    if not await track_path(BACK):return false
    await read_note(0)
    var rest:Array=[]
    for i in range(BACK.size()-2,0,-1):rest.append(["return_"+str(BACK[i][0]),BACK[i][1],BACK[i][2]])
    if not await track_path(rest):return false
    if not await track_path([["main_north_exit",-97.99,21.034],["old_boundary",-115.12,20.617],["gym_back",-150.456,19.8],
        ["gym_side",-149.371,46.114],["south_lane",-148.389,95.784],["home_base",-183.96,94.72]]):return false
    return true

func run(level_:Node3D)->void:
    scene=level_
    player=scene.player
    await frames(38)
    await validate_scene()
    last=player.position
    tracking=true
    var ok:=await route_west()
    tracking=false
    check("continuous_roundtrip",ok and distance_m>1800. and west_metres>595.)
    check("west_and_lake_essays",zone_notes==[4,5,6,7,0])
    check("two_balconies",step_heights.size()==2 and feet_max>3.59 and feet_max<3.89)
    check("both_closed_doors_and_guard",contacts.size()==3)
    check("no_fall_or_reset",falls==0 and scene.reset_count==0 and not failed_on_route)
    check("no_teleport",peak_tick_m<.16 and feet_min>-.038 and max_vertical<.185)
    check("all_feet_grounded",airborne_ticks==0)
    check("hard_and_soft_steps",scene.hard_steps>140 and scene.soft_steps>20)
    check("closed_ends_at_spawn",player.position.distance_to(Vector3(scene.START_WEST.x,0.,scene.START_WEST.z))<.419)
    check("unique_test_keys",outcome_names.size()==checks.size())
    var result={"schema":"whut.yt.west.route/0.4","ok":failures.is_empty(),"checks":checks.size(),"passed":checks.size()-failures.size(),"failures":failures,"assertions":outcome_names,
        "waypoints":stops,"n":stops.size(),"sample_ticks":24,"trace_xzy":spine,"distance_m":snappedf(distance_m,.001),"west_m":snappedf(west_metres,.001),
        "notes":zone_notes,"contacts":contacts,"w_key_m":key_distance,"landings":step_heights,"lights":lights,"ticks":ticks,"falls":falls,"resets":scene.reset_count,
        "max_tick_m":peak_tick_m,"max_vertical_m":max_vertical,"min_y":feet_min,"max_y":feet_max,"roof_probes":roof_count,"wall_ticks":wall_contacts,"air_ticks":airborne_ticks,
        "hard_steps":scene.hard_steps,"soft_steps":scene.soft_steps,"engine":Engine.get_version_info()["string"],"renderer":DisplayServer.get_name(),
        "physics_rate":Engine.physics_ticks_per_second,"solver":ProjectSettings.get_setting("physics/3d/physics_engine"),"graphics_verified":false}
    print("WEST_RESULT ",JSON.stringify(result))
    get_tree().quit(0 if failures.is_empty() else 1)
