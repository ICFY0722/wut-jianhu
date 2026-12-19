extends "res://yujiatou_south/route.gd"
## Input-only continuous loop. Reuses South's tested ramp profiles/bridge points.
## No position writes, no automatic respawn, no teleport shortcuts, no disabled collision.
const LOTUS:=[
 ["west_of_terrace",165.,-168.],["lakeside_fork",149.3,-158.6],
 ["lotus_long_bank",115.,-133.37],["lotus_bluff",70.54,-100.43],
 ["twin_inlets",39.96,-92.77],["garden_bench",14.3,-93.5],
 ["lake_lane",-5.74,-92.8],["west_pond",-5.48,-176.75],
 ["garden_turn",8.76,-181.72],["grove",20.35,-185.56],["west_lookout",30.5,-188.08],
 ["grove_return",20.35,-185.56],["lane_fork",8.76,-181.72],["lane_back",-5.48,-176.75],
 ["water_road_junction",-5.99,-60.72],["main_east",86.664,-60.407],
 ["lotus_return_fork",132.62,-60.29],["eastern_faculties",165.69,-58.78],
 ["science_frontage",164.75,-19.98],["school_turn",181.85,-21.19],["school_terrace",200.31,-23.35],
 ["return_school",181.85,-21.19],["side_road",164.75,-19.98],["youth_park_east",164.14,22.51],
 ["east_grove",162.3,49.25],["grove_bend",161.5,76.62],["grove_corner",156.45,89.],
 ["east_walk",155.49,97.],["pier_lab_end",155.04,110.1],["seam_bend",153.82,120.83],
 ["seam_passing",153.67,135.35],["service_walk",151.64,139.34],["third_road_turn",83.,139.4],
 ["third_road_south",81.436,179.797],["guide_road_sign",82.34,216.99]]
const PORT:=[
 ["guide_west",122.44,217.14],["guide_pool",161.409,216.347],["tank_north_front",214.431,215.122],
 ["shipbuilding_corner",293.924,213.2],["eastern_turn",334.4218,212.338],
 ["haihong_walk",334.041,262.56],["pond_east",328.4,264.2],["pond_deck",324.28,266.2]]
const POOL:=[
 ["pond_corner",324.28,266.2],["pond_east_walk",323.91,284.8],["pond_haihong",324.,310.34],
 ["pond_corner_south",319.41,313.12],["haihong_north_face",287.,314.],
 ["haihong_end",263.,314.65],["west_bank_turn",237.85,315.],
 ["pond_west",233.5,310.23],["pool_corner",234.76,282.67],
 ["pool_link",233.38,278.92],["ship_arts",228.34,279.18],["pool_alley",193.81,279.16],
 ["return_port",160.96,279.],["south_port",160.151,335.222],["south_port_east",222.85,338.67],
 ["haihong_road",289.65,342.79],["six_and_seven",333.42,345.525],["haihong_back",222.85,338.67],
 ["south_port_back",160.151,335.222],["south_third",78.11,332.70],["return_second",-12.4447,331.885]]
const BACK:=[
 ["main_south", -8.11,49.53],["youth_park_north",-9.68,20.623],["main_entrance",0.,20.77],
 ["main_to_east",60.2,21.86],["third_north",84.865,22.302],["east_water_road",86.664,-60.407],
 ["lotus_southbound",132.61,-60.33],["lotus_bend",133.,-79.],["upper_garden",135.87,-92.99],
 ["garden_north",147.1,-113.55],["garden_corner",154.68,-127.4],
 ["lake_turn",157.14,-142.45],["lotus_meet",149.3,-158.6],["lake_west",165.,-168.],
 ["shore_home",174.78,-173.88]]
var roof_count:=0
var zone_notes:Array=[]
var contact_east:=0
var bank_x:=.0
var bridge_peak:=0.
var north_distance:=.0
var notes_delta:=0

func track_path(path:Array)->bool:
    for point:Array in path:
        if not await walk(point[0],point[1],point[2]):
            failed_on_route=true
            return false
    return true

func read_note(index:int)->void:
    check("note_radius_"+str(index),scene.current_note()==index)
    await press(KEY_E)
    check("open_note_"+str(index),scene.guide.visible and scene.guide.reading==index)
    if scene.guide.visible and scene.guide.reading==index:zone_notes.append(index)
    await press(KEY_E)
    check("close_note_"+str(index),not scene.guide.visible)

