extends SceneTree
## Physics + real input events. Does not capture art or imply GPU/FPS validation.
var scene:Node3D
var actor:CharacterBody3D
var passes:=0
var fails:=0
var travelled:=0.
var ticks:=0
var visited:Array=[]
var last:=Vector3.ZERO

func _initialize()->void:
    call_deferred("run")
func ok(pass_:bool,name:String)->void:
    if pass_:passes+=1
    else:fails+=1
    print(("PASS " if pass_ else "FAIL ")+name)
func key(k:Key,pressed:bool)->void:
    var e:=InputEventKey.new()
    e.device=17
    e.keycode=k
    e.physical_keycode=k
    e.pressed=pressed
    if k==KEY_SHIFT:e.shift_pressed=pressed
    Input.parse_input_event(e)
    Input.flush_buffered_events()
func tap(k:Key)->void:
    key(k,true)
    await process_frame
    key(k,false)
    await process_frame
func aim(yaw:float,pitch:float)->void:
    var e:=InputEventMouseMotion.new()
    e.device=17
    e.relative=Vector2(angle_difference(yaw,actor.yaw),actor.pitch-pitch)/actor.sensitivity
    e.screen_relative=e.relative
    Input.parse_input_event(e)
    Input.flush_buffered_events()
func step(n:=1,measure:=true)->void:
    for i in n:
        await physics_frame
        if measure:
            var now:=actor.global_position
            travelled+=Vector2(now.x-last.x,now.z-last.z).length()
            last=now
            ticks+=1
func approach(v:Vector2,label:String,fast:=true)->bool:
    var a:=Vector2(actor.position.x,actor.position.z)
    var dt:=a.distance_to(v)
    if dt<.55:return true
    aim(atan2(a.x-v.x,a.y-v.y),.003)
    await step(2)
    key(KEY_W,true)
    if fast:key(KEY_SHIFT,true)
    var budget:=int(dt*60./(4.20 if fast else 1.5))+65
    for frame in budget:
        await step()
        var p2:=Vector2(actor.position.x,actor.position.z)
        var d:=p2-v
        if d.length()<.49:break
        if frame%10==0:aim(atan2(d.x,d.y),.003)
        if actor.position.y<-.06:break
    key(KEY_W,false)
    if fast:key(KEY_SHIFT,false)
    await step(12)
    var dist:=Vector2(actor.position.x,actor.position.z).distance_to(v)
    var sane:=dist<.78 and actor.is_on_floor()
    ok(sane,"%s offset %.2fm, y %.2fm; camera %s"%[label,dist,actor.position.y,str(actor.camera.global_position)])
    visited.append({"point":label,"offset":dist,"y":actor.position.y,"ok":sane})
    return sane

