extends "res://scripts/boxue_entry.gd"
## LX01 / 立心楼: a single recessed frontage in the normal NS scene.
## Photographic inference ONLY. Game-only sliding action, heights, treads and
## short original foyer. No real access claim. No new road or surface patch.
const LX_SOURCE:="res://art/site/nanhu_study.glb"
const LX_MESH:="res://addons/wut_lx01/LXShell.glb"
const LX_BASE_SHA:="9a13b408d9ff042a9b322f114b12440b3ff6da200caf22471f18198acc4cf05e"
const LX_SHA:="2c6dce604f4c7b91a454fd98bb00e01cd0fdc72eed474a8ebab8ef0196c1de4a"
const LX_LAYOUT:="c70b260af6361f5350b1e305d8cda7521d13c4086c1c6bc59166ea16660e01f5"
const LX_BX:="4d8a0310be60ce2d8c2d3243250daa1de2e3a85257d716e656d72b4fc1b11161"
const CENTER:=Vector3(-453.7855,0,337.6165)
const ANGLE:=PI+.0876313460631296
const AXES:=[-2.8583660361556245,4.098139256656859]
const LIP:=.276
const FRONT:=-1.10
const HALF_OPEN:=1.20
const LEAF_H:=2.57
const OUTER:=7.245
const ROW:=4471
const SEALED:=[
    [4464,[[-525.8505,14.54,374.109],[48.821351062348896,29.08,.225],1.5806127922198105]],
    [4467,[[-500.508,14.54,346.113],[19.218220886552658,29.08,.225],.2750075605124277]],
    [4470,[[-463.477,14.54,334.7425],[7.614988471664484,29.08,.225],-1.272587994319058]],
    [4471,[[-453.7855,14.54,337.6165],[17.244072506961594,29.08,.225],.0876313460631296]],
    [4472,[[-443.864,14.54,333.265],[7.707350942257219,29.08,.225],1.2130616414061424]],
    [4489,[[-526.0504903637781,1.505,374.11096326155365],[7.15,3.,.49],-1.5609798613699828]]]
const PARTS:=["LXFrame","LXStudy","LXLeaf0A","LXLeaf0B","LXLeaf1A","LXLeaf1B"]
var assembly:Node3D
var walls:=StaticBody3D.new()
func _proof(layout:Dictionary)->bool:
    if not layout.has("modes") or not layout.modes.has("nanhu_facades") or layout.modes.nanhu_facades.size()<7 or not layout.has("boxes"):return false
    var mark:Dictionary=layout.modes.nanhu_facades[6]
    if mark.get("osm",-1)!=850367637 or mark.get("label","")!="立心楼" or _v(mark.door).distance_to(Vector3(-526.310478,0.,374.113516))>.00031:return false
    for row:Array in SEALED:
        if not _match_box(layout.boxes,row):return false
    if not ResourceLoader.exists(LX_MESH) or not FileAccess.file_exists(LX_SOURCE):return false
    if FileAccess.get_sha256(LX_SOURCE)!=LX_BASE_SHA or FileAccess.get_sha256(LX_MESH)!=LX_SHA:return false
    if FileAccess.get_sha256("res://world/layout.json")!=LX_LAYOUT or FileAccess.get_sha256("res://scripts/boxue_entry.gd")!=LX_BX:return false
    var candidate:=load(LX_MESH) as PackedScene
    if candidate==null:return false
    assembly=candidate.instantiate() as Node3D
    if assembly==null:return false
    var all:=assembly.find_children("*","MeshInstance3D",true,false)
    if assembly is MeshInstance3D:all.append(assembly)
    if all.size()!=PARTS.size()+1:return false
    var seen:Dictionary={}
    for obj:MeshInstance3D in all:
        if obj.mesh==null or not obj.transform.is_equal_approx(Transform3D.IDENTITY) or seen.has(str(obj.name)):return false
        seen[str(obj.name)]=true
        if str(obj.name) in PARTS:
            var sz:=obj.mesh.get_aabb().size
            if str(obj.name).begins_with("LXLeaf") and (absf(sz.x-HALF_OPEN-.0835)>.012 or absf(sz.y-LEAF_H)>.012):return false
        elif obj.mesh.get_surface_count()!=7:return false
    for n:String in PARTS:
        if not seen.has(n):return false
    return true