func validate_scene()->void:
    check("intact_explorer",player.get_script().resource_path=="res://scripts/explorer.gd" and player.is_on_floor())
    check("source_lanes_joined",scene.campus.matched_limits==2 and scene.south.matched_limits==1 and scene.south.released_seam)
    check("old_heritage_loaded",scene.campus.buildings.size()==13 and scene.campus.text_nodes.size()==8)
    check("old_maritime_loaded",scene.south.buildings.size()==14 and scene.south.buildings.has("pedestrian_bridge"))
    check("west_limit_kept",not ray(Vector3(-107,1,51),Vector3(-116,1,51),2).is_empty())
    check("new_limit_kept",not ray(Vector3(110,1,251),Vector3(455,1,251),2).is_empty())
    for uv:Array in [[-5.77,-105.43],[-5.77,-105.57],[164.,135.46],[164.,135.54],[110.03,216.6],[110.16,216.6],[206.94,-20.8],[207.06,-20.8]]:
        var h:=ray(Vector3(uv[0],.87,uv[1]),Vector3(uv[0],-.88,uv[1]))
        check("seam_found:"+str(uv),not h.is_empty() and absf(h.position.y)<.011)
    var n=scene.north
    # get_shader_uniform_list passes through Godot's language front end on the dummy renderer too.
    var names={"water":["cinematic","mirror","sky_image","active","test_pond","dusk","night","sun_direction"],
               "petal":["dusk","night","sun_direction"],
               "shore_coat":["cinematic","sky_image","ambient_field","metric_offset","metric_size","dusk","night","sun_direction","warm_grade","finish"]}
    for name_ in names:
        var shader:Shader=load("res://yujiatou_north/"+name_+".gdshader")
        var uniforms:=shader.get_shader_uniform_list().map(func(rec):return rec.name)
        var matches:bool=names[name_].all(func(k):return uniforms.has(k))
        check("language_front_end:"+name_,matches)
    for key:String in n.manifest.probe_roofs:
        var pos:Array=n.manifest.probe_roofs[key]
        var h:=ray(Vector3(pos[0],99.,pos[1]),Vector3(pos[0],.72,pos[1]))
        var ok:bool=n.buildings.has(key) and not h.is_empty() and h.collider==n.body and absf(h.position.y-float(pos[2]))<.052
        check("shell_solid:"+key,ok)
        if ok:roof_count+=1
    check("all_new_shells_have_roofs",roof_count==32)
    check("flora_tiles",n.flora_count>500 and n.bloom_cells>8)
    check("paired_water_materials",n.water_materials.size()==2 and n.style_cache.has("lake") and n.style_cache.has("pond"))
    check("correct_glass_rig",n.style_cache.glass.get_shader_parameter("sky_image")==scene.lighting.sky_texture)
    for key:String in ["w55211814_water","w158671256_water","w158666499_water"]:
        var layer_ok:=true
        var meshes:Array=n.buildings[key].find_children("*","MeshInstance3D",true,false)
        if n.buildings[key] is MeshInstance3D:meshes.append(n.buildings[key])
        for m:MeshInstance3D in meshes:
            if m.layers!=2:layer_ok=false
        check("mirror_excludes_self:"+key,not meshes.is_empty() and layer_ok)
    var t:=Transform3D(Basis.from_euler(Vector3(.185,.71,.031)),Vector3(164.,1.827,-112.5))
    var reflected:Transform3D=scene.mirror.reflected_view(t)
    check("optical_plane",absf(reflected.origin.y+t.origin.y-.018)<.0001)
    check("optical_involution",scene.mirror.reflected_view(reflected).is_equal_approx(t))
    check("bank_reflection_in_range",scene.mirror.want_mirror(scene.START_SHORE,Vector3(-1.,0.,.35)))
    check("pond_reflection_in_range",scene.mirror.want_mirror(Vector3(324.,3.,265.),Vector3(-1.,0.,.0)))
    check("south_reflection_disabled",not scene.mirror.want_mirror(Vector3(0.,3.,661.),Vector3(-1.,0.,.0)))
    if DisplayServer.get_name()=="headless":check("no_dummy_reflection_claim",scene.mirror.buffer==null and not scene.mirror.mirror_active)
    var missing:=""
    for group in [n,scene.south]:
        for node:MeshInstance3D in group.text_nodes:
            var glyph:=node.mesh as TextMesh
            for c in glyph.text:
                if not glyph.font.has_char(c.unicode_at(0)):missing+=c
    check("all_signs_have_glyphs:"+missing,missing.is_empty())
    await read_note(0)
    await press(KEY_TAB)
    check("map_open",scene.guide.visible and scene.guide.reading<0 and not scene.guide.south)
    await press(KEY_TAB)
    check("map_closed",not scene.guide.visible)
    for i in scene.SHOTS.size():
        await press(KEY_P)
        check("postcard:"+str(i+1),scene.view_index==i+1 and scene.look.current and not player.control_enabled)
        if i==10:
            var cam:Camera3D=scene.look
            var cp:=cam.global_transform.affine_inverse()*Vector3(19.787,23.233,674.672)
            var v:=.5+.5*(cp.y/cp.z)/tan(deg_to_rad(cam.fov*.5))
            check("dome_crown_inside_portrait_height",cp.z<0. and v>.077 and v<.212)
    await press(KEY_P)
    check("end_postcards",scene.view_index==0 and player.camera.current and player.control_enabled)
    for i in [2,0,1]:
        await press(KEY_T)
        await frames(141)
        var expected_night:=1. if i==2 else .0
        var expected_dusk:=.0 if i==0 else 1.
        check("time_"+str(i),scene.lighting.period==i and is_equal_approx(scene.lighting.night,expected_night))
        for key:String in ["lake","pond","petal","glass"]:
            var mat:ShaderMaterial=n.style_cache[key]
            var dir:Vector3=mat.get_shader_parameter("sun_direction")
            check("time_and_sun:"+key+str(i),is_equal_approx(float(mat.get_shader_parameter("night")),expected_night) and is_equal_approx(float(mat.get_shader_parameter("dusk")),expected_dusk) and dir.is_equal_approx(scene.sunlight.global_basis.z.normalized()))
    await press(KEY_F7)
    check("classic_no_grade",not scene.lighting.warm_grade and not scene.lighting.cinematic and not n.style_cache.lake.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction==null)
    await press(KEY_F7)
    check("film_grade_restored",scene.lighting.warm_grade and scene.lighting.cinematic and n.style_cache.lake.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction!=null)
    var before:=Vector3(scene.START_SHORE.x,player.position.y,scene.START_SHORE.z)
    check("no_view_teleport",before.distance_to(player.position)<.04)

