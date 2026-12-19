extends "res://test/west_library.gd"
## Integration through ordinary Explorer inputs. No world-space teleports during the circuit.
var blocked:=false
var door_gap:=999.
var leg_m:=0.
var base_ok:=false
var dynamic_glass:=false

func close_door()->void:
    var front:Dictionary=scene.campus.data.yifu
    var q:=Vector2(front.axis_origin_local_xz[0],front.axis_origin_local_xz[1])
    var n:=Vector2(front.axis_normal_xz[0],front.axis_normal_xz[1])
    aim(atan2(n.x,n.y),.0)
    await step(3)
    key(KEY_W,true)
    await step(98)
    key(KEY_W,false)
    await step(12)
    var now:=Vector2(actor.position.x,actor.position.z)
    door_gap=(now-q).dot(n)
    blocked=door_gap>.98 and door_gap<1.35 and actor.is_on_floor()
    ok(blocked,"Yifu vestibule stays closed; hero centre distance %.3f m"%door_gap)

func run()->void:
    var packed:=load("res://mafangshan_west_yifu.tscn") as PackedScene
    if not packed:push_error("No Yifu scene");quit(1);return
    scene=packed.instantiate()
    root.add_child(scene)
    actor=scene.player
    await step(24,false)
    last=actor.position
    var s:Dictionary=scene.campus.data
    if not s.has("yifu"):push_error("03 did not bind");quit(1);return
    var start:=Vector3(s.local_spawn[0],0,s.local_spawn[2])
    ok(scene.testing and actor.test_mode and actor.is_on_floor() and actor.position.distance_to(start)<.05,"starts at mapped Luoying Road")
    var framing:=true
    var camera:Camera3D=actor.camera
    var framing_details:Array=[]
    # Architectural check only: frustum says nothing about shade or vegetation occlusion.
    for point in [Vector3(219.594,1.55,-141.818),Vector3(213.8,41.98,-139.1),
                  Vector3(226.73,41.98,-143.47),Vector3(204.053,34.8,-134.232),Vector3(238.926,34.8,-146.245)]:
        var framed:bool=camera.is_position_in_frustum(point)
        framing=framing and framed
        framing_details.append({"coordinate":str(point),"in_frustum":framed})
    ok(framing,"spawn camera includes front threshold, skylines and both aerial tips")
    var by_uid:Dictionary={}
    for b:Dictionary in s.buildings:by_uid[b.uid]=b.style
    ok(by_uid.size()==50 and s.buildings.size()==50 and by_uid.get("w265390614")=="yifu","49 campus shells and one apron shell; no duplicate IDs")
    ok(s.road_widths_artistic_m.size()==20 and s.play_polygon_local_xz.size()>6 and s.route_local.size()==42,"expanded street network and 42-point itinerary")
    var meshes:Array=[]
    for item:Node3D in scene.campus.geometry_nodes:meshes.append(str(item.name))
    ok(meshes.size()==7 and "yifu_street" in meshes and "mw_routes" not in meshes and "mw_detail" in meshes,"one road layer; original Library02 body and details retained")
    ok(scene.campus.structure.get_child_count()==s.colliders.size() and scene.campus.floor_body.get_child_count()==1,"one collision floor and expected walls")
    ok(scene.campus.prop_batch_count>17,"street trees instanced in sharded batches")
    ok(scene.campus.all_materials.has("yfglass") and scene.campus.all_materials.has("yftile"),"new finish variants on actual GLB surfaces")
    var glass:ShaderMaterial=scene.campus.all_materials.yfglass
    var fields:Array=[]
    for u in glass.shader.get_shader_uniform_list():fields.append(u.name)
    ok("is_glass" in fields and "sun_direction" in fields and "phase" in fields and "sky_image" in fields,"Godot parses custom reflected sky uniforms")
    ok(scene.lighting.period==1 and scene.cinematic,"cinematic dusk selected")
    await tap(KEY_F7)
    await step(5)
    ok(not scene.cinematic and not glass.get_shader_parameter("cinematic"),"classic toggle propagated to Yifu")
    await tap(KEY_F7)
    await step(5)
    ok(scene.cinematic and glass.get_shader_parameter("cinematic"),"cinematic toggle restored")
    await tap(KEY_Q)
    ok(not scene.high_quality,"low preset")
    await tap(KEY_Q)
    ok(scene.high_quality and scene.world.environment.ssao_enabled,"fine preset restored")
    dynamic_glass=true
    for state in [2,0,1]:
        await tap(KEY_L)
        await step(147)
        var sky_dir:Vector3=scene.world.environment.sky.sky_material.get_shader_parameter("sun_direction")
        var match_mode:bool=scene.lighting.period==state and sky_dir.dot(scene.sunlight.global_basis.z)>.9999 and glass.get_shader_parameter("sun_direction")==sky_dir
        match_mode=match_mode and absf(glass.get_shader_parameter("dark")-scene.lighting.night)<.0002
        ok(match_mode,"direction and light phase agree at mode %d"%state)
        dynamic_glass=dynamic_glass and match_mode
    await tap(KEY_SPACE)
    await step(15)
    ok(not actor.is_on_floor() and actor.position.y>.6,"jump works")
    await step(51)
    ok(actor.is_on_floor(),"jump lands")
    var all_ok:=true
    for row:Array in s.route_local:
        var title:=str(row[0])
        var fast:=not ("台阶" in title or "门廊" in title or "雨棚" in title or "门前" in title)
        var p:=Vector2(row[1],row[2])
        if not await approach(p,title,fast):
            all_ok=false
            break
        if title=="逸夫楼门前":await close_door()
        if title=="图书馆门廊":
            base_ok=absf(actor.position.y-float(s.library_frontage.top_y))<.075
            ok(base_ok,"original library porch still reaches 1.44m")
    leg_m=travelled
    ok(all_ok and visited.size()==s.route_local.size() and leg_m>1000 and actor.position.distance_to(start)<.8,"complete kilometre circuit, returned to approach by input")
    ok(scene.step_count>200 and scene.fall_resets==0,"no falls and real footsteps")
    await tap(KEY_R)
    await step(20,false)
    ok(actor.is_on_floor() and actor.position.distance_to(start)<.055,"R returns to 03 starting point")
    var dst:=OS.get_environment("WUT_WEST_QA")
    if not dst.is_empty():
        DirAccess.make_dir_recursive_absolute(dst)
        var f:=FileAccess.open(dst.path_join("west-yifu-route.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify({"passed":passes,"failed":fails,"route_measured_m":leg_m,"waypoints":visited,
            "fall_resets":scene.fall_resets,"steps":scene.step_count,"ticks":ticks,
            "library_landing_ok":base_ok,"yifu_blocked":blocked,"door_stop_m":door_gap,
            "glass_light_sync":dynamic_glass,"meshes":meshes,"start_frustum":framing_details,"display":DisplayServer.get_name(),
            "engine":Engine.get_version_info().string,"screenshots":0,"gpu_performance_measured":false},"  "))
        f.close()
    print("END WEST03 checks=",passes," failures=",fails," walked=",leg_m," ticks=",ticks)
    scene.prepare_departure()
    await process_frame
    scene.queue_free()
    await process_frame
    await process_frame
    quit(1 if fails else 0)
