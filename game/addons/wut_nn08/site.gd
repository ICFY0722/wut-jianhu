extends "res://addons/wut_nn/campus.gd"
## Overlay is applied during the original NN07 in-memory manifest build, never on disk.
const STUDY:="res://addons/wut_nn08/"
var study:Dictionary={}
var applied:=false
var additions:Dictionary={}
var contact_count:=0
var candidate_ok:=false

func _ready()->void:
    study=JSON.parse_string(FileAccess.get_file_as_string(STUDY+"spec.json"))
    candidate_ok=_check_baseline()
    if not candidate_ok:
        push_error("NN08 disabled: pinned NN07/Hub10 data differ. Loading original NN07 only.")
    super._ready()
    if not applied:return
    _contact_crops()
    for key in ["courtyard","backdrop"]:
        var model:PackedScene=load(STUDY+key+".glb")
        var element:=model.instantiate()
        _style(element)
        add_child(element)
        additions[key]=element

func _check_baseline()->bool:
    if study.get("version","")!="NN08":return false
    for name_in in ["world/layout.json","addons/wut_nn/patch.json","world/shade.dat","world/ground.dat"]:
        if FileAccess.get_sha256("res://"+name_in)!=study.pins[name_in]:return false
    return FileAccess.get_sha256(STUDY+"contact.dat")==study.ao_sha256

func _build_physics()->void:
    if candidate_ok and nn_active:
        # NN07 removes indices in descending order. Unite the two *pre-edit* index sets first.
        for species in study.tree_remove:
            var omit:Array=nn_data.remove_instances.get(species,[])
            omit.append_array(study.tree_remove[species])
            omit.sort()
            nn_data.remove_instances[species]=omit
        nn_data.remove_posts.append_array(study.post_remove)
        nn_data.remove_posts.sort()
        nn_data.boxes.append_array(study.colliders)
        nn_data.porch_lights.append_array(study.porch)
        applied=true
    super._build_physics()

func _contact_crops()->void:
    # Crop coordinates use the original shader's own UV origin, not the independent step grid.
    var raw:=FileAccess.get_file_as_bytes("res://world/shade.dat")
    var base:=Image.create_from_data(1680,2200,false,Image.FORMAT_R8,raw)
    var local:=FileAccess.get_file_as_bytes(STUDY+"contact.dat")
    for rect in study.shade:
        var start:=int(rect[4])
        var w:=int(rect[2])
        var h:=int(rect[3])
        var patch_image:=Image.create_from_data(w,h,false,Image.FORMAT_R8,local.slice(start,start+w*h))
        base.blit_rect(patch_image,Rect2i(0,0,w,h),Vector2i(int(rect[0]),int(rect[1])))
        contact_count+=1
    base.generate_mipmaps()
    ambient_field.update(base)