func bridge_round_trip()->bool:
    var ok:=await walk_list(ROUTE_PRE.slice(9))
    if ok:ok=await ramp("east_ramp_ascend",EAST_NORTH)
    if ok:
        ok=await walk_list([["bridge_north_walk",-14.852,573.31,DECK,true],["bridge_over_arterial",-5.995,590.,DECK,true],["bridge_south_walk",12.0214,623.9376,DECK,true]])
        bridge_peak=player.position.y
        check("deck_crossed",player.is_on_floor() and absf(bridge_peak-DECK)<.083)
    if ok:ok=await ramp("south_ramp_descend",SOUTH_RAMP,true)
    if ok:ok=await walk_list(SOUTH_EDGE.slice(0,3))
    if ok:
        first_arrival_m=distance_m
        await read_note(3)
        await press(KEY_TAB)
        check("map_auto_south",scene.guide.visible and scene.guide.south)
        await press(KEY_TAB)
        ok=await walk_list(SOUTH_EDGE.slice(3))
    if ok:ok=await walk_list([["maritime_return_1",29.76,746.36,0.,false],["maritime_return_2",17.8113,723.6235,0.,true],
        ["dome_return",1.613,693.49,0.,true],["back_to_service_lane",-8.6556,674.3286,0.,true],
        ["ramp_return_base",-21.1036,651.1574,0.,true]])
    if ok:ok=await ramp("south_ramp_return",SOUTH_RAMP,true,true)
    if ok:ok=await walk_list([["bridge_return_mid",-5.995,590.,DECK,true],["bridge_return_north",-24.0947,555.9053,DECK,false]])
    if ok:ok=await ramp("west_ramp_return",WEST_NORTH,false,true)
    if ok:
        ok=await walk_list([["library_west_exit",-71.5866,568.528,0.,false],
            ["traffic_1_west_turn",-98.9438,570.5107,0.,true],["traffic_1_ramp_fork",-103.1993,570.526,0.,false],
            ["traffic_1_south",-102.5809,550.3727,0.,true],["traffic_1_library",-102.7531,478.0478,0.,true],
            ["traffic_1_xuezi",-101.8616,392.4828,0.,true],["xuezi_return",-15.1124,394.0486,0.,true],
            ["traffic_2_back_1",-12.4447,331.885,0.,true],["traffic_2_back_2",-11.5528,276.1543,0.,true],
            ["traffic_2_back_3",-10.3324,216.7467,0.,true],["south_geom_return",-10.121,124.22,0.,true],
            ["legacy_limit_return",-10.081,105.31,0.,true],["heritage_yard_return",-8.11,49.53,0.,true],
            ["heritage_spawn_return",0.,48.33,0.,false]])
    return ok

