extends "res://test/route.gd"
## Instrument the original input driver; the player follows the Jolt body for every leg.
## No warp, engine-side repositioning, speed override or path interpolation is used.
var traces:=PackedFloat32Array()
var borders:=PackedVector2Array()
var targets:Array=[]
var contacts:Array=[]
var maps:Array=[]
var grades:Array=[]
var measured:Array=[]
var solids:Array=[]
var glyphs:Array=[]
var levels:Array=[]
var airtime:=0
var outside:=0
var peak_step:=0.
var low:=0.
var high:=0.
var below:=0
var sound_bad:=0
var checks:=0
var data:Dictionary
var space:PhysicsDirectSpaceState3D

func check(ok:bool,note:String)->void:
    checks+=1
    super.check(ok,note)

func tick(n=1)->void:
    for j in n:
        await get_tree().physics_frame
        var now:Vector3=p.position
        var flat:=Vector2(now.x,now.z)
        var step:=flat.distance_to(Vector2(last.x,last.z))
        distance+=step
        peak_step=maxf(peak_step,step)
        low=minf(low,now.y)
        high=maxf(high,now.y)
        if uptime>=22 and not p.is_on_floor():airtime+=1
        if now.y< -6. or (now.y< -.42 and not p.in_link()):falls+=1
        if now.y< -5.58:
            below+=1
            if root.sound.terrain(now)!=127:sound_bad+=1
        if not Geometry2D.is_point_in_polygon(flat,borders):outside+=1
        traces.append(now.x)
        traces.append(now.y)
        traces.append(now.z)
        traces.append(1. if p.is_on_floor() else 0.)
        last=now
        uptime+=1

func cast(a:Vector3,b:Vector3,mask:=1)->Dictionary:
    return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func tap(k:Key)->void:
    key(k,true)
    Input.flush_buffered_events()
    for j in 3:await get_tree().process_frame
    key(k,false)
    Input.flush_buffered_events()
    for j in 3:await get_tree().process_frame

func chart(label_text:String,tab:int)->void:
    await tap(KEY_M)
    var g=root.guide
    maps.append([label_text,g.tab,g._locate(p.position),p.in_link(),p.in_park()])
    check(g.tab==tab and g.page==2 and get_tree().paused,"M "+label_text+" "+g._locate(p.position))
    if label_text=="start":
        for id in [2,0,1]:
            await tap(KEY_L)
            var bulb:OmniLight3D=root.lighting.mini_lamps.back()
            var lit:bool=bulb.light_energy>.01
            grades.append([id,bulb.light_energy,root.lighting.dusk,root.lighting.night])
            check(id==root.lighting.period and lit==(id!=0) and (root.lighting.night>.96)==(id==2),"L period "+str(id))
        for status in [false,true]:
            await tap(KEY_F7)
            var mat:ShaderMaterial=root.campus.style_cache.granite
            check(root.lighting.cinematic==status and mat.get_shader_parameter("cinematic")==status,"F7 cinematic "+str(status))
    await tap(KEY_M)
    check(g.page==0 and not get_tree().paused,"return from map "+label_text)

