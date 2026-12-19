extends SceneTree
## No dummy-renderer screenshot checks: exercise real materials, transitions,
## and the reversible V5/legacy profile with the normal player camera instead.
var failed:=0
var checks:=0

func check(ok:bool,description:String)->void:
    checks+=1
    if not ok:failed+=1
    print(("PASS " if ok else "FAIL ")+description)

func _initialize()->void:
    call_deferred("_test")

func _test()->void:
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    await physics_frame
    var lt=scene.lighting
    var env:Environment=scene.world.environment
    var mats:Dictionary=scene.campus.style_cache
    check(lt.cinematic and lt.period==1 and is_equal_approx(lt.dusk,1.),"golden hour at startup")
    check(lt.grade!=null and lt.grade.get_width()==25 and lt.grade.get_depth()==25,"25-cube film grade")
    check(env.tonemap_mode==Environment.TONE_MAPPER_FILMIC and env.adjustment_color_correction==lt.grade,"LUT bound to filmic profile")
    check(lt.sun.shadow_enabled and lt.sun.light_angular_distance>0.,"sun penumbra enabled")
    check(lt.costume.size()>0 and lt.costume[0].get_shader_parameter("golden")==1.,"costume rim tracks evening")
    var pos:Transform3D=scene.player.camera.global_transform
    var sun:Vector3=lt.sun.global_basis.z
    var expected:=Vector3(-.918,.181,.353).normalized()
    check(expected.dot(sun)>.999,"west garden key position")
    for key in ["glass","hecheng","diamond","foyer","satin","paint","granite","brick","light","lake"]:
        var m:ShaderMaterial=mats[key]
        var sun_param:Vector3=m.get_shader_parameter("sun_direction")
        check(m.get_shader_parameter("cinematic")==true and sun.dot(sun_param)>.9999,key+" aligned")
    for key in ["leaves","fir","willow","blades"]:
        check(mats[key].get_shader_parameter("golden")==1.,key+" transmission enabled")
    var event:=InputEventKey.new()
    event.physical_keycode=KEY_F7
    event.keycode=KEY_F7
    event.pressed=true
    event.device=17
    scene.guide._input(event)
    check(not lt.cinematic and lt.period==1 and scene.player.camera.global_transform==pos,"F7 preserves same camera and time")
    check(env.tonemap_mode==Environment.TONE_MAPPER_LINEAR and env.adjustment_color_correction==null,"classic film bypass")
    check(is_equal_approx(lt.sun.light_energy,1.97) and not mats.foyer.get_shader_parameter("cinematic"),"classic dusk and glass restored")
    check(lt.costume[0].get_shader_parameter("golden")==0.,"classic no custom rim")
    scene.guide._input(event)
    check(lt.cinematic and lt.grade==env.adjustment_color_correction,"F7 restores V5")
    for i in [2,0,1]:
        lt.set_time(i,true)
        var n:float=1. if i==2 else 0.
        var d:float=0. if i==0 else 1.
        check(lt.night==n and lt.dusk==d and lt.period==i,"period "+str(i))
        check(lt.sky_material.get_shader_parameter("night")==n and mats.glass.get_shader_parameter("dusk")==d,"period "+str(i)+" sky and glass")
        check(mats.leaves.get_shader_parameter("golden")==d*(1.-n),"period "+str(i)+" foliage")
        check(lt.lanterns[0].visible==(i!=0),"period "+str(i)+" lanterns")
    scene.set_detail(false)
    check(not env.glow_enabled and not env.ssao_enabled and lt.sun.light_angular_distance==0.,"performance mode")
    scene.set_detail(true)
    check(env.glow_enabled and env.ssao_enabled and lt.sun.light_angular_distance>0.,"high quality restored")
    lt.set_time(2)
    await process_frame
    var previous:=Vector2(lt.dusk,lt.night)
    lt.set_cinematic(false)
    lt.set_cinematic(true)
    check(lt.travel.is_valid() and Vector2(lt.dusk,lt.night)==previous,"A/B during transition does not restart tween")
    await lt.travel.finished
    check(lt.night>.99 and lt.period==2,"transition completes")
    for key in ["summer","campus","hecheng","lake","foliage","lamp"]:
        var shader:Shader=load("res://shaders/"+key+".gdshader")
        var names:=[]
        for u in shader.get_shader_uniform_list():names.append(u.name)
        print(key," uniforms: ",names)
        check("cinematic" in names,"cinematic uniform parsed: "+key)
    # --fixed-fps advances frames faster than the dummy audio mixer. Drain
    # playback before teardown so reference counts also work in CI.
    for channel in scene.sound.get_children():
        if channel is AudioStreamPlayer:channel.stop()
    scene.sound.set_process(false)
    for frame in 20:
        OS.delay_msec(10)
        await process_frame
    scene.queue_free()
    await process_frame
    await process_frame
    print("END V5 tests=",checks," failures=",failed)
    quit(0 if failed==0 else 1)