func run(level_:Node3D)->void:
    scene=level_
    player=scene.player
    await frames(38)
    await validate_scene()
    last=player.position
    tracking=true
    face(Vector2(165.,-168.))
    var old:Vector3=player.position
    var key:=InputEventKey.new()
    key.device=17
    key.physical_keycode=KEY_W
    key.pressed=true
    Input.parse_input_event(key)
    await frames(37)
    key=key.duplicate()
    key.pressed=false
    Input.parse_input_event(key)
    await frames(11)
    check("physical_W_event",old.distance_to(player.position)>.36)
    var ok:=await track_path(LOTUS)
    if ok:
        await read_note(1)
        ok=await track_path(PORT)
    if ok:
        await read_note(2)
        var old_walls:=wall_contacts
        face(Vector2(305.,266.2))
        Input.action_press("go_up")
        Input.action_press("sprint")
        await frames(105)
        Input.action_release("go_up")
        Input.action_release("sprint")
        await frames(15)
        contact_east=wall_contacts-old_walls
        bank_x=player.position.x
        check("actual_capsule_blocked_at_pool",contact_east>0 and bank_x>317.56 and bank_x<318.24 and player.is_on_floor())
        ok=await track_path(POOL)
    if ok:
        north_distance=distance_m
        ok=await bridge_round_trip()
    if ok:ok=await track_path(BACK)
    tracking=false
    check("whole_continuous_route",ok and distance_m>2500.)
    check("notes_all_four",zone_notes==[0,1,2,3])
    check("no_falls",falls==0)
    check("no_respawn",scene.reset_count==0 and not failed_on_route)
    check("no_teleport",peak_tick_m<.16 and feet_min>-.03 and feet_max<6.15)
    check("footsteps_both",scene.hard_steps>140 and scene.soft_steps>0)
    check("arrived_back_at_new_spawn",player.position.distance_to(Vector3(174.78,.0,-173.88))<.4)
    var payload={"schema":"yt_waterline_qa_v030","ok":failures.is_empty(),"passed":checks.size()-failures.size(),
        "check_count":checks.size(),"check_names":checks,"failed":failures,"points_total":stops.size(),"points":stops,
        "distance_m":snappedf(distance_m,.001),"shore_to_south_junction_m":snappedf(north_distance,.001),
        "to_stone_m":snappedf(first_arrival_m,.001),"sole_min_y":snappedf(feet_min,.001),"sole_max_y":snappedf(feet_max,.001),
        "peak_tick_m":snappedf(peak_tick_m,.001),"hard_steps":scene.hard_steps,"soft_steps":scene.soft_steps,
        "falls":falls,"ticks":ticks,"reset_count":scene.reset_count,"wall_contacts":wall_contacts,"pool_wall_ticks":contact_east,
        "pool_stop_x":snappedf(bank_x,.001),"roofs_solid":roof_count,"fieldnotes":zone_notes,"renderer":DisplayServer.get_name(),
        "physics_rate":Engine.physics_ticks_per_second,"solver":ProjectSettings.get_setting("physics/3d/physics_engine"),
        "godot":Engine.get_version_info()["string"],"graphics_verified":false}
    print("YT_NORTH_RESULT "+JSON.stringify(payload))
    get_tree().quit(0 if failures.is_empty() else 1)
