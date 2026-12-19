extends "res://yujiatou/route.gd"
## Playtest sends ordinary go_up/sprint and physical key events to the original Explorer.
## Camera heading can change; no position/velocity writes, no noclip, no respawn mid-route.
const ROUTE_PRE:=[
 ["heritage_yard",-8.11,49.53,0.,false],
 ["south_traffic_2",-9.952,79.96,0.,true],
 ["youth_garden_south_turn",-10.0385,99.614,0.,true],
 ["old_to_new_limit",-10.064,112.04,0.,false],
 ["mesh_and_collider_seam",-10.138,137.05,0.,true],
 ["traffic_2_north",-10.234,171.33,0.,true],
 ["dorm_junction_1",-10.3324,216.7467,0.,true],
 ["dorm_junction_2",-11.5528,276.1543,0.,true],
 ["dorm_junction_3",-12.4447,331.885,0.,true],
 ["xuezi_road",-15.1124,394.0486,0.,true],
 ["library_north_corner",-6.9016,394.1968,0.,false],
 ["library_round_path",-7.2028,427.7237,0.,true],
 ["library_plaza",4.89,443.78,0.,true],
 ["library_plaza_south",10.2988,459.479,0.,true],
 ["library_east_begin",38.3693,461.794,0.,true],
 ["library_east_end",36.9726,505.1191,0.,true],
 ["library_east_fork",35.5382,510.3534,0.,false],
 ["campus_traffic_3_turn",3.5994,526.8656,0.,true],
 ["north_ramp_start",-6.3089,531.9912,0.,false]]
const EAST_NORTH:=[[-6.3089,531.9912],[-9.5288,533.7113],[-13.9127,535.9841],[-18.2076,538.4551],
    [-22.2037,542.1938],[-23.8895,546.8144],[-24.6778,550.8411],[-24.0947,555.9053]]
const SOUTH_RAMP:=[[12.0214,623.9376],[13.538,633.8734],[-21.1036,651.1574]]
const WEST_NORTH:=[[-58.6853,561.1404],[-49.6854,555.906],[-41.2271,550.994],[-38.203,550.2752],
    [-35.2295,549.8168],[-31.993,550.7098],[-29.6164,551.9546],[-27.3401,553.7109],[-24.0947,555.9053]]
const SOUTH_EDGE:=[
 ["south_green_turn",-8.6556,674.3286,0.,true],
 ["planetarium_road",1.613,693.49,0.,true],
 ["culture_stone",10.55,689.81,0.,false],
 ["planetarium_facade_external",17.36,701.39,.0,false],
 ["south_exit_front",17.8113,723.6235,0.,true],
 ["visible_maritime_building",29.76,746.36,0.,true],
 ["maritime_forecourt",34.183,752.37,0.,false]]
const DECK:=5.821
var failed_on_route:=false
var heights:Array[float]=[]
var first_arrival_m:=.0
var return_m:=.0
var ordinary_soft_delta:=0

func walk_list(l:Array)->bool:
    for p:Array in l:
        if not await walk(p[0],p[1],p[2],p[3],p[4]):
            failed_on_route=true
            return false
    return true

func ramp(name_:String,p:Array,reverse_grading:bool=false,reverse_path:bool=false)->bool:
    var length:=.0
    var runs:Array[float]=[.0]
    for i in range(1,p.size()):
        length+=Vector2(p[i-1][0],p[i-1][1]).distance_to(Vector2(p[i][0],p[i][1]))
        runs.append(length)
    var ids:=range(1,p.size()) if not reverse_path else range(p.size()-2,-1,-1)
    for i:int in ids:
        var d:float=runs[i] if not reverse_grading else length-runs[i]
        var incline_length:float=length-(4.45 if reverse_grading else 8.6)
        var h:float=(d-1.)/(incline_length-2.)
        if d>=incline_length:h=1.
        elif d<2.:h=d*d/(4.*(incline_length-2.))
        elif d>incline_length-2.:h=1.-pow(incline_length-d,2.)/(4.*(incline_length-2.))
        if not await walk(name_+"_"+str(i),p[i][0],p[i][1],DECK*h,false):
            failed_on_route=true
            return false
    return true

