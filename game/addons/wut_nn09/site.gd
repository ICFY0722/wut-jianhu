extends "res://addons/wut_nn08/site.gd"
## Only the optional NN09 scene changes the in-memory source manifest.
const ROAD:="res://addons/wut_nn09/"
var road:Dictionary={}
var fitted:=false
var approved_inputs:=false
var local_crops:=0
var road_mesh:Node

func _ready()->void:
    road=JSON.parse_string(FileAccess.get_file_as_string(ROAD+"spec.json"))
    approved_inputs=_road_check()
    if not approved_inputs:
        push_error("NN09 declined: pinned ancestral data or delta mismatched; keep the underlying scene.")
    super._ready()
    if not fitted:return
    var model:PackedScene=load(ROAD+"south.glb")
    road_mesh=model.instantiate()
    _style(road_mesh)
    add_child(road_mesh)

func _road_check()->bool:
    if road.get("version","")!="NN09" or road.get("shells",{}).size()!=2:return false
    for path in road.pins:
        if FileAccess.get_sha256("res://"+path)!=road.pins[path]:return false
    return FileAccess.get_sha256(ROAD+"contact.dat")==road.ao_sha256

func _build_physics()->void:
    if approved_inputs and nn_active and candidate_ok:
        # Match original manifest indices *before* either upstream script removes a row.
        # NN08 will reorder this union and pass it to NN07 for descending removal.
        for kind in road.tree_remove:
            var omit:Array=nn_data.remove_instances.get(kind,[])
            omit.append_array(road.tree_remove[kind])
            omit.sort()
            nn_data.remove_instances[kind]=omit
        nn_data.remove_posts.append_array(road.post_remove)
        nn_data.remove_posts.sort()
        nn_data.boxes.append_array(road.colliders)
        # The inherited map draws polygons, not navigation targets or building labels.
        for uid in road.shells:
            study.shells[uid]=road.shells[uid]
        fitted=true
    super._build_physics()

func _contact_crops()->void:
    if not fitted:
        super._contact_crops()
        return
    # Single upload from original R8 bytes, with three NN08 and two disjoint NN09 rectangles.
    var bytes:=FileAccess.get_file_as_bytes("res://world/shade.dat")
    var canvas:=Image.create_from_data(1680,2200,false,Image.FORMAT_R8,bytes)
    for layer in [[STUDY,study],[ROAD,road]]:
        var raw:=FileAccess.get_file_as_bytes(str(layer[0])+"contact.dat")
        for crop in layer[1].shade:
            var offset:=int(crop[4])
            var w:=int(crop[2])
            var h:=int(crop[3])
            var image:=Image.create_from_data(w,h,false,Image.FORMAT_R8,raw.slice(offset,offset+w*h))
            canvas.blit_rect(image,Rect2i(0,0,w,h),Vector2i(int(crop[0]),int(crop[1])))
            if layer[0]==STUDY:contact_count+=1
            else:local_crops+=1
    canvas.generate_mipmaps()
    ambient_field.update(canvas)