func verify_floor()->void:
    var area:PackedVector2Array=p.north_area
    var drop:=PackedVector2Array()
    for q in data.open_ramp:drop.append(Vector2(q[0],q[1]))
    var count:=0
    var supported:=0
    # A 1.51 m lattice, incommensurate with both construction seams; headroom for the old +1 cm roof.
    for j in 161:
        for i in 196:
            var v:=Vector2(-665.658+i*1.51,72.976+j*1.51)
            if not Geometry2D.is_point_in_polygon(v,area) or Geometry2D.is_point_in_polygon(v,drop):continue
            var hit:=cast(Vector3(v.x,.026,v.y),Vector3(v.x,-.070,v.y))
            count+=1
            if not hit.is_empty() and absf(hit.position.y)<.018:supported+=1
            elif count-supported<=6:print("UNMATCHED ground ",v," hit ",hit.get("position","none"))
    measured.append(["sector-lattice",supported,count])
    check(count>21000 and supported==count,"at-grade probes "+str(supported)+"/"+str(count))
    # Ray through the unclad, open slope. A mistaken grade cap would return 0 instead of the ramp elevation.
    count=0
    supported=0
    var a:=Vector2(-504.10931268,273.60026310)
    var b:=Vector2(-538.44775798,316.56442992)
    for j in range(1,41):
        var v:=a.lerp(b,j*.023)
        var hit:=cast(Vector3(v.x,1.22,v.y),Vector3(v.x,-6.1,v.y))
        count+=1
        if not hit.is_empty() and hit.position.y< -3.11 and hit.position.y>= -5.69:supported+=1
        else:print("UNMATCHED ramp ",v," ",hit.get("position","none"))
    measured.append(["exposed-ramp",supported,count])
    check(supported==count,"ramp has no overhead cap "+str(supported)+"/"+str(count))
    var orig:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/layout.json"))
    var retained:=0
    for id in data.roof_ids:
        var row:Array=orig.boxes[int(id)]
        var center:=root.campus._v(row[0]) as Vector3
        var top:=cast(center+Vector3.UP*1.22,center)
        var underside:=cast(center+Vector3.DOWN*2.40,center)
        var bottom:=cast(center+Vector3.DOWN*2.40,center+Vector3.DOWN*6.10)
        if not top.is_empty() and not underside.is_empty() and not bottom.is_empty() and absf(top.position.y-.01)<.006 and absf(underside.position.y+1.30)<.006 and absf(bottom.position.y+5.65)<.006:
            retained+=1
        else:print("UNMATCHED plate ",id," ",top.get("position","")," ",underside.get("position","")," ",bottom.get("position",""))
    measured.append(["roof-top-ceiling-lower-lane",retained,data.roof_ids.size()])
    check(retained==30,"30 original plates, three heights "+str(retained)+"/30")
    var correct:=0
    var hits:=0
    var clear:=0
    var edge_cases:=[]
    for id in data.trim_rows:
        var before:Array=orig.boxes[int(id)]
        var idx:=int(id)
        for gone in root.campus.study.cut_rows:
            if int(gone)<int(id):idx-=1
        var after:Array=root.campus.manifest.boxes[idx]
        var base0:float=before[0][1]-.5*before[1][1]
        var base1:float=after[0][1]-.5*after[1][1]
        var finish:float=after[0][1]+.5*after[1][1]
        if absf(base0-base1)<.00001 and absf(finish+.65)<.00001 and after[3]==2.:correct+=1
        var c:=Vector3(after[0][0],-4.12,after[0][2])
        var side:=Vector3.BACK.rotated(Vector3.UP,after[2])*.77
        if not cast(c+side,c-side,2).is_empty():hits+=1
        c.y=1.24
        if cast(c+side,c-side,2).is_empty():clear+=1
        else:
            # At the very north lip a separate guard crosses the passage transversely, not along it.
            edge_cases.append(id)
    measured.append(["trimmed-and-retained",correct,hits,clear,edge_cases])
    check(correct==120 and hits==120 and clear>=116,"retained lower guards "+str(hits)+"; unobstructed upper samples "+str(clear))

func verify_colliders()->void:
    var count:=0
    var matches:=0
    for i in data.shapes.size():
        var row:Array=data.shapes[i]
        var core:=Vector3(row[0][0],row[0][1],row[0][2])
        var direction:=Vector3.BACK.rotated(Vector3.UP,row[2])
        var half:float=row[1][2]*.5
        var ray:=cast(core+direction*(half+.076),core-direction*(half+.076),int(row[3]))
        count+=1
        if not ray.is_empty() and absf(ray.position.distance_to(core)-half)<.022:matches+=1
        else:print("UNMATCHED barrier ",i," ",core," ",ray.get("position","none"))
    solids.append(["wall-bodies",matches,count])
    check(matches==count,"box normals: sign, fence, ramp edge and shells "+str(matches)+"/"+str(count))
    count=0
    matches=0
    for i in data.posts.size():
        var row:Array=data.posts[i]
        var core:=Vector3(row[0],row[6]+row[3]*.55,row[1])
        var r:float=row[2]
        var ray:=cast(core+Vector3.BACK*(r+.074),core-Vector3.BACK*(r+.074))
        count+=1
        if not ray.is_empty() and absf(ray.position.distance_to(core)-r)<.022:matches+=1
        else:print("UNMATCHED post ",i," ",core," ",ray.get("position","none"))
    solids.append(["posts",matches,count])
    check(matches==count,"column, bollard, trunk and lamp radii "+str(matches)+"/"+str(count))

func verify_letters()->void:
    var vec:=Vector3(data.swatch.U[0],0,data.swatch.U[1])
    var normal:=Vector3(data.swatch.V[0],0,data.swatch.V[1])
    var anchor:=Vector3(data.swatch.axis[0],0.,data.swatch.axis[1])
    var eye:Vector3=p.camera.global_position
    var spots:=[eye]
    for pair in [[-8.,5.],[-4.,7.],[0.,4.],[4.,7.],[8.,5.],[0.,11.]]:
        spots.append(anchor+vec*pair[0]+normal*pair[1]+Vector3.UP*1.68)
    var spelling:=""
    var frustum:=0
    var own_body:=0
    for figure in data.figures:
        spelling+=figure.glyph
        var seen:=0
        var count:=0
        for v in figure.front:
            var target:=Vector3(v[0],v[1],v[2])
            if p.camera.is_position_in_frustum(target):frustum+=1
            if cast(eye,target,5).is_empty():own_body+=1
            for from_point in spots:
                if (target-from_point).dot(normal)>0. and cast(from_point,target).is_empty():seen+=1
                count+=1
        glyphs.append([figure.glyph,seen,count])
        check(seen==count and count==70,"relief "+figure.glyph+" "+str(seen)+"/"+str(count))
    measured.append(["framing-spot",eye.x,eye.y,eye.z,frustum,own_body])
    check(spelling=="武汉理工大学" and frustum==60 and own_body==60,"six glyphs framed without player capsule "+str(frustum)+" "+str(own_body))

