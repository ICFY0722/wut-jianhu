extends "res://test/campus_hub_qa.gd"
## Sight line diagnostic against runtime mesh triangles, independently of depth buffer and shader.
var segment_candidates:Array=[]
var accel:Dictionary={}
var rays:Array=[]
var plate_count:=0
var sign_count:=0
var total_obstructed:=0
func keep(mi:Node,m:Mesh,t:Transform3D)->void:
    if not m:return
    var bounds:=m.get_aabb()
    var world:=t*bounds
    var dist:float=world.get_center().distance_to(root.get_camera_3d().global_position)
    if dist>50.+world.size.length()*.5:return
    segment_candidates.append([mi,m,t,t.affine_inverse(),world])
func collect(scene:Node)->void:
    for inst:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
        if inst.is_visible_in_tree() and inst.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            keep(inst,inst.mesh,inst.global_transform)
    for inst:MultiMeshInstance3D in scene.find_children("*","MultiMeshInstance3D",true,false):
        if not inst.is_visible_in_tree() or not inst.multimesh:continue
        var m:=inst.multimesh
        var c:=m.visible_instance_count
        if c<0:c=m.instance_count
        for i in c:
            keep(inst,m.mesh,inst.global_transform*m.get_instance_transform(i))
func trace(to:Vector3)->Dictionary:
    var o:=root.get_camera_3d().global_position
    var nearest:={"gap":0.,"name":"none","material":"none","mesh":"none","role":"none","face":0}
    for row in segment_candidates:
        var bounds:AABB=row[4]
        if bounds.grow(.003).intersects_segment(o,to)==null:continue
        var m:Mesh=row[1]
        var item:Node=row[0]
        var inv:Transform3D=row[3]
        if not accel.has(m):accel[m]=m.generate_triangle_mesh()
        var tri:TriangleMesh=accel[m]
        if not tri:continue
        var h:=tri.intersect_segment(inv*o,inv*to)
        if h.is_empty():continue
        var pos:Vector3=row[2]*h.position
        var gap:=to.distance_to(pos)
        if gap<=nearest.gap:continue
        var mat:="?"
        var fid:int=h.get("face_index",-1)
        var idx:=fid*3
        for i in m.get_surface_count():
            var attrs:Array=m.surface_get_arrays(i)
            var n:int=attrs[Mesh.ARRAY_INDEX].size() if attrs[Mesh.ARRAY_INDEX]!=null else attrs[Mesh.ARRAY_VERTEX].size()
            if idx<n:
                var material=m.surface_get_material(i)
                if material:mat=material.resource_name
                break
            idx-=n
        nearest={"gap":snappedf(gap,.001),"name":str(item.name),"material":mat,"mesh":m.resource_name,"role":str(item.get_parent().name),"face":fid}
    return nearest
func flag_sign(label:Label3D)->void:
    var cam:=root.get_camera_3d()
    var center:=label.global_position
    var face:=label.global_basis.z.dot((cam.global_position-center).normalized())
    var w:=label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
    var h:=label.pixel_size*label.font_size
    print("LETTERING ",label.text,"  width_m=",w," face=",face," at=",center)
    var n:=0
    for u:float in [-.42,-.21,0.,.21,.42]:
        for v:float in [-.18,0.,.18]:
            var pt:=center+label.global_basis.x*w*u+label.global_basis.y*h*v
            var q:=trace(pt)
            if q.gap>.002:
                print("  hit ",u," ",v," ",q)
                n+=1
            rays.append([label.text,u,v,q])
    sign_count+=1
    total_obstructed+=n
    ok(n==0 and face>.47 and not label.no_depth_test,label.text+" facing and 15 raw mesh sight lines")
    if label.has_meta("hub04_tablet"):
        plate_count+=1
        var plate:MeshInstance3D=label.get_parent().get_node(str(label.get_meta("hub04_tablet")))
        var behind:=center-label.global_basis.z*.1
        var tri:=plate.mesh.generate_triangle_mesh()
        var impact:=tri.intersect_segment(plate.to_local(center),plate.to_local(behind))
        var clearance:=0. if impact.is_empty() else center.distance_to(plate.to_global(impact.position))
        ok(clearance>.004 and clearance<.016,"letters mounted on plate; clearance %.4f m"%clearance)