func check_scene() -> void:
    var south=scene.south
    check("sole_legacy_limit_freed",south.released_seam)
    var old_live:=0
    for shape:CollisionShape3D in scene.campus.barriers.get_children():
        if not shape.disabled:old_live+=1
    check("keep_three_old_barriers",old_live==3 and scene.campus.barriers.get_child_count()==4)
    check("legacy_nodes_preserved",scene.campus.buildings.size()==13 and scene.campus.text_nodes.size()==8)
    check("original_explorer",player.get_script().resource_path=="res://scripts/explorer.gd" and player.is_on_floor())
    check("south_static_shells",south.buildings.size()==14 and not south.buildings.has("w158669493"))
    for key in ["w1216414494","w158654391","w158662297","pedestrian_bridge","arterial_viaduct"]:
        check("model:"+key,south.buildings.has(key))
    var stone:Vector3=Vector3(13.35,1.26,689.11)
    var local_text:=""
    for glyph:MeshInstance3D in south.text_nodes:
        if glyph.position.distance_to(stone)<1.09:local_text+=glyph.mesh.text
    check("stone_named",local_text.begins_with("天象館"))
    for z:float in [113.,135.39,135.57,145.]:
        var hit:=ray(Vector3(-10.09,1.2,z),Vector3(-10.09,-1.2,z))
        check("continuous_terrain_z"+str(z),not hit.is_empty() and absf(hit.position.y)<.013)
    var stack:=Vector3(-5.995,5.824,590.)
    var deck:=ray(stack+Vector3(0,2.03,0),stack-Vector3(0,1.42,0))
    var road:=ray(stack-Vector3(0,.94,0),stack-Vector3(0,7.,0))
    check("deck_distinct_from_ground",not deck.is_empty() and not road.is_empty() and absf(deck.position.y-DECK)<.012 and absf(road.position.y)<.012)
    var highway:=ray(Vector3(-12.09657,15.2,578.506338),Vector3(-12.09657,8.5,578.506338))
    var central:=ray(Vector3(-12.09657,7.77,578.506338),Vector3(-12.09657,3.87,578.506338))
    check("three_vertical_layers",not highway.is_empty() and not central.is_empty() and absf(highway.position.y-13.55)<.012 and absf(central.position.y-DECK)<.012)
    check("nontraversable_arterial_fence",not ray(Vector3(-12.09657,1.,549.48),Vector3(-12.09657,1.,589.6),2).is_empty())
    await press(KEY_TAB)
    check("route_diagram_key",scene.guide.visible and not scene.guide.marker_reading)
    await press(KEY_TAB)
    check("route_diagram_reversible",not scene.guide.visible)
    for i in range(7):
        await press(KEY_P)
        check("postcard_"+str(i+1),scene.view_index==i+1 and scene.look.current and not player.control_enabled)
    await press(KEY_P)
    check("normal_walking_after_postcards",scene.view_index==0 and player.camera.current and player.control_enabled)
    await press(KEY_F7)
    check("grade_disable",not scene.lighting.warm_grade)
    await press(KEY_F7)
    check("grade_restore",scene.lighting.warm_grade)

