extends RefCounted
## Proposed optional N/12 visual only. This adapter is not installed in Hub32.
const ASSET:="res://addons/wut_gate2/gate2_exterior.glb"
const HOLDER:="Gate2Exterior_N12"
const MODEL_SHA:="40192263ba752c6ad62d64230261e51cbf1abfed54c4409476cd499769e39bf1"
const SOURCE_PINS:={
    "res://world/layout.json":"c70b260af6361f5350b1e305d8cda7521d13c4086c1c6bc59166ea16660e01f5",
    "res://addons/wut_nn/patch.json":"b1ed5c4d0ce751f2640bbb43b80960d01109bb35ff012639091b61c69c573640",
    "res://addons/wut_nn/boulevard.glb":"ad1ad87293c3b255e16897eed4f6dbcf5c9223bc725f1be4275644241846cc02",
    "res://nn07.tscn":"b97f3ebe674e961ebd611c8cacac212938d4f74c2e52a4cdbd34954f0fa4c56e"
}
const POSE:=Vector3(101.37,.022,-318.888)
const YAW:=.02489795136240409

func scope_ok(atlas_id:String,path:String,nn_active:bool)->bool:
    return atlas_id=="NN7" and path=="res://nn07.tscn" and nn_active

func _pinned(path:String,expected:String)->bool:
    return FileAccess.file_exists(path) and FileAccess.get_sha256(path)==expected

func _geometry_only(tree:Node)->bool:
    if tree.get_script()!=null or tree.get_class() not in ["Node3D","MeshInstance3D"]:return false
    for n:Node in tree.get_children():
        if not _geometry_only(n):return false
    return true

func mount(scene:Node3D,campus:Node3D,atlas_id:String)->bool:
    if not is_instance_valid(scene) or not is_instance_valid(campus) or not scene.is_ancestor_of(campus):return false
    if not scope_ok(atlas_id,scene.scene_file_path,campus.get("nn_active")==true):return false
    if campus.has_node(HOLDER):return false
    for p:String in SOURCE_PINS:
        if not _pinned(p,SOURCE_PINS[p]):return false
    if not _pinned(ASSET,MODEL_SHA) or not ResourceLoader.exists(ASSET,"PackedScene"):return false
    var model:PackedScene=load(ASSET)
    if model==null:return false
    var art:Node=model.instantiate()
    if not _geometry_only(art):
        art.free()
        return false
    var root:=Node3D.new()
    root.name=HOLDER
    root.position=POSE
    root.rotation.y=YAW
    root.add_child(art)
    campus.add_child(root)
    return true