func measure_dome()->void:
    var camera:=root.get_camera_3d()
    var count:=0
    var n:=0
    var minimum_y:=1.
    var min_x:=1.
    var max_x:=.0
    var in_front:=true
    for candidate in segment_candidates:
        var item:Node=candidate[0]
        if not str(item.name).contains("w1216414494"):continue
        var mesh:Mesh=candidate[1]
        var frame:Transform3D=candidate[2]
        for i in mesh.get_surface_count():
            var mat:=mesh.surface_get_material(i)
            if not mat or mat.resource_name!="skyglass":continue
            var arr:Array=mesh.surface_get_arrays(i)
            var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
            var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
            count+=int(indices.size()/3)
            for v in vertices:
                var pt:=frame*v
                var uv:=camera.unproject_position(pt)/root.get_visible_rect().size
                in_front=in_front and not camera.is_position_behind(pt)
                minimum_y=minf(minimum_y,uv.y)
                min_x=minf(min_x,uv.x)
                max_x=maxf(max_x,uv.x)
                n+=1
    print("SKYGLASS triangles=",count," vertices=",n," minimum_top_margin=",minimum_y," horizontal=",min_x,"..",max_x)
    ok(count==722 and n>300 and in_front,"all imported dome glass vertices face active camera")
    ok(minimum_y>=.035 and min_x>=.025 and max_x<.98,"dome bounding projection within conservative square crop")
func run()->void:
    router=root.get_node_or_null("WutCampusHub")
    if router==null:quit(1);return
    if change_scene_to_file("res://campus_hub/hub.tscn")!=OK:quit(1);return
    await scene_changed
    await ticks(8)
    for group in [["MWL",KEY_6],["MEF",KEY_7],["YTS",KEY_8]]:
        var id:String=group[0]
        await tap(group[1])
        if not await wait_scene(id):quit(1);return
        if id=="YTS":
            current_scene.set_process(false)
            current_scene.call("_release",false)
            await ticks(24)
        print("SITE ",id," camera=",root.get_camera_3d().global_position)
        var cam:=root.get_camera_3d()
        var feet:Vector2=cam.unproject_position(current_scene.player.position)/root.get_visible_rect().size
        ok(feet.y<.963 and feet.y>.75 and absf(feet.x-.5)<.03,id+" projected sole clearance "+str(1.-feet.y))
        collect(current_scene)
        print("INSTANCE_COUNT ",segment_candidates.size())
        if id!="YTS":
            for item:Label3D in current_scene.find_children("*","Label3D",true,false):
                if item.text.strip_edges() in ["图 书 馆","武汉理工大学","人行  ·  非机动车","马房山东院"]:
                    flag_sign(item)
        else:
            measure_dome()
            var glass_intersections:=0
            var outside:=0
            for u:float in [-4.,-2.,.0,2.,4.]:
                for v:float in [17.0,19.,21.,22.,23.23]:
                    var target:=Vector3(19.787,v,674.672)+root.get_camera_3d().global_basis.x*u
                    var hit:=trace(target)
                    var size:=root.get_visible_rect().size
                    var frame:=root.get_camera_3d().unproject_position(target)/size
                    if hit.material=="skyglass":glass_intersections+=1
                    if hit.name not in ["w1216414494","none"]:outside+=1
                    rays.append(["dome",u,v,hit])
            ok(glass_intersections>=8 and outside==0,"no unrelated mesh before target; skyglass rays "+str(glass_intersections))
        segment_candidates.clear()
        accel.clear()
        await hub_return(id)
    ok(sign_count==6 and plate_count==2 and total_obstructed==0,"all six tested labels and both asymmetric canopy mounts")
    ok(rays.size()==115,"90 sign plus 25 planetarium segment samples")
    var out:=OS.get_environment("WUT_HUB_QA")
    if not out.is_empty():
        DirAccess.make_dir_recursive_absolute(out)
        var f:=FileAccess.open(out.path_join("optics-ray.json"),FileAccess.WRITE)
        f.store_string(JSON.stringify(rays,"  "))
        f.close()
    print("END SIGHT failures=",failures," checks=",checks," rays=",rays.size())
    quit(0 if failures==0 else 1)