func challenge(wall:Vector2,axis:Vector2,stand:float,label_text:String)->void:
    var start:=Vector2(p.position.x,p.position.z)
    var normal:=axis.normalized()
    look(atan2(-normal.x,-normal.y),-.041)
    await tick(5)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    await tick(97)
    key(KEY_W,false)
    key(KEY_SHIFT,false)
    await tick(17)
    var contact:=Vector2(p.position.x,p.position.z)
    var gap:=normal.dot(wall-contact)
    contacts.append([label_text,start.x,start.y,contact.x,contact.y,gap,stand])
    check(contact.distance_to(start)>3. and absf(stand-gap)<.06 and p.is_on_floor(),"solid contact "+label_text+" %.4fm"%gap)
    await go(start.x,start.y,"retreat "+label_text)

func run(scene:Node)->void:
    root=scene
    p=root.player
    data=root.campus.district
    last=p.position
    space=p.get_world_3d().direct_space_state
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://ng08"
    DirAccess.make_dir_recursive_absolute(dir)
    for xz in root.campus.manifest.modes.plan.limits:borders.append(Vector2(xz[0],xz[1]))
    await tick(28)
    var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_ng08/walk.json"))
    var site=root.campus
    check(site.applied and site.gate_applied and site.models.size()==4 and site.north_models.size()==2,"independent gate + existing ML07 coexist")
    check(site.manifest.boxes.size()==4527-6+site.study.shapes.size(),"three additional rows retired")
    check(site.manifest.tris.size()==50364+int((site.study.floor_bytes+data.floor_bytes)/4.),"both new terrain sets in one physics shape")
    check(p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.043 and p.is_on_floor(),"north gate spawn on solid ground")
    check(root.lighting.period==1 and root.lighting.mini_lamps.size()==15,"golden hour and local highlights")
    verify_floor()
    verify_colliders()
    verify_letters()
    await chart("start",10)
    if "--ng08-checks" not in OS.get_cmdline_user_args():
        for j in range(1,route.size()):
            var target:Array=route[j]
            var ok:=await go(target[0],target[1],str(j)+" "+str(target[2]))
            targets.append([j,p.position.x,p.position.y,p.position.z,uptime,ok])
            if not ok:break
            if target[2]=="wall":
                var v:=Vector2(data.swatch.V[0],data.swatch.V[1])
                var o:=Vector2(data.swatch.axis[0],data.swatch.axis[1])
                await challenge(o+v*18.08,v,.9605,"marble front planter")
            if target[2]=="ramp-guard":
                var rail:Dictionary=data.rails.back()
                var center:=(Vector2(rail.a[0],rail.a[1])+Vector2(rail.b[0],rail.b[1]))*.5
                await challenge(center,center-Vector2(target[0],target[1]),.3875,"portal railing")
            if target[2] in ["upper","lower"]:
                var upper:bool=target[2]=="upper"
                var expect:=.010 if upper else -5.65
                var here:=Vector2(p.position.x,p.position.z)
                var error:=here.distance_to(Vector2(data.probe[0],data.probe[1]))
                levels.append([target[2],here.x,p.position.y,here.y,error,p.in_link(),p.in_park()])
                check(error<.22 and absf(p.position.y-expect)<.026 and p.in_link()!=upper and p.in_park()==upper,"shared XY "+target[2]+" height %.4f"%p.position.y)
                await chart(target[2],10 if upper else 3)
        check(targets.size()==route.size()-1 and maps.size()==3 and contacts.size()==2,"all 2-layer segments and contacts")
        check(airtime==0 and below>1800 and sound_bad==0 and falls==0 and peak_step<.128,"no jump, fall, teleport or grass audio below")
        check(distance>1910. and low< -5.63 and high<.19,"swept both levels")
        check(p.position.distance_to(Vector3(route[0][0],0.,route[0][1]))<.22,"loop closed at sign")
    var report:={"distance_m":distance,"ticks":uptime,"checks":checks,"failures":failures,"falls":falls,"outside_float":outside,"offground":airtime,"lowest":low,"highest":high,"max_step":peak_step,"below":below,"under_footstep_errors":sound_bad,"walls":solids,"targets":targets,"maps":maps,"contacts":contacts,"lighting":grades,"glyphs":glyphs,"measured":measured,"levels":levels,"renderer":DisplayServer.get_name(),"engine":Engine.get_version_info().string}
    var trace:=FileAccess.open(dir.path_join("trace.xyzf32"),FileAccess.WRITE)
    trace.store_buffer(traces.to_byte_array())
    trace.close()
    var result:=FileAccess.open(dir.path_join("walk.json"),FileAccess.WRITE)
    result.store_string(JSON.stringify(report))
    result.close()
    print("NG08 END failures=",failures," checks=",checks," legs=",targets.size()," m=",snappedf(distance,.001)," off=",airtime," outside_float=",outside)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
