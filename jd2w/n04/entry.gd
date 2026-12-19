extends Node3D
## N04e authoring witness. Default OFF, no saved state or project integration.
const NAME_:="N04e_only"
const FRONT:=2.095
const TITLE:="门内为游戏设计"
const XFORM:=Transform3D(Basis(Vector3.UP,.032783281464725346),Vector3(56.2305,0.,35.014))
var inv:=XFORM.affine_inverse()
const AX:=-1.035
const HALF:=.949
const TOP:=2.447
const OLD_WIDTH:=20.160819451912065
const FONT:=preload("res://ui/campus.ttf")
const HASHES:={
    "project.godot":"f5dcffe4dc3287e316904cc9ab3d06f9d4d2e80c41c5c21a35c6f1322cafade6",
    "main.tscn":"6d803521605e4be15a6f29d825fb8809c49cfd14c1f0caef0bee72e550c283cd",
    "world/layout.json":"c70b260af6361f5350b1e305d8cda7521d13c4086c1c6bc59166ea16660e01f5",
    "art/site/architecture_n03.glb":"99deddf61bbf672ae254dea1e243be44153304c486a862796de6b05c2ac690df",
    "art/site/architecture.glb":"9ccc2aa596f567ae3837f3d5ff314a768f872e7dbe73f701cbb50df82ce6c311",
    "art/site/streets.glb":"85d4fb00b954b3b256bfc861c69eb24482d2ee959536109600c8c9c4fec0c7bd",
    "scripts/campus.gd":"c021708fc47262b42b788e81718c3cf74aa11dc0fe4481824010399edfa270b3",
    "scripts/yayuan_entry.gd":"6189185c923232f9513ca94d16aedd8cc87eb8d892b4e69ec58804f99c6afe8f",
    "scripts/main.gd":"ad52d9ad33fef4bba38485b89465dc308a3e744f172e94bf65dadebf1bdab0f6",
    "addons/wut_wtz01/site.gd":"1244572e54ec92b45b80237084402cd50f03ead22f938f920f54227a04214891",
    "scripts/explorer.gd":"281b19db416614962874cf194ec5e065306fcf3fa1c251d06d3f6d1727fcb292",
    "scripts/guide.gd":"0a323d74cefb15281b9535aa62e61ee6aeef1901c4040bf457c6e5a6d5d25667"}
var s:Node3D
var shell:MeshInstance3D
var recess:MeshInstance3D
var arc:CollisionShape3D
var old_wall:CollisionShape3D
var old_meshes:Array[ArrayMesh]=[]
var old_mats:Array=[]
var old_arc:ConcavePolygonShape3D
var portal:CollisionShape3D
var new_meshes:Array[ArrayMesh]=[]
var planned:ConcavePolygonShape3D
var leaves:Array[Node3D]=[]
var data:Dictionary={}
var why:=""
var active:=false
var open_target:=false
var phase:=0.
var uses:=0
var skipped_close:=0
var source_wall_id:=0
func already():return active or not is_instance_valid(s) or s.has_node(NAME_)
func bad(reason:String)->bool:why=reason;return false
func check_input(scene:Node3D,hub:Node)->bool:
    if Array(OS.get_cmdline_user_args())!=["--n04-private"]:return bad("requires exact private opt-in")
    if not is_instance_valid(scene):return bad("scene")
    if scene.has_node(NAME_):return bad("occupied")
    if not is_instance_valid(hub) or hub!=scene.get_tree().root.get_node_or_null("WutCampusHub") or hub.active_id!="NN" or hub.busy or scene!=scene.get_tree().current_scene or scene.scene_file_path!="res://main.tscn" or scene.testing:return bad("authoritative Atlas1")
    if Engine.get_version_info().hash!="6b1d9928daae3867beddb1110a99468b4b09cf34" or Engine.get_version_info().string!="4.8-stable (official)":return bad("different native import engine")
    for key in HASHES:
        if FileAccess.get_sha256("res://"+key)!=HASHES[key]:return bad("expected 17:44 SHA "+key)
    s=scene
    return true
func get_overrides(host:MeshInstance3D)->Array[Material]:
    var m:Array[Material]=[]
    for i in host.mesh.get_surface_count():m.append(host.get_surface_override_material(i))
    return m
