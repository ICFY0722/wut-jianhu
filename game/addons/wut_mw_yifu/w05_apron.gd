extends RefCounted
## W05: short West apron activation over the already-drawn northern pedestrian paving.
## This is not a crossing or a connection to the plaza island; no route/portal points are added.
const SITE_Y:="res://addons/wut_mw_yifu/site.gd"
const SITE_B:="res://addons/wut_mw_luoying/site.gd"
const STREET:="res://addons/wut_mw_yifu/yifu_street.glb"
const LIBRARY:="res://addons/wut_mw_library/scene.json"
const YIFU:="res://addons/wut_mw_yifu/delta.json"
const LUOYING:="res://addons/wut_mw_luoying/delta.json"
const STREET_SHA:="f5a79db16f08b1e6e6a5681f73c88b0612811d455a5ff589c5ce9a421cfa8709"
const LIBRARY_SHA:="6ccd770c5e3dc9dad3e03d401b39fd7c3c2556fecb637d93053247bf787e8576"
const YIFU_SHA:="8e670b1ebf1de8488f2657862ca4f20eade7c75e64b78df5999947ba0a89525c"
const LUOYING_SHA:="7349cac6c10c8ca8088489c095fd442ac7ef38fdda6638aa08e292487064acb3"
const OLD_WALL:=[[206.5,2.25,-62.5],[23.055,4.5,.16],1.5707963]
const OLD_SEAM_TRIANGLE:=[96.,0.,-211.,206.5,0.,-74.,206.5,0.,-51.]
const NEAR_S:=Vector2(206.50,-68.64)
const NEAR_N:=Vector2(206.50,-70.74)
const FAR_S:=Vector2(210.25,-69.23)
const FAR_N:=Vector2(210.25,-71.33)
# Explorer sees layers 1 and 2; its camera casts only against 1.
# Layer-1 lens backing is *outside* both old and new contact floor.
const WALK_GUARD:="W05ApronWalkGuard"
const VIEW_BACKING:="W05ApronViewBacking"
const LENS_START_X:=206.75
const LENS_STOP_X:=212.20
const LENS_MARGIN:=1.65

func _pin(file:String, checksum:String)->bool:
    return FileAccess.file_exists(file) and FileAccess.get_sha256(file)==checksum

func _split_old_wall(z0:float,z1:float)->Array:
    return [[206.5,2.25,(z0+z1)*.5],[z1-z0,4.5,.16],1.5707963]

func _bound(a:Vector2,b:Vector2)->Array:
    var c:=(a+b)*.5
    var v:=b-a
    # Slight end overlap closes box corners; top and width match adjacent stock boundary.
    return [[c.x,2.25,c.y],[v.length()+.075,4.5,.16],atan2(-v.y,v.x)]

func _ground_point(p:Vector2)->Array:
    return [p.x,0.,p.y]

func _lens(x:float, north:bool)->Vector2:
    var u:=(x-NEAR_N.x)/(FAR_N.x-NEAR_N.x)
    var z:=lerpf(NEAR_N.y,FAR_N.y,u)-LENS_MARGIN if north else lerpf(NEAR_S.y,FAR_S.y,u)+LENS_MARGIN
    return Vector2(x,z)

func _volume(rows:Array,tag:String,layer:int)->StaticBody3D:
    var body:=StaticBody3D.new()
    body.name=tag
    body.collision_layer=layer
    body.collision_mask=0
    for row:Array in rows:
        var shape:=BoxShape3D.new()
        shape.size=Vector3(row[1][0],row[1][1],row[1][2])
        var c:=CollisionShape3D.new()
        c.shape=shape
        c.position=Vector3(row[0][0],row[0][1],row[0][2])
        c.rotation.y=row[2]
        body.add_child(c)
    return body

func prepare(site:Dictionary,site_path:String, owner:Node3D)->bool:
    if not is_instance_valid(owner) or not owner.is_inside_tree():return false
    if owner.has_node(WALK_GUARD) or owner.has_node(VIEW_BACKING):return false
    if site_path not in [SITE_Y,SITE_B]:return false
    if not _pin(LIBRARY,LIBRARY_SHA) or not _pin(YIFU,YIFU_SHA):return false
    if site_path==SITE_B and not _pin(LUOYING,LUOYING_SHA):return false
    if not _pin(STREET,STREET_SHA) or not ResourceLoader.exists(STREET,"PackedScene"):return false
    var wall_index:=7 if site_path==SITE_Y else 19
    var edge_index:=6 if site_path==SITE_Y else 12
    var polygon_n:=15 if site_path==SITE_Y else 27
    if site.get("zone_origin_xz_m")!=[256.,-1024.]:return false
    if not site.get("colliders") is Array or not site.get("floor_triangles") is Array or not site.get("play_polygon_local_xz") is Array:return false
    var old:Array=site.colliders
    var floor:Array=site.floor_triangles
    var polygon:Array=site.play_polygon_local_xz
    if old.size()<=wall_index or old[wall_index]!=OLD_WALL or old.count(OLD_WALL)!=1:return false
    if floor.slice(63,72)!=OLD_SEAM_TRIANGLE:return false
    if polygon.size()!=polygon_n or polygon.slice(edge_index,edge_index+2)!=[[206.5,-51.],[206.5,-74.]]:return false
    var replacement:=old.slice(0,wall_index)
    replacement.append(_split_old_wall(-74.0275,NEAR_N.y))
    replacement.append(_split_old_wall(NEAR_S.y,-50.9725))
    replacement.append_array(old.slice(wall_index+1))
    var new_floor:=floor.duplicate()
    for point:Vector2 in [NEAR_S,FAR_S,FAR_N,NEAR_S,FAR_N,NEAR_N]:
        new_floor.append_array(_ground_point(point))
    var new_polygon:=polygon.slice(0,edge_index+1)
    for point:Vector2 in [NEAR_S,FAR_S,FAR_N,NEAR_N]:
        new_polygon.append([point.x,point.y])
    new_polygon.append_array(polygon.slice(edge_index+1))
    # Purely virtual walk limits belong to layer 2 and still block the existing actor mask 3.
    var walk:=_volume([_bound(NEAR_N,FAR_N),_bound(FAR_N,FAR_S),_bound(FAR_S,NEAR_S)],WALK_GUARD,2)
    var rear_n:=_lens(LENS_START_X,true)
    var rear_s:=_lens(LENS_START_X,false)
    var stop_n:=_lens(LENS_STOP_X,true)
    var stop_s:=_lens(LENS_STOP_X,false)
    # This volume prevents camera travel into distant ground; none of these boxes touches any floor.
    var backing:=_volume([_bound(rear_n,stop_n),_bound(stop_n,stop_s),_bound(stop_s,rear_s)],VIEW_BACKING,1)
    owner.add_child(walk)
    owner.add_child(backing)
    site.colliders=replacement
    site.floor_triangles=new_floor
    site.play_polygon_local_xz=new_polygon
    return true
