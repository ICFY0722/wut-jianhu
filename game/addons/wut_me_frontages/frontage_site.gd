extends "res://addons/wut_me/me_site.gd"
## Extend the East v0.1 space in place, while keeping its known stand-alone sibling unmodified.
signal frontages_ready
const FRONT_VIS=preload("res://addons/wut_me_frontages/east_frontages.glb")
const FRONT_FONT=preload("res://addons/wut_me_frontages/ME-Frontage-Sans.otf")
const PATCHED:=["ME_Context_w264580773","ME_Context_w264580775"]
var frontage:Dictionary={}
var sealed:=false
var extra_art:Node3D
var active_bounds:StaticBody3D
var el01_installed:=false

func build()->void:
    if sealed:return
    sealed=true
    super()
    frontage=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_frontages/frontage.json"))
    assert(not frontage.is_empty())
    info.lookouts.merge(frontage.views,true)
    info.routes.merge(frontage.new_routes,true)
    info.ground_envelope=frontage.ground_envelope.duplicate()
    for m in get_node("ME_Artwork").find_children("*","MeshInstance3D",true,false):
        if str(m.name) in PATCHED:
            m.hide()
            m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    extra_art=FRONT_VIS.instantiate()
    extra_art.name="ME_FrontageOverlay"
    add_child(extra_art)
    for child in extra_art.find_children("*","MeshInstance3D",true,false):
        if child.name in [&"ME_Frontages_Ground",&"ME_MainEntrance_Approach"]:
            child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _decorate(child)
    _extend_ground()
    _replace_perimeter()
    _patch_collision()
    _mount_el01()
    _new_labels()
    frontages_ready.emit()

func _extend_ground()->void:
    var b:Array=frontage.ground_envelope
    var ground:CollisionShape3D=floor.get_child(0)
    var shape:=BoxShape3D.new()
    shape.size=Vector3(b[2]-b[0],.55,b[3]-b[1])
    ground.shape=shape
    ground.position=Vector3((b[0]+b[2])*.50,-.275,(b[1]+b[3])*.50)

func _edge(body:StaticBody3D,where:Vector3,span:Vector3)->void:
    var shape:=BoxShape3D.new()
    shape.size=span
    var s:=CollisionShape3D.new()
    s.shape=shape
    s.position=where
    body.add_child(s)

func _replace_perimeter()->void:
    var previous:=get_node_or_null("SliceBoundary")
    if previous!=null:
        remove_child(previous)
        static_objects.erase(previous)
        previous.queue_free()
    var q:Array=frontage.boundary
    var xc:float=(q[0]+q[2])*.50
    var zc:float=(q[1]+q[3])*.50
    var dx:float=q[2]-q[0]
    var dz:float=q[3]-q[1]
    active_bounds=_new_body("ExtendedSliceBoundary",1)
    active_bounds.set_meta("evidence","game_slice_boundary_not_real_gate")
    for x in [q[0],q[2]]:
        _edge(active_bounds,Vector3(x,1.7,zc),Vector3(.35,5.5,dz+.40))
    for z in [q[1],q[3]]:
        _edge(active_bounds,Vector3(xc,1.7,z),Vector3(dx+.37,5.5,.35))

func _patch_collision()->void:
    var by_id:Dictionary={}
    for cell in frontage.collisions:
        var k:=str(cell.name).split(".")[0]
        if not by_id.has(k):
            by_id[k]=_new_body(k,int(cell.layer))
            by_id[k].set_meta("evidence",str(cell.source))
        var fixture:StaticBody3D=by_id[k]
        var poly:=ConvexPolygonShape3D.new()
        var verts:=PackedVector3Array()
        for q in cell.points:verts.append(xyz(q))
        poly.points=verts
        var s:=CollisionShape3D.new()
        s.shape=poly
        fixture.add_child(s)

func _mount_el01()->void:
    if get_parent().scene_file_path!="res://mafangshan_east_frontages.tscn":
        return
    const entry_path:="res://addons/wut_me_frontages/east_library_south.gd"
    if not ResourceLoader.exists(entry_path,"Script"):
        return
    var script:=ResourceLoader.load(entry_path,"Script") as Script
    if script==null:return
    var entry:Node3D=script.new()
    if not entry.call("install",self,extra_art):
        entry.free()
        return
    add_child(entry)
    el01_installed=true
    for n in [&"ME_Frontages_Archive",&"ME_Frontages_Archive_Entry"]:
        _decorate(extra_art.find_child(n,true,false) as MeshInstance3D)

func _new_labels()->void:
    for row in frontage.labels:
        if el01_installed and row.role=="archive_confirmed_name_estimated_type":
            continue
        var a:=Label3D.new()
        a.font=FRONT_FONT
        a.text=str(row.text)
        a.font_size=90
        a.pixel_size=float(row.size)/90.
        a.modulate=Color(str(row.color))
        a.no_depth_test=false
        a.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        a.outline_size=0
        a.shaded=true
        a.double_sided=false
        add_child(a)
        a.position=xyz(row.at)
        a.look_at(a.global_position+global_basis*xyz(row.facing),Vector3.UP,true)
        a.set_meta("evidence",str(row.role))
