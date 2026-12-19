extends "res://addons/wut_ml07/site.gd"
## Work exclusively on the freshly loaded dictionaries. Never rewrite the original layout or ML07.
const NG:="res://addons/wut_ng08/"
var district:Dictionary={}
var gate_applied:=false
var gate_valid:=false
var north_models:Dictionary={}

func _ready()->void:
    var raw=JSON.parse_string(FileAccess.get_file_as_string(NG+"district.json"))
    if raw is Dictionary:district=raw
    gate_valid=_check_ng()
    if not gate_valid:push_error("NG08: missing or incompatible north gate. Retaining the previous boundary.")
    super._ready()
    if not gate_applied:return
    for tag in district.models:
        var packed:PackedScene=load(NG+tag+".glb")
        var obj:=packed.instantiate()
        _style(obj)
        add_child(obj)
        north_models[tag]=obj

func _check_ng()->bool:
    if district.get("version","")!="NG08-R1":return false
    for item in ["world/layout.json","world/park_ground.dat","world/walkers.json","addons/wut_ml07/spec.json"]:
        if FileAccess.get_sha256("res://"+item)!=district.pins[item]:return false
    if FileAccess.get_sha256(NG+"ground.dat")!=district.floor_sha:return false
    if FileAccess.get_sha256(NG+"foot.dat")!=district.foot.sha:return false
    for tag in ["xiongchu","approach"]:
        if not ResourceLoader.exists(NG+tag+".glb"):return false
    return district.trim_rows.size()==120 and district.cut_rows==[1227.,1226.,1102.] and district.roof_ids.size()==30

func _merge()->bool:
    if not gate_valid or not validated:return false
    if study.get("version","")!="ML07":return false
    for k in study.prior_count:
        if manifest[k].size()!=int(study.prior_count[k]):return false
    var patch:=FileAccess.get_file_as_bytes(NG+"ground.dat")
    if patch.size()!=int(district.floor_bytes) or patch.size()%36!=0:return false
    if FileAccess.get_file_as_bytes(ROOT_ML+"ground.dat").size()!=int(study.floor_bytes):return false
    for id in district.trim_rows:
        var wall:Array=manifest.boxes[int(id)]
        if wall[3]!=2. or wall[1][1]<9.26 or id in district.roof_ids or id in district.cut_rows:return false
    for k in district.removed_props:
        for id in district.removed_props[k]:
            if int(id)>=manifest.instances[k].size() or id in study.removed_props.get(k,[]):return false
    # These are all indexed in the same original coordinate frame, before any remove_at().
    for id in district.trim_rows:
        var wall:Array=manifest.boxes[int(id)]
        var low:=float(wall[0][1])-.5*float(wall[1][1])
        wall[0][1]=(low+district.trim_top)*.5
        wall[1][1]=district.trim_top-low
    study.cut_rows.append_array(district.cut_rows)
    study.cut_rows.sort()
    study.cut_rows.reverse()
    study.shapes.append_array(district.shapes)
    study.new_posts.append_array(district.posts)
    study.spots.append_array(district.spots)
    for k in district.removed_props:
        if not study.removed_props.has(k):study.removed_props[k]=[]
        study.removed_props[k].append_array(district.removed_props[k])
        study.removed_props[k].sort()
    for k in district.new_props:
        if not study.new_props.has(k):study.new_props[k]=[]
        study.new_props[k].append_array(district.new_props[k])
    study.next_limits=district.zone
    manifest.tris.append_array(Array(patch.to_float32_array()))
    study.prior_count.tris=manifest.tris.size()
    manifest.modes.ng08=district
    return true

func _build_physics()->void:
    var merged:=_merge()
    super._build_physics()
    gate_applied=merged and applied
    if gate_applied:
        manifest.modes.park.play[2]=-370.545
    elif gate_valid:push_error("NG08: original input no longer matched; north merge refused.")
