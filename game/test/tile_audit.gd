extends SceneTree
## Full live fixture audit. Match the manifest against every registered Jolt shape
## in the two connected districts, keeping the exhibition on its own switchable body.
var checks:=0
var failures:=0
var site:Node3D
var cursors:Dictionary={}
var bad:Array=[]
var seen:=0
var stats:Dictionary={}
func _initialize()->void:call_deferred("run")
func check(flag:bool,note:String)->void:
    checks+=1
    if not flag:failures+=1
    print(("PASS " if flag else "FAIL ")+note)
func match_one(point:Vector3,angle:float,layer:int,group:String,size:Vector3,is_post:bool)->void:
    var key:=Vector3i(floori(point.x/80.),layer,floori(point.z/80.))
    var owner:StaticBody3D=site.exhibit_body if not group.is_empty() else site.collision_tiles.get(key)
    if not owner:
        bad.append(["missing_cell",key])
        return
    var i:int=cursors.get(owner,0)
    cursors[owner]=i+1
    if i>=owner.get_child_count():
        bad.append(["missing_fixture",key,i])
        return
    var shape:=owner.get_child(i) as CollisionShape3D
    var ok:=shape!=null and shape.is_inside_tree() and not shape.disabled
    ok=ok and shape.global_position.distance_to(point)<.0001 and shape.global_basis.is_equal_approx(Basis(Vector3.UP,angle))
    ok=ok and owner.collision_layer==(layer if group.is_empty() else 1) and owner.collision_mask==1
    if is_post:
        var c:=shape.shape as CylinderShape3D
        ok=ok and c!=null and is_equal_approx(c.radius,size.x) and is_equal_approx(c.height,size.y)
    else:
        var b:=shape.shape as BoxShape3D
        ok=ok and b!=null and b.size.is_equal_approx(size)
    if not ok and bad.size()<9:bad.append(["geometry_mismatch",key,i,point,shape.global_position])
    var row:=("post" if is_post else "box")+("_"+str(layer) if group.is_empty() else "_exhibit")
    stats[row]=stats.get(row,0)+1
    seen+=1
func run()->void:
    site=load("res://scripts/campus.gd").new()
    root.add_child(site)
    for i in 4:await physics_frame
    var data:Dictionary=site.manifest
    var boxes:int=data.boxes.size()
    var posts:int=data.posts.size()
    check(boxes==4527 and posts==5476 and data.tris.size()==50364,"pinned South 06 geometry manifest")
    var ground:=site.body.get_child(0) as CollisionShape3D
    var terrain:=ground.shape as ConcavePolygonShape3D
    var required:=PackedFloat32Array(data.tris).to_byte_array().to_vector3_array()
    check(site.body.get_child_count()==1 and ground.global_transform.is_equal_approx(Transform3D.IDENTITY) and not ground.disabled and terrain.backface_collision and terrain.get_faces()==required,"terrain triangle buffer and backface mode unchanged")
    for rec in data.boxes:
        var pos:=Vector3(rec[0][0],rec[0][1],rec[0][2])
        var size:=Vector3(rec[1][0],rec[1][1],rec[1][2])
        match_one(pos,rec[2],int(rec[3]),rec[4],size,false)
    for rec in data.posts:
        var pos:=Vector3(rec[0],rec[6]+rec[3]*.5,rec[1])
        match_one(pos,0.,int(rec[4]),rec[5],Vector3(rec[2],rec[3],0.),true)
    var shapes:=site.find_children("*","CollisionShape3D",true,false)
    check(shapes.size()==10004 and seen==10003 and bad.is_empty(),"all fixtures match centre, orientation, layer, dimensions and group "+str(bad))
    check(stats=={"box_1":3287,"box_2":1238,"box_exhibit":2,"post_1":5073,"post_2":375,"post_exhibit":28},"fixture histograms "+str(stats))
    var peak:=0
    var exact:=true
    for item:StaticBody3D in cursors:
        exact=exact and item.get_child_count()==cursors[item] and item.global_transform.is_equal_approx(Transform3D.IDENTITY)
        exact=exact and PhysicsServer3D.body_get_shape_count(item.get_rid())==cursors[item]
        peak=maxi(peak,cursors[item])
    check(exact and site.collision_tiles.size()==392 and cursors.size()==393 and peak==167,"392 populated static cells and one exhibition match PhysicsServer3D; peak "+str(peak))
    site.set_festival(false)
    check(not site.exhibit.visible and site.exhibit_body.collision_layer==0 and site.exhibit_body.get_child_count()==30,"all thirty temporary fixtures disabled together")
    site.set_festival(true)
    check(site.exhibit.visible and site.exhibit_body.collision_layer==1,"exhibition restored without geometry loss")
    var sample={"checks":checks,"failures":failures,"fixtures":shapes.size(),"ground_vertices":required.size(),"cells":site.collision_tiles.size(),"peak":peak,"per_type":stats}
    print("TILE_AUDIT ",JSON.stringify(sample))
    site.queue_free()
    for i in 3:await physics_frame
    quit(0 if failures==0 else 1)