func run()->void:
    var packed:=load("res://mafangshan_west_library.tscn") as PackedScene
    if not packed:push_error("West scene cannot load");quit(1);return
    scene=packed.instantiate()
    root.add_child(scene)
    actor=scene.player
    await step(24,false)
    last=actor.position
    var s:Array=scene.campus.data.local_spawn
    var at:=Vector3(s[0],.0,s[2])
    var env:Environment=scene.world.environment
    var m:Dictionary=scene.campus.data
    ok(scene.testing and actor.test_mode and actor.is_on_floor() and actor.position.distance_to(at)<.04,"test launch on correct local origin")
    ok(m.zone_origin_xz_m==[256.0,-1024.0] and m.road_anchors.size()>=12,"shared geographic origin and source road anchors")
    ok(scene.campus.geometry_nodes.size()==3 and scene.campus.prop_batch_count>12,"all three meshes and batched trees instanced")
    ok(scene.campus.structure.get_child_count()==m.colliders.size() and scene.campus.floor_body.get_child_count()==1,"mesh footprint walls and terrain present")
    ok(env.tonemap_mode==Environment.TONE_MAPPER_FILMIC and scene.lighting.period==1,"cinematic dusk on launch")
    ok(scene.campus.all_materials.has("mwglass") and scene.campus.all_materials.has("mwwater") and scene.campus.all_materials.has("mwbronze") and scene.campus.all_materials.has("mwjet"),"required feature materials present")
    for sh in ["surface","water_jet","sky"]:
        var shader:Shader=load("res://addons/wut_mw_library/"+sh+".gdshader")
        var names:Array=[]
        for row in shader.get_shader_uniform_list():names.append(row.name)
        if sh=="surface":ok("finish" in names and "phase" in names and "sun_direction" in names and "foot_l" in names,"real Godot surface shader parses")
        elif sh=="sky":ok("dusk" in names and "night" in names and "clouds" in names,"West sky palette shader parses")
        else:ok(shader!=null and shader.code.contains("shader_type spatial"),"water jet shader present")
    var old_pos:Vector3=actor.position
    await tap(KEY_F7)
    await step(3)
    ok(not scene.cinematic and scene.lighting.period==1 and env.sky.sky_material==scene.original_sky and env.tonemap_mode==Environment.TONE_MAPPER_LINEAR and actor.position.distance_to(old_pos)<.022,"F7 switches grade at fixed position/time")
    await tap(KEY_F7)
    ok(scene.cinematic and scene.lighting.period==1,"F7 restores cinematic mode")
    await tap(KEY_Q)
    ok(not env.ssao_enabled and not scene.high_quality,"Q enables performance preset")
    await tap(KEY_Q)
    ok(env.ssao_enabled and scene.high_quality,"Q restores fine preset")
    await tap(KEY_L)
    await step(145)
    ok(scene.lighting.period==2 and scene.lighting.night>.999,"L changes to night with stable tween")
    await tap(KEY_L)
    await step(145)
    ok(scene.lighting.period==0 and scene.lighting.night<.001,"L changes to day")
    await tap(KEY_L)
    await step(145)
    ok(scene.lighting.period==1 and scene.lighting.dusk>.999,"L restores dusk")
    var sky_dir:Vector3=scene.world.environment.sky.sky_material.get_shader_parameter("sun_direction")
    var glass:ShaderMaterial=scene.campus.all_materials.mwglass
    ok(sky_dir.dot(scene.sunlight.global_basis.z)>.9999 and glass.get_shader_parameter("sun_direction")==sky_dir,"sun, sky and glass stay direction-aligned")
    await tap(KEY_SPACE)
    await step(15)
    ok(actor.position.y>.6 and not actor.is_on_floor(),"actual jump from physics input")
    await step(47)
    ok(actor.is_on_floor(),"jump lands on slice")
    var total:=true
    for row:Array in m.route_local:
        var p:=Vector2(row[1],row[2])
        if not await approach(p,row[0],not str(row[0]).contains("台阶") and not str(row[0]).contains("门廊")):
            total=false
            break
    ok(total and visited.size()==m.route_local.size(),"full walking route without warps")
    var porch:Array=visited.filter(func(r):return r["point"]=="图书馆门廊")
    ok(porch.size()==1 and absf(porch[0]["y"]-float(m.library_frontage.top_y))<.075,"library stairs reach the 1.44m front landing by real player input")
    ok(m.library_frontage.closed_shell and m.library_frontage.risers==12,"library external-only metadata")
    ok(scene.step_count>20 and scene.fall_resets==0,"footsteps and no fall resets")
    # Walk up to the real footprint wall; do not pass into a fictional interior.
    await tap(KEY_R)
    await step(15,false)
    last=actor.position
    var r:Array=m.route_local[4]
    var q:Array=m.route_local[3]
    var h:Array=m.route_local[1]
    await approach(Vector2(h[1],h[2]),"collision retrace plaza")
    await approach(Vector2(q[1],q[2]),"collision retrace steps")
    var on_landing:=await approach(Vector2(r[1],r[2]),"collision retrace porch",false)
    if on_landing:
        var yaw:float=m.spawn_yaw
        var b:Vector3=actor.position
        aim(yaw,.04)
        key(KEY_W,true)
        await step(165,false)
        key(KEY_W,false)
        await step(17,false)
        var travel:=b.distance_to(actor.position)
        var solid:=travel<2.6 and actor.is_on_floor() and actor.position.y>.96
        ok(solid,"closed admin shell stops traversal at %.2fm (%.2fm high)"%[travel,actor.position.y])
    await tap(KEY_R)
    await step(27,false)
    ok(actor.position.distance_to(at)<.04 and actor.is_on_floor(),"R respawns to West, not Jianhu")
    var out:=OS.get_environment("WUT_WEST_QA")
    if not out.is_empty():
        DirAccess.make_dir_recursive_absolute(out)
        var ri:=FileAccess.open(out.path_join("west-route.json"),FileAccess.WRITE)
        ri.store_string(JSON.stringify({"passed":passes,"failed":fails,"walk_distance_m":travelled,
            "ticks":ticks,"points":visited,"fall_resets":scene.fall_resets,"engine":Engine.get_version_info().string,
            "display":DisplayServer.get_name(),"gpu":RenderingServer.get_video_adapter_name(),"screenshots":0},"  "))
        ri.close()
    print("END WEST QA passes=",passes," failures=",fails," walked=",travelled," ticks=",ticks)
    scene.prepare_departure()
    await process_frame
    scene.queue_free()
    await process_frame
    await process_frame
    quit(1 if fails else 0)