func _span(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    _block(walls,Vector3(x0+x1,y0+y1,z0+z1)*.5,Vector3(x1-x0,y1-y0,z1-z0))
func prime(layout:Dictionary)->bool:
    if active:return false
    name="LXEntrance"
    if not _proof(layout):
        if is_instance_valid(assembly):assembly.free()
        walls.free()
        push_warning("LX01: unrecognized inputs. Stock closed shell retained.")
        return false
    position=CENTER
    rotation.y=ANGLE
    walls.name="LXStone"
    add_child(walls)
    for i in AXES.size():
        var gate:=Gate.new()
        gate.name="NorthA" if i==0 else "NorthB"
        var x:float=AXES[i]
        gate.position.x=x
        gate.spec={"label":"立心楼","threshold":FRONT,"deck":LIP,"half":HALF_OPEN,"height":LEAF_H,
            "top":3.386,"back":-7.26,"halfway":7.,
            "meshes":["LXFrame","LXStudy",PARTS[2+2*i],PARTS[3+2*i]],
            "lamps":[[0.,3.09,-2.777,4.94,0],[0.,3.055,-5.428,5.12,2]],
            "signs":[["LIXIN   /   FICTIONAL FOYER",-x,3.137,-7.224,.0036,"efe4ce",0.]] if i==0 else []}
        gate.add_child(gate.shell)
        add_child(gate)
        doors.append(gate)
    # Fixed glazed bays with two distinct closed rails. Non-walkable gaps
    # remain solid. All 4471 changes lie between the two original side returns.
    for pair:Array in [[-OUTER,AXES[0]-HALF_OPEN],[AXES[0]+HALF_OPEN,AXES[1]-HALF_OPEN],[AXES[1]+HALF_OPEN,OUTER]]:
        _span(pair[0],pair[1],-.01,LIP+LEAF_H,-1.345,-1.207)
    for x:float in AXES:
        for s:float in [-1.,1.]:
            var j:=x+s*(HALF_OPEN+.093)
            _span(j-.093,j+.093,.02,LIP+LEAF_H,-1.235,-.814)
    _span(-OUTER,OUTER,LIP+LEAF_H,3.47,-1.33,-.805)
    _span(-8.65,-OUTER,-.048,3.72,-1.273,.1125)
    _span(OUTER,8.65,-.048,3.72,-1.273,.1125)
    _span(-OUTER,OUTER,-.043,LIP,-7.69,-.78)
    _flight(walls,[-OUTER,OUTER,-.78,.135,.0,LIP])
    _span(-OUTER,OUTER,3.302,3.681,-7.69,-.010)
    _span(-OUTER,OUTER,LIP-.02,3.479,-7.69,-7.287)
    _span(-OUTER,-6.987,LIP-.02,3.46,-7.47,-1.241)
    _span(6.987,OUTER,LIP-.02,3.46,-7.47,-1.241)
    # Never renumber a row. Solid upper wall remains to its original top.
    var row:Array=layout.boxes[ROW]
    row[0]=[-453.7855,(29.08+3.376)*.5,337.6165]
    row[1]=[17.244072506961594,29.08-3.376,.225]
    active=true
    return true
func _ready()->void:
    super._ready()
    has_mixer=false
func take_geometry()->Node3D:
    return assembly
func finish(obj:Node)->void:
    super.finish(obj)
    # Close only the narrow shadow-line at each pocket. The matching moving
    # shape never crosses the meeting stile. No change to E / rail travel.
    for d:Gate in doors:
        for i in 2:
            var s:float=-1. if i==0 else 1.
            _block(d.pivots[i],Vector3(s*(HALF_OPEN*.5+.036),LEAF_H*.5,-.046),Vector3(.095,LEAF_H-.006,.112))
    for k:String in ["LXFrame","LXStudy"]:
        var item:=obj.find_child(k,true,false) as MeshInstance3D
        item.owner=null
        item.get_parent().remove_child(item)
        item.transform=Transform3D.IDENTITY
        add_child(item)
        if k=="LXFrame":
            var lens:=StandardMaterial3D.new()
            lens.resource_name="LXBlueGlass"
            lens.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            lens.cull_mode=BaseMaterial3D.CULL_DISABLED
            lens.albedo_color=Color(.137,.231,.291,.629)
            lens.roughness=.186
            lens.metallic=.19
            _glass(item,lens,lens)
