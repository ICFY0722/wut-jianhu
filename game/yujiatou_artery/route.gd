extends "res://yujiatou/route.gd"
## Affected-only replay. Physical W/Shift drive the original controller. Only heading is steered.
## No player transform/velocity writes, reset, gravity changes, wall toggles, or scene swaps.
var trace:Array=[]
var contacts:Array=[]
var periods:Array=[]
var outside_m:=0.
var sprint_ticks:=0
var seam_passes:=0
var render_seam_crossings:=0
var omitted_anchors:=0
var moved_while_disabled:=false
var peak_delta_y:=0.

func _physics_process(delta:float)->void:
    var before:=last
    var dist_before:=distance_m
    super._physics_process(delta)
    if not tracking:return
    if Input.is_action_pressed("sprint") and Input.is_action_pressed("go_up"):sprint_ticks+=1
    if (last.x< -266.6)!=(before.x< -266.6):seam_passes+=1
    if last.x< -266.6:outside_m+=distance_m-dist_before
    if (last.x< -303.)!=(before.x< -303.):render_seam_crossings+=1
    if not player.control_enabled and last.distance_to(before)>.012:moved_while_disabled=true
    peak_delta_y=maxf(peak_delta_y,absf(last.y-before.y))
    if ticks%12==0:
        trace.append([snappedf(last.x,.001),snappedf(last.z,.001),snappedf(last.y,.001)])
        var foot:Vector3=scene.lane.style_cache.asphalt.get_shader_parameter("anchor")
        if last.distance_to(foot)>.42:omitted_anchors+=1

func key_state(code:Key,down:bool)->void:
    var k:=InputEventKey.new()
    k.device=17
    k.physical_keycode=code
    k.pressed=down
    Input.parse_input_event(k)

func flat()->Vector2:return Vector2(player.position.x,player.position.z)
func leg(title:String,target:Vector2,fast:=true)->bool:
    var d0:=flat().distance_to(target)
    var total:=distance_m
    var n0:=ticks
    var threshold:=.542 if fast else .151
    var best:=d0
    var stale:=0
    face(target)
    if fast:key_state(KEY_SHIFT,true)
    key_state(KEY_W,true)
    for i in ceili(d0*(14. if fast else 32.)+138.):
        await frames(1)
        var d:=flat().distance_to(target)
        if d<threshold:break
        if d<best-.011:best=d;stale=0
        else:stale+=1
        if stale>61:break
        face(target)
    key_state(KEY_W,false)
    if fast:key_state(KEY_SHIFT,false)
    await frames(18)
    var err:=flat().distance_to(target)
    var ok:bool=err<.295 and player.is_on_floor() and absf(player.position.y)<.047
    stops.append({"name":title,"error_m":snappedf(err,.001),"ticks":ticks-n0,"length_m":snappedf(distance_m-total,.001),
        "x":snappedf(player.position.x,.001),"z":snappedf(player.position.z,.001),"hit":ok})
    print("YT05_STOP ",JSON.stringify(stops.back()))
    check("walk:"+title,ok)
    return ok

func try_contact(id:String,probe:Dictionary)->bool:
    var target:=Vector2(probe.edge[0],probe.edge[1])
    var normal:=Vector2(probe.inward[0],probe.inward[1])
    var start:=Vector2(probe.stop[0],probe.stop[1])
    if flat().distance_to(start)>.26 and not await leg(id+"_approach",start,false):return false
    var before:=wall_contacts
    face(target-normal)
    key_state(KEY_W,true)
    await frames(98)
    key_state(KEY_W,false)
    await frames(12)
    var near:=flat()
    var gap:=normal.dot(near-target)
    var pressed:=wall_contacts-before
    check("solid:"+id,gap>.191 and gap<.469 and pressed>14 and player.is_on_floor())
    face(start)
    player.pitch=0.
    await frames(22)
    var eye:Vector3=player.camera.global_position
    var eye_side:=normal.dot(Vector2(eye.x,eye.z)-target)
    var probe3:=PhysicsShapeQueryParameters3D.new()
    var ball:=SphereShape3D.new()
    ball.radius=.042
    probe3.shape=ball
    probe3.transform=Transform3D(Basis.IDENTITY,eye)
    probe3.collision_mask=1
    check("camera_clear:"+id,scene.get_world_3d().direct_space_state.intersect_shape(probe3,1).is_empty())
    if id=="wall":check("camera_shrinks",player.arm<.64 and eye_side>.07)
    else:check("camera_above:"+id,eye.y>1.14 and player.arm>1.41 and eye_side<-.25)
    contacts.append({"id":id,"wall_ticks":pressed,"gap_m":gap,"arm_m":player.arm,"eye_height":eye.y,"eye_clearance_m":eye_side})
    print("YT05_TOUCH ",JSON.stringify(contacts.back()))
    return await leg(id+"_back",start,false)

