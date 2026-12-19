extends "res://test/campus_hub_qa.gd"
## Independent QA for pointer input and the astronomical/lighting state at each new spawn.
## Camera-space bounds and sun vector agreement are NOT proof of rendered image quality.
func point_at(target:Vector2)->void:
    var e:=InputEventMouseMotion.new()
    e.position=target
    e.global_position=target
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await process_frame
func click(target:Vector2)->void:
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.button_index=MOUSE_BUTTON_LEFT
        e.position=target
        e.global_position=target
        e.pressed=down
        Input.parse_input_event(e)
        Input.flush_buffered_events()
        await process_frame
func active(name:String)->bool:
    if name=="YTN":return current_scene.lighting.warm_grade and current_scene.lighting.cinematic
    if name=="YTS":return current_scene.lighting.warm_grade
    return current_scene.cinematic
func light_check(name:String,idx:int)->void:
    var l=current_scene.lighting
    var target:=Vector2(1. if idx else 0.,1. if idx==2 else 0.)
    var env:Environment=current_scene.world.environment
    var sky:ShaderMaterial=env.sky.sky_material
    var sun:DirectionalLight3D=current_scene.sunlight
    var v:Vector3=sky.get_shader_parameter("sun_direction")
    var alignment:=v.normalized().dot(sun.global_basis.z.normalized())
    ok(l.period==idx and Vector2(l.dusk,l.night).distance_to(target)<.001,name+" settled on period "+str(idx))
    ok(alignment>.9998 and sun.light_energy>0. and env.tonemap_exposure>0. and env.fog_density>0.,name+" sun / sky alignment %.6f; valid exposure, fog, energy"%alignment)
    if name in ["MEF","MEA"]:
        var lamps:int=0
        for lamp:OmniLight3D in current_scene.local_fixtures:
            if lamp.visible and lamp.light_energy>.1:lamps+=1
        ok(lamps==(0 if idx==0 else current_scene.local_fixtures.size()) and current_scene.local_fixtures.size()>0,name+" period "+str(idx)+" illuminated gateway lanterns "+str(lamps))
    if name=="MEA":
        var all_synced:bool=not current_scene.special_surfaces.is_empty()
        for mat:ShaderMaterial in current_scene.special_surfaces.values():
            var split:=Vector2(mat.get_shader_parameter("dusk"),mat.get_shader_parameter("night"))
            var direction:Vector3=mat.get_shader_parameter("sun_dir")
            all_synced=all_synced and split.distance_to(target)<.001 and direction.normalized().dot(v.normalized())>.999
        ok(all_synced,"MEA curtain wall shares sun and sky period "+str(idx))
    if name=="YTN":
        var water_sync:bool=current_scene.north.water_materials.size()==2
        for mat:ShaderMaterial in current_scene.north.water_materials:
            var split:=Vector2(mat.get_shader_parameter("dusk"),mat.get_shader_parameter("night"))
            var direction:Vector3=mat.get_shader_parameter("sun_direction")
            water_sync=water_sync and split.distance_to(target)<.001 and direction.normalized().dot(v.normalized())>.99995
            water_sync=water_sync and mat.get_shader_parameter("cinematic")==l.cinematic
        ok(water_sync,"YTN lake and basin materials share the physical sun and grade")
    if name in ["YTS","YTN"]:
        ok(current_scene.last_light.distance_to(Vector3(target.x,target.y,1.))<.001,name+" grade propagation to south materials")
func approach(v:Vector2,title:String,aim_by_mouse:=false)->void:
    var p:CharacterBody3D=current_scene.player
    var start:=Vector2(p.position.x,p.position.z)
    if aim_by_mouse:
        var yaw:=atan2(start.x-v.x,start.y-v.y)
        var motion:=InputEventMouseMotion.new()
        motion.device=17
        motion.relative=Vector2(angle_difference(yaw,p.yaw),p.pitch-.02)/p.sensitivity
        motion.screen_relative=motion.relative
        Input.parse_input_event(motion)
        Input.flush_buffered_events()
        await ticks(4)
    var n:=ceili(start.distance_to(v)/2.55*60.)+100
    var worst:=0.
    var min_y:=p.position.y
    var prev:=p.position
    Input.action_press("go_up")
    for i in n:
        await physics_frame
        worst=maxf(worst,p.position.distance_to(prev))
        min_y=minf(min_y,p.position.y)
        prev=p.position
        if Vector2(p.position.x,p.position.z).distance_to(v)<.32:break
    Input.action_release("go_up")
    await ticks(20)
    var delta:=Vector2(p.position.x,p.position.z).distance_to(v)
    ok(delta<.56 and p.is_on_floor() and min_y>-.08 and worst<.19,title+" offset=%.3f largest_step=%.3f min_y=%.3f"%[delta,worst,min_y])