func get_outline()->bool:
    shell=s.campus.get_node_or_null("architecture_n03/architecture")
    if not is_instance_valid(shell) or not shell.is_visible_in_tree() or not shell.global_transform.is_equal_approx(Transform3D.IDENTITY):return bad("base host")
    var w:Node3D=shell.get_node_or_null("N04WestWing")
    if not is_instance_valid(w) or not w.global_transform.is_equal_approx(XFORM) or w.get_child_count()!=2:return bad("N04 dedicated host")
    recess=w.get_node_or_null("N04SouthRecess")
    arc=w.get_node_or_null("N04Arcade/CollisionShape3D")
    if not is_instance_valid(recess) or not is_instance_valid(arc) or not recess.global_transform.is_equal_approx(XFORM) or not arc.global_transform.is_equal_approx(XFORM) or recess.layers!=1 or shell.layers!=1 or not (arc.shape is ConcavePolygonShape3D) or arc.disabled:return bad("original recess support/clip hosts")
    if not (shell.mesh is ArrayMesh and recess.mesh is ArrayMesh) or shell.mesh.get_surface_count()!=5 or recess.mesh.get_surface_count()!=7:return bad("original arrays")
    var phys:StaticBody3D=s.campus.get_node_or_null("Structures_0_1_0")
    if not is_instance_valid(phys) or not phys.global_transform.is_equal_approx(Transform3D.IDENTITY) or phys.collision_layer!=1 or not arc.get_parent().collision_layer==1:return bad("original box and arcade body")
    var count:=0
    for ch in phys.get_children():
        if not (ch is CollisionShape3D and ch.shape is BoxShape3D):continue
        if ch.position.distance_to(Vector3(56.2305,12.975,35.014))>.00007:continue
        if ch.shape.size.distance_to(Vector3(OLD_WIDTH,25.95,.22))>.00007 or absf(angle_difference(ch.rotation.y,-3.108809372125068))>.00005:return bad("different original wall")
        old_wall=ch;count+=1
    if count!=1 or old_wall.disabled:return bad("exactly one active source wall")
    source_wall_id=old_wall.get_instance_id()
    old_meshes=[shell.mesh,recess.mesh]
    old_mats=[get_overrides(shell),get_overrides(recess)]
    old_arc=arc.shape
    if not old_mats[0][1] or not old_mats[1][5] or old_mats[0][1].resource_name!=&"cladding" or old_mats[1][5].resource_name!=&"brick":return bad("original active style slots")
    for c in TITLE:
        if not FONT.has_char(c.unicode_at(0)):return bad("label glyph missing")
    return true
func check_floor()->bool:
    var world:PhysicsDirectSpaceState3D=s.get_world_3d().direct_space_state
    for x:float in [-1.80,AX,-.28]:
        for z:float in [3.6,2.45,2.2,2.13,1.3,.42,0.,-.4,-1.2,-1.95,-2.54]:
            var ray:=PhysicsRayQueryParameters3D.create(XFORM*Vector3(x,1.05,z),XFORM*Vector3(x,-.13,z),1)
            var hit:=world.intersect_ray(ray)
            if hit.is_empty() or absf(hit.position.y)>.0025 or hit.normal.y<.999 or hit.collider!=s.campus.body:return bad("no exact continuous pre-existing ground at "+str([x,z]))
    return true
func mount(scene:Node3D,hub:Node)->bool:
    if not check_input(scene,hub) or not get_outline() or not check_floor():return false
    var cutter_class:=load(get_script().resource_path.get_base_dir()+"/cut.gd") as Script
    if not is_instance_valid(cutter_class) or not cutter_class.can_instantiate():return bad("private mesh cut not loadable")
    var splitter:RefCounted=cutter_class.new()
    var base_new:ArrayMesh=splitter.mesh(old_meshes[0],inv,"base")
    if not base_new:return bad("base guards: "+splitter.why)
    var recess_new:ArrayMesh=splitter.mesh(old_meshes[1],Transform3D.IDENTITY,"recess")
    if not recess_new:return bad("recess guards: "+splitter.why)
    planned=splitter.collision_cut(old_arc)
    if not planned:return bad(splitter.why)
    data=splitter.atlas
    new_meshes=[base_new,recess_new]
    name=NAME_
    transform=XFORM
    # Prepare parts entirely disconnected before moving the two old arrays or
    # anything physical. A geometry/input refusal never reaches commit.
    build()
    scene.add_child(self)
    use_meshes(new_meshes,old_mats)
    arc.shape=planned
    old_wall.disabled=true
    active=true
    why="localized"
    return true
func use_meshes(set_:Array[ArrayMesh],mats:Array)->void:
    for j in 2:
        var t:MeshInstance3D=[shell,recess][j]
        if not is_instance_valid(t):continue
        t.mesh=set_[j]
        for i in mats[j].size():t.set_surface_override_material(i,mats[j][i])
        if data.is_empty() or set_[j]==old_meshes[j]:continue
        var slot_sources:Array=data["base_extra" if j==0 else "recess_extra"]
        for k in slot_sources.size():t.set_surface_override_material(mats[j].size()+k,mats[j][slot_sources[k]])
func box(p:Node3D,sz:Vector3,pos:Vector3)->CollisionShape3D:
    var c:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=sz
    c.shape=shape
    c.position=pos
    p.add_child(c)
    return c
func fixed_body(n:String)->StaticBody3D:
    var b:=StaticBody3D.new()
    b.name=n
    add_child(b)
    return b