func inspect()->void:
    var site=scene.lane
    var rig=scene.lighting
    check("entry",scene.scene_file_path=="res://yujiatou_artery/demo.tscn" and scene.active_lane and scene.joined and site.built and site.cut_count==1)
    check("untouched_menu",ProjectSettings.get_setting("application/run/main_scene")=="res://campus_hub/hub.tscn")
    check("west_legacy",scene.west.manifest.format=="whut.yt.west/0.4" and scene.west.manifest.halls.size()==5 and scene.west.south_lamps.size()==22)
    check("original_rig",player.get_script().resource_path=="res://scripts/explorer.gd" and player.collision_mask==3 and player.is_on_floor() and player.visual.skeleton.get_bone_count()>10)
    check("solver",ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics" and Engine.physics_ticks_per_second==60)
    check("spawn",flat().distance_to(Vector2(-255.76306,358.33134))<.024)
    check("two_mesh_groups",site.buildings.size()==2 and site.buildings.has_all(["shade_lane","distant_eaves"]))
    check("animated foliage",site.style_cache.has_all(["leaves","fir","blades"]) and site.style_cache.leaves.get_shader_parameter("cinematic"))
    check("shared_sky",site.style_cache.rain.get_shader_parameter("sky_image")==rig.sky_texture and site.style_cache.glass.get_shader_parameter("sky_image")==rig.sky_texture)
    check("ambient_data",site.ambient_field.get_width()==832 and site.ambient_field.get_height()==804 and site.crown_field.get_size()==site.ambient_field.get_size())
    check("street_type",site.hard_surface(Vector3(-327.,0.,356.8)) and not site.hard_surface(Vector3(-350.,0.,349.)))
    check("separate_materials",rig.materials["west/grass"]==scene.west.style_cache.grass and rig.materials["artery/grass"]==site.style_cache.grass and rig.materials["west/grass"]!=rig.materials["artery/grass"])
    check("merged_feet",rig.contact.has(site.style_cache.rain) and rig.contact.has(site.style_cache.asphalt) and rig.contact.has(scene.west.style_cache.asphalt))
    for z in [355.43,358.13,360.72]:
        check("edge_open:"+str(z),ray(Vector3(-265.,.83,z),Vector3(-267.5,.83,z),2).is_empty())
    for z in [13.,343.,354.75,361.4,387.,550.]:
        var h:=ray(Vector3(-263.,1.,z),Vector3(-268.,1.,z),2)
        check("edge_saved:"+str(z),not h.is_empty() and absf(h.position.x+265.9995)<.027)
    for x in [-266.411,-266.582,-266.621,-266.79,-302.971,-303.029,-328.,-339.91]:
        var h:=ray(Vector3(x,.76,357.35),Vector3(x,-.63,357.35))
        var owner=scene.west.body if x> -266.6 else site.body
        check("floor:"+str(x),not h.is_empty() and absf(h.position.y)<.009 and h.collider==owner)
    for x in [-266.389,-301.,-325.]:
        var above:=ray(Vector3(x,1.66,357.3),Vector3(x,1.66,352.),2)
        var below:=ray(Vector3(x,1.66,357.3),Vector3(x,1.66,363.),2)
        check("side_limits:"+str(x),not above.is_empty() and not below.is_empty())
    for z in [310.,324.,340.,352.]:
        check("both_sides:"+str(z),not ray(Vector3(-340.,1.,z),Vector3(-345.,1.,z),2).is_empty() and not ray(Vector3(-340.,1.,z),Vector3(-335.,1.,z),2).is_empty())
    check("end_guard",not ray(Vector3(-339.7,1.,309.36),Vector3(-339.7,1.,304.),2).is_empty())
    check("no_false_floor",ray(Vector3(-351.,1.,310.),Vector3(-351.,-1.,310.)).is_empty() and ray(Vector3(-340.,1.,299.),Vector3(-340.,-1.,299.)).is_empty())
    var roof:Array=site.manifest.shell.roof_at
    var rh:=ray(Vector3(roof[0],39.,roof[1]),Vector3(roof[0],.5,roof[1]))
    check("outline_roof",not rh.is_empty() and rh.collider==site.body and absf(rh.position.y-roof[2])<.012)
    var wall:=ray(Vector3(-355.,2.,313.),Vector3(-365.,2.,313.))
    check("outline_envelope",not wall.is_empty() and wall.collider==site.body and absf(wall.position.x+359.84)<.045)
    var controls:PackedStringArray=["林荫步道","交通四路西侧","树影里的远景","外墙远景  ·  原路返回"]
    for s in scene.guide.CARD:controls.append(s)
    var present:=true
    for s in controls:
        for letter in s:
            if not scene.guide.WEST_FONT.has_char(letter.unicode_at(0)):present=false
    check("local_glyphs",present)
    await press(KEY_F1)
    await press(KEY_TAB)
    check("map",scene.guide.visible and scene.guide.reading==-1 and scene.guide.lane.spine.size()==4 and scene.guide.anchor.x< -245.)
    await press(KEY_TAB)
    check("map_closed",not scene.guide.visible)
    for i in 3:
        await press(KEY_P)
        var v:Array=scene.VIEWS[i]
        check("postcard:"+str(i),scene.view_index==i+1 and scene.look.current and scene.look.is_position_in_frustum(v[1]) and not player.control_enabled)
        check("postcard_ray:"+str(i),ray(v[0],v[0].lerp(v[1],.86)).is_empty())
        if i==2:
            var camera:Transform3D=scene.look.global_transform
            await press(KEY_F7)
            check("grade_off",not rig.warm_grade and not rig.cinematic and not site.style_cache.glass.get_shader_parameter("cinematic") and not scene.west.style_cache.glass.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction==null and scene.look.global_transform.is_equal_approx(camera))
            await press(KEY_F7)
            check("grade_restored",rig.warm_grade and rig.cinematic and site.style_cache.glass.get_shader_parameter("cinematic") and scene.west.style_cache.glass.get_shader_parameter("cinematic") and scene.world.environment.adjustment_color_correction!=null and scene.look.global_transform.is_equal_approx(camera))
    await press(KEY_P)
    check("return_to_walk",scene.view_index==0 and player.control_enabled and player.camera.current)
    for p in [2,0,1]:
        await press(KEY_T)
        await frames(139)
        var dn:=1. if p==2 else 0.
        var dd:=0. if p==0 else 1.
        var on:=0
        for l:OmniLight3D in site.south_lamps:
            if l.visible and l.light_energy>1.42:on+=1
        periods.append({"mode":p,"night":rig.night,"dusk":rig.dusk,"lamps_on":on,"energy":site.south_lamps[0].light_energy})
        check("lamps:"+str(p),site.south_lamps.size()==7 and on==(0 if p==0 else 7) and rig.period==p and is_equal_approx(dn,rig.night) and is_equal_approx(dd,rig.dusk))
        check("canopy_grade:"+str(p),is_equal_approx(float(site.style_cache.leaves.get_shader_parameter("golden")),dd*(1.-dn)))
        for key in ["glass","rain","asphalt","pavers","light","granite"]:
            var mat:ShaderMaterial=site.style_cache[key]
            var direction:Vector3=mat.get_shader_parameter("sun_direction")
            check("matched:"+key+":"+str(p),direction.is_equal_approx(scene.sunlight.global_basis.z.normalized()) and is_equal_approx(mat.get_shader_parameter("dusk"),dd) and is_equal_approx(mat.get_shader_parameter("night"),dn))
    check("controls_held_spawn",flat().distance_to(Vector2(-255.76306,358.33134))<.045 and player.is_on_floor())

func play()->bool:
    var m=scene.lane.manifest
    var ends:PackedVector2Array=[]
    for p:Array in m.spine:ends.append(Vector2(p[0],p[1]))
    var approach:=Vector2(-268.331,358.071)
    var visible_join:=Vector2(-303.,357.353056)
    if not await leg("out_legacy_seam",approach):return false
    if not await leg("out_surface_join",visible_join):return false
    if not await leg("out_turn",ends[1]):return false
    if not await try_contact("wall",m.side_probes.wall):return false
    if not await leg("out_junction",ends[2]):return false
    if not await try_contact("rail",m.side_probes.rail):return false
    if not await leg("out_view",ends[3]):return false
    check("cap_near_reference",flat().distance_to(ends[3])<.22)
    await press(KEY_E)
    check("read_boundary_note",scene.current_note()==8 and scene.guide.reading==8 and scene.guide.visible)
    await press(KEY_E)
    check("close_boundary_note",not scene.guide.visible)
    var n:=(ends[2]-ends[3]).normalized()
    var cap:=ends[3]-n*(25.895-ends[2].distance_to(ends[3])-.231)
    if not await try_contact("end",{"edge":[cap.x,cap.y],"inward":[n.x,n.y],"stop":[ends[3].x,ends[3].y]}):return false
    if not await leg("back_junction",ends[2]):return false
    if not await leg("back_turn",ends[1]):return false
    if not await leg("back_surface_join",visible_join):return false
    if not await leg("back_legacy_seam",approach):return false
    return await leg("back_traffic4",ends[0])

func run(level:Node3D)->void:
    scene=level
    player=scene.player
    await frames(36)
    await inspect()
    last=player.position
    tracking=true
    var ok:=await play()
    tracking=false
    check("out_and_back",ok and stops.size()==15 and distance_m>268. and outside_m>242.)
    check("physical_w_shift",sprint_ticks>2015 and not Input.is_action_pressed("go_up") and not Input.is_action_pressed("sprint"))
    check("verified_capsule_contacts",contacts.size()==3 and wall_contacts>=42)
    check("no_reset_or_fall",scene.reset_count==0 and falls==0 and airborne_ticks==0 and feet_min>-.052 and feet_max<.052)
    check("no_teleport",peak_tick_m<.116 and peak_delta_y<.042 and not moved_while_disabled)
    check("both_joins_twice",seam_passes==2 and render_seam_crossings==2)
    check("foot_material",scene.hard_steps>146 and omitted_anchors==0)
    check("returned_to_junction",flat().distance_to(Vector2(-255.76306,358.33134))<.24)
    var result:={"ok":failures.is_empty(),"schema":"whut.yt.artery.route/0.5r1",
        "checks":checks,"passed":checks.size()-failures.size(),"failures":failures,"waypoints":stops,
        "n":stops.size(),"distance_m":snappedf(distance_m,.001),"outside_m":snappedf(outside_m,.001),
        "contacts":contacts,"lighting":periods,"trace_step":12,"trace_xzy":trace,"ticks":ticks,
        "physical_sprint_ticks":sprint_ticks,"wall_ticks":wall_contacts,"terrain_passes":render_seam_crossings,"collider_passes":seam_passes,
        "missed_anchors":omitted_anchors,"air_ticks":airborne_ticks,"falls":falls,"resets":scene.reset_count,"max_tick_m":peak_tick_m,
        "max_dy_m":peak_delta_y,"floor_y":[feet_min,feet_max],"stone_steps":scene.hard_steps,"grass_steps":scene.soft_steps,
        "engine":Engine.get_version_info().string,"renderer":DisplayServer.get_name(),"physics_fps":Engine.physics_ticks_per_second,
        "physics":ProjectSettings.get_setting("physics/3d/physics_engine"),"graphics_verified":false}
    print("YT05_RESULT ",JSON.stringify(result))
    get_tree().quit(0 if failures.is_empty() else 1)