func run()->void:
    router=root.get_node_or_null("WutCampusHub")
    if router==null:quit(1);return
    if change_scene_to_file("res://campus_hub/hub.tscn")!=OK:quit(1);return
    await scene_changed
    await ticks(6)
    for spec in [["MWL",Vector3(-107.30016,4.38,-106.454)],["MEF",Vector3(-236.065,4.1,21.641)],["YTS",Vector3(19.46,10.67,686.1)],["MEA",Vector3(87.81012,9.78,-200.71421)],["YTN",Vector3(107.3,7.88,-158.63)]]:
        var id:String=spec[0]
        var btn:Button=current_scene.cards[id]
        current_scene.scroller.ensure_control_visible(btn)
        await ticks(4)
        var pt:=btn.get_global_rect().get_center()
        var click_pos:=btn.get_viewport().get_screen_transform()*pt
        await point_at(click_pos)
        ok(current_scene.overview.selected==id,id+" hover previews local map")
        await click(click_pos)
        var ready:=await wait_scene(id)
        ok(ready and camera_live(current_scene),id+" pointer enters live scene")
        if not ready:quit(1);return
        if id in ["YTS","YTN"] and DisplayServer.get_name()=="headless":
            # The dummy backend cannot capture the pointer. Emulate initial focus
            # for 24 physical frames, then let the real HUD and light chain resume.
            current_scene.set_process(false)
            current_scene.call("_release",false)
            await ticks(24)
            current_scene.set_process(true)
            await ticks(6)
        var camera:Camera3D=root.get_camera_3d()
        var width:=root.get_visible_rect()
        var focus:Vector3=spec[1]
        var pixel:=camera.unproject_position(focus)
        var pct:Vector2=(pixel-width.position)/width.size
        ok(not camera.is_position_behind(focus) and Rect2(.045,.045,.91,.91).has_point(pct),id+" landmark projection in safe region "+str(pct))
        print("VIEW ",id," viewport=",width," origin=",camera.global_position," camera=",camera.global_basis.z)
        if id=="MEF":
            for rec in current_scene.campus.frontage.labels.slice(0,2):
                var label_point:Vector3=current_scene.campus.xyz(rec.at)
                var pos:Vector2=(camera.unproject_position(label_point)-width.position)/width.size
                var normalized:=Vector2(.5+(pos.x-.5)*width.size.x/width.size.y*9./16.,pos.y)
                ok(not camera.is_position_behind(label_point) and Rect2(.083,.08,.834,.84).has_point(normalized),id+" 16:9 projected sign "+rec.text+" "+str(normalized))
        var query:=PhysicsRayQueryParameters3D.create(camera.global_position,focus,1)
        var hit:Dictionary=camera.get_world_3d().direct_space_state.intersect_ray(query)
        var residual:=0.
        if hit:residual=Vector3(hit.position).distance_to(focus)
        print("FOCUS ",id," projected=",pct," coarse_metre_gap=",residual," collider=",str(hit.collider.name) if hit else "none")
        var xform:=camera.global_transform
        ok(active(id),id+" default cinematic")
        light_check(id,1)
        await tap(KEY_F7)
        await ticks(5)
        ok(not active(id) and xform.is_equal_approx(camera.global_transform),id+" classic A/B with camera lock")
        await tap(KEY_F7)
        await ticks(5)
        ok(active(id) and xform.is_equal_approx(camera.global_transform),id+" restore cinematic with camera lock")
        var key:=KEY_T if id in ["YTS","YTN"] else KEY_L
        for phase in [2,0,1]:
            await tap(key)
            if id=="MEA":
                var low_dot:=1.
                var drift:=0.
                var rigs:int=current_scene.special_surfaces.size()
                for i in 145:
                    await physics_frame
                    var l=current_scene.lighting
                    var sun:Vector3=l.sky_material.get_shader_parameter("sun_direction")
                    var energy:=Vector2(l.dusk,l.night)
                    for glass:ShaderMaterial in current_scene.special_surfaces.values():
                        var grad:=Vector2(glass.get_shader_parameter("dusk"),glass.get_shader_parameter("night"))
                        var local:Vector3=glass.get_shader_parameter("sun_dir")
                        drift=maxf(drift,energy.distance_to(grad))
                        low_dot=minf(low_dot,sun.normalized().dot(local.normalized()))
                ok(rigs==6 and low_dot>.99995 and drift<.0001,"MEA all six glass materials in step for 145 ticks on phase %d, min dot %.6f drift %.6f"%[phase,low_dot,drift])
            else:
                await ticks(145)
            light_check(id,phase)
            ok(camera_live(current_scene) and current_scene.player.is_on_floor(),id+" grounded during light change")
        if id=="MWL":
            await approach(Vector2(-108.87782,-106.08604),"MWL from menu to front porch with forward action")
            ok(absf(current_scene.player.position.y-1.44)<.065,"MWL front porch elevation")
        if id=="MEF":
            await approach(Vector2(-226.6825,13.0718),"MEF from sign through the same pedestrian passage with forward action")
        if id=="YTS":
            if DisplayServer.get_name()=="headless":
                current_scene.set_process(false)
                current_scene.call("_release",false)
                current_scene.player.test_mode=true
            await approach(Vector2(1.65,693.56),"YTS follow road towards dome",true)
            await approach(Vector2(10.47,689.84),"YTS marker apron",true)
            ok(current_scene.marker_near(),"YTS enters marker interaction radius on foot")
            await tap(KEY_E)
            ok(current_scene.guide.marker_reading and current_scene.guide.visible,"YTS E opens inscription")
            await tap(KEY_E)
            ok(not current_scene.guide.marker_reading and not current_scene.guide.visible,"YTS E closes inscription")
        if id=="YTN":
            var mirror=current_scene.mirror
            ok(mirror.want_mirror(camera.global_position,-camera.global_basis.z),"YTN arrival faces reflection sector")
            if DisplayServer.get_name()=="headless":
                ok(mirror.reflected==null and mirror.buffer==null,"YTN dummy mode never claims GPU reflection")
        if id=="MEA":
            var visible_signs:=0
            for l:Label3D in current_scene.signed_letters:
                if l.text not in ["弘","毅","楼"]:continue
                if not camera.is_position_behind(l.global_position) and Rect2(.1,.1,.8,.8).has_point(camera.unproject_position(l.global_position)/width.size):
                    visible_signs+=1
            ok(visible_signs==3,"MEA three cylinder characters lie within conservative crop")
        await hub_return(id)
        await ticks(6)
    print("END ARRIVAL failures=",failures," checks=",checks)
    quit(0 if failures==0 else 1)