func block(b:StaticBody3D,a:float,c:float,y:float,top:float,z:float,depth:float)->void:
    box(b,Vector3(c-a,top-y,depth),Vector3((a+c)*.5,(y+top)*.5,z))
func finish(c:Color,rough:float)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=c
    m.roughness=rough
    return m
func view(parent:Node3D,size:Vector3,pos:Vector3,mat:Material)->MeshInstance3D:
    var v:=MeshInstance3D.new()
    var b:=BoxMesh.new();b.size=size;b.material=mat
    v.mesh=b;v.position=pos
    parent.add_child(v)
    return v
func build()->void:
    var line:=fixed_body("ExactWallOutsideAperture")
    block(line,-OLD_WIDTH*.5,AX-HALF,0.,25.95,0.,.22)
    block(line,AX+HALF,OLD_WIDTH*.5,0.,25.95,0.,.22)
    block(line,AX-HALF,AX+HALF,TOP,25.95,0.,.22)
    # No floor geometry or collider is added: tested old pavers are level
    # from outside to the inside end cap, all on the original hard surface.
    var foyer:=fixed_body("GameOnlyVestibule")
    var stone:=finish(Color("a8a4a0"),.86)
    var siding:=finish(Color("807a7a"),.93)
    for xx:float in [AX-HALF-.049,AX+HALF+.049]:
        var side:=Vector3(xx,1.224,-.167)
        var size:=Vector3(.10,2.448,4.51)
        box(foyer,size,side)
        view(foyer,size,side,siding)
    var hz:=Vector3(AX,1.215,-2.414)
    var hs:=Vector3(1.99,2.437,.13)
    box(foyer,hs,hz)
    view(foyer,hs,hz,stone)
    var roof_pos:=Vector3(AX,2.493,-.168)
    var roof_size:=Vector3(1.995,.09,4.51)
    box(foyer,roof_size,roof_pos)
    view(foyer,roof_size,roof_pos,siding)
    var label:=Label3D.new()
    label.name="GameOnlyNotice"
    label.text=TITLE
    label.font=FONT
    label.font_size=52
    label.pixel_size=.0040
    label.modulate=Color("f2e9d9")
    label.outline_size=3
    label.outline_modulate=Color("343236")
    label.position=Vector3(AX,1.62,-2.342)
    ## Camera faces -Z from outside; label front faces +Z.
    label.double_sided=false
    foyer.add_child(label)
    var sliding:=fixed_body("PrivateDoorOnly")
    portal=box(sliding,Vector3(1.897,2.438,.075),Vector3(AX,1.220,FRONT))
    var glaze:=finish(Color("405251"),.62)
    var frame:=finish(Color("37433f"),.79)
    for j in 2:
        var leaf:=Node3D.new()
        sliding.add_child(leaf)
        leaves.append(leaf)
        leaf.position=Vector3(AX+(-1. if j==0 else 1.)*HALF*.5,0.,FRONT)
        view(leaf,Vector3(HALF-.012,2.430,.041),Vector3(0.,1.220,0.),glaze)
        for xx:float in [-HALF*.5+.025,HALF*.5-.025]:
            view(leaf,Vector3(.045,2.431,.064),Vector3(xx,1.220,0.),frame)
        for yy:float in [.027,1.04,2.415]:
            view(leaf,Vector3(HALF-.02,.047,.066),Vector3(0.,yy,0.),frame)
func _process(delta:float)->void:
    if not active:return
    var dest:=1. if open_target else 0.
    if phase==dest:return
    phase=move_toward(phase,dest,delta/.38)
    for j in 2:
        var sign_:float=-1. if j==0 else 1.
        leaves[j].position.x=AX+sign_*(HALF*.5+phase*(HALF+.018))
    if phase==1. and not portal.disabled:portal.set_deferred("disabled",true)
func in_trigger(t:Vector3)->bool:
    return absf(t.x-AX)<1.20 and absf(t.y)<.17 and t.z>1.06 and t.z<3.68
func _unhandled_input(event:InputEvent)->void:
    if not active or not event is InputEventKey or not event.pressed or event.echo or s.guide.page!=0:return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    var p=s.player
    if not p.control_enabled or not p.is_on_floor() or p.postcard:return
    var t:Vector3=inv*p.global_position
    if not in_trigger(t):return
    s.get_viewport().set_input_as_handled()
    if open_target and absf(t.z-FRONT)<.65:
        skipped_close+=1
        return
    uses+=1
    open_target=not open_target
    if not open_target:portal.set_deferred("disabled",false)
func _exit_tree()->void:
    if not active:return
    active=false
    if is_instance_valid(old_wall):
        old_wall.disabled=false
    if is_instance_valid(arc):
        arc.shape=old_arc
    use_meshes(old_meshes,old_mats)

