extends "res://test/entry_sight.gd"
## Player-camera measurements with real loaded triangles. No renderer/occlusion claims.
var water_hits:=0
var water_candidates:=0
var water_rows:Dictionary={}
var water_samples:Array=[]
var projection:Dictionary={}
func keep(mi:Node,m:Mesh,t:Transform3D)->void:
    if not m:return
    var world:AABB=t*m.get_aabb()
    var dist:=world.get_center().distance_to(root.get_camera_3d().global_position)
    if dist>105.+world.size.length()*.5:return
    segment_candidates.append([mi,m,t,t.affine_inverse(),world])
func facade(east:bool)->void:
    var cam:=root.get_camera_3d()
    var range_x:=Vector2(1.,0.)
    var range_y:=Vector2(1.,0.)
    var area:=root.get_visible_rect().size
    var count:=0
    var fronts:=0
    for candidate in segment_candidates:
        var item:Node=candidate[0]
        if not str(item.name).begins_with("ME_Hongyi"):continue
        if str(item.name).begins_with("ME_Hongyi_East")!=east:continue
        var mesh:Mesh=candidate[1]
        var frame:Transform3D=candidate[2]
        for i in mesh.get_surface_count():
            var arr:Array=mesh.surface_get_arrays(i)
            var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
            for v in points:
                var point:=frame*v
                var uv:=cam.unproject_position(point)/area
                if east:uv.x=.5+(uv.x-.5)*9./16.
                range_x.x=minf(uv.x,range_x.x)
                range_x.y=maxf(uv.x,range_x.y)
                range_y.x=minf(uv.y,range_y.x)
                range_y.y=maxf(uv.y,range_y.y)
                count+=1
                if not cam.is_position_behind(point):fronts+=1
    var zone:="east_16_9" if east else "main_square"
    projection[zone]={"vertices":count,"in_front":fronts,"bounds":[range_x.x,range_y.x,range_x.y,range_y.y]}
    print("HONGYI ",zone," ",JSON.stringify(projection[zone]))
    ok(count>10000 and fronts==count,zone+" all tower vertices face player")
    ok(range_x.x>.035 and range_x.y<.965 and range_y.x>.035 and range_y.y<.94,zone+" full tower bounds in player crop")
    if east:return
    for label:Label3D in current_scene.signed_letters:
        if label.text in ["弘","毅","楼"]:flag_sign(label)
    ok(sign_count==3 and total_obstructed==0 and rays.size()==45,"all three letters in sight, no depth bypass")
func shore()->void:
    var cam:=root.get_camera_3d()
    var area:=root.get_visible_rect().size
    var origin:=cam.global_position
    var poly:=PackedVector2Array()
    for p in current_scene.north.manifest.water_rings.w55211814:poly.append(Vector2(p[0],p[1]))
    var level:float=current_scene.mirror.LEVEL
    for r in 10:
        for c in 17:
            var uv:=Vector2(.10+float(c)*.05,.41+float(r)*.025)
            var dir:=cam.project_ray_normal(uv*area)
            if dir.y>=-.001:continue
            var depth:float=(level-origin.y)/dir.y
            if depth<=3. or depth>=94.:continue
            var target:=origin+dir*depth
            if not Geometry2D.is_point_in_polygon(Vector2(target.x,target.z),poly):continue
            var blocker:=trace(target+dir*.04)
            water_candidates+=1
            water_samples.append([r,c,depth,blocker])
            if blocker.material=="lake":
                water_hits+=1
                water_rows[r]=true
    print("SHORE samples=",water_candidates," unobstructed=",water_hits," rows=",water_rows.size())
    ok(water_candidates>=15,"shore field intersects mapped lake at multiple depths")
    ok(water_hits>=10 and water_rows.size()>=2,"near water surface reachable in multiple rows")
    var camera_alt:Transform3D=current_scene.mirror.reflected_view(cam.global_transform)
    ok(absf(camera_alt.origin.y+cam.global_position.y-2.*level)<.0001 and camera_alt.basis.determinant()>.998,"mirrored camera height and handedness")
func run()->void:
    router=root.get_node_or_null("WutCampusHub")
    if change_scene_to_file("res://campus_hub/hub.tscn")!=OK:quit(1);return
    await scene_changed
    await ticks(8)
    for group in [["MEA",KEY_9],["YTN",KEY_0]]:
        var id:String=group[0]
        await tap(group[1])
        if not await wait_scene(id):quit(1);return
        if id=="YTN" and DisplayServer.get_name()=="headless":
            current_scene.set_process(false)
            current_scene.call("_release",false)
            await ticks(24)
        var cam:=root.get_camera_3d()
        print("CAMERA ",id," pos=",cam.global_position," heading=",-cam.global_basis.z," feet=",current_scene.player.position)
        var feet:=cam.unproject_position(current_scene.player.position)/root.get_visible_rect().size
        ok(not cam.is_position_behind(current_scene.player.position) and feet.y<.96 and feet.y>.75 and absf(feet.x-.5)<.03,id+" grounded actor in crop "+str(feet))
        collect(current_scene)
        if id=="MEA":
            facade(false)
            facade(true)
        else:shore()
        segment_candidates.clear()
        accel.clear()
        await hub_return(id)
    var output:=OS.get_environment("WUT_HUB_QA")
    if not output.is_empty():
        var f:=FileAccess.open(output.path_join("shore-sight.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify({"tower":projection,"letters":rays,"sample_rays":water_samples,"lake_hits":water_hits,"rows":water_rows.size(),"rendered":false}," "))
        f.close()
    print("END SHORE failures=",failures," checks=",checks)
    quit(0 if failures==0 else 1)