func run(level_:Node3D) -> void:
    scene=level_
    player=scene.player
    await frames(38)
    await check_scene()
    last=player.position
    tracking=true
    # A real key event is parsed in addition to action presses, no driver-only fake movement.
    face(Vector2(-8.11,49.53))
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
    await frames(9)
    check("physical_w_reaches_player",old.distance_to(player.position)>.36)
    var ok:=await walk_list(ROUTE_PRE)
    if ok:ok=await ramp("east_ramp_ascend",EAST_NORTH)
    if ok:
        ok=await walk_list([["bridge_north_walk",-14.852,573.31,DECK,true],["bridge_over_arterial",-5.995,590.,DECK,true],["bridge_south_walk",12.0214,623.9376,DECK,true]])
        if ok:check("bridge_elevated_grounded",player.is_on_floor() and player.position.y>5.795 and player.position.y<5.865)
    if ok:ok=await ramp("south_ramp_descend",SOUTH_RAMP,true)
    if ok:ok=await walk_list(SOUTH_EDGE.slice(0,3))
    if ok:
        first_arrival_m=distance_m
        check("arrived_at_culture_stone",scene.marker_near())
        await press(KEY_E)
        check("stone_fieldnote_open",scene.guide.visible and scene.guide.marker_reading)
        await press(KEY_E)
        check("stone_fieldnote_close",not scene.guide.visible)
        var front:=Vector3(14.455,1.8,689.11)
        var ray_hit:=ray(front+Vector3(-4.8,0,0),front+Vector3(11.1,0,0))
        check("planetarium_exterior_solid",not ray_hit.is_empty() and ray_hit.collider==scene.south.body)
    if ok:ok=await walk_list(SOUTH_EDGE.slice(3))
    if ok:
        var soft_before:int=scene.soft_steps
        ok=await walk_list([["maritime_return_1",29.76,746.36,0.,false],["maritime_return_2",17.8113,723.6235,0.,true],
            ["dome_return",1.613,693.49,0.,true],["back_to_service_lane",-8.6556,674.3286,0.,true],
            ["ramp_return_base",-21.1036,651.1574,0.,true]])
        ordinary_soft_delta=scene.soft_steps-soft_before
    if ok:ok=await ramp("south_ramp_return",SOUTH_RAMP,true,true)
    if ok:ok=await walk_list([["bridge_return_mid",-5.995,590.,DECK,true]])
    if ok:
        var c:=Vector2(-5.995,590.)
        var normal:=Vector2(-.88347,.46948)
        var wall_before:=wall_contacts
        face(c+normal*3.727)
        Input.action_press("go_up")
        Input.action_press("sprint")
        await frames(68)
        Input.action_release("go_up")
        Input.action_release("sprint")
        await frames(12)
        var slip:float=(Vector2(player.position.x,player.position.z)-c).dot(normal)
        check("railing_blocks_original_capsule",wall_contacts>wall_before and slip>1.97 and slip<2.30 and player.is_on_floor())
        ok=await walk_list([["rail_camera_recovery",c.x,c.y,DECK,false],["bridge_return_north",-24.0947,555.9053,DECK,false]])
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
        return_m=distance_m-first_arrival_m
    check("full_out_and_back_route",ok)
    check("no_falls",falls==0)
    check("no_automatic_reset",scene.reset_count==0 and not failed_on_route)
    check("always_within_player_speed",peak_tick_m<.16)
    check("played_hard_surface_footsteps",scene.hard_steps>180)
    check("played_soft_surface_footsteps",scene.soft_steps>=1)
    check("at_least_deck_height",feet_max>5.80 and feet_max<6.28)
    check("returned_to_heritage_start",player.position.distance_to(Vector3(0.,0.,48.33))<.218)
    tracking=false
    var payload={"schema":"yt_maritime_qa_v020","ok":failures.is_empty(),"check_count":checks.size(),
      "passed":checks.size()-failures.size(),"failed":failures,"check_names":checks,
      "points_total":stops.size(),"points":stops,
      "distance_m":snappedf(distance_m,.001),"to_stone_m":snappedf(first_arrival_m,.001),"after_stone_m":snappedf(return_m,.001),
      "no_teleport":true,"sole_min_y":snappedf(feet_min,.001),"sole_max_y":snappedf(feet_max,.001),
      "peak_tick_m":snappedf(peak_tick_m,.001),"hard_steps":scene.hard_steps,"soft_steps":scene.soft_steps,
      "falls":falls,"ticks":ticks,"reset_count":scene.reset_count,"wall_contacts":wall_contacts,
      "renderer":DisplayServer.get_name(),"physics_rate":Engine.physics_ticks_per_second,
      "solver":ProjectSettings.get_setting("physics/3d/physics_engine"),
      "godot":Engine.get_version_info()["string"]}
    print("YT_SOUTH_RESULT "+JSON.stringify(payload))
    get_tree().quit(0 if failures.is_empty() else 1)

