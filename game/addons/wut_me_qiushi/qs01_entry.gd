extends Node3D
## QS01: one designed vestibule behind the documented north glass porch.
## No warp, no new camera, no changes to the south entry or other campus hosts.
const KIT=preload("res://addons/wut_me_qiushi/north_glass.glb")
const FONT=preload("res://campus_hub/Trail-SC.otf")
const CELLS="res://addons/wut_me_qiushi/qs01_cells.json"
const ORIGINAL:=[&"ME_QS_north_hall",&"ME_QS_NorthAtrium"]
const ADDED:=[&"QS01Room",&"QS01Frame",&"QS01Exhibit",&"QS01LeafL",&"QS01LeafR"]
const ORIGIN:=Vector3(-32.594,.304,-329.4275)
const ANGLE:=-2.959406871525626
const HALF:=1.041
const HEIGHT:=2.703
const HANDLE_Z:=.181
const LEAF_TRAVEL:=1.116
const QS_METADATA:="QS_North_closed_public_exterior"
const OPEN_CUE:="求实楼 · 北门   /   E 开门"
const IN_CUE:="求实楼 · 室内示意"
const LABEL_TEXT:="光与色"
const LABEL_SUB:="LIGHT  /  GLASS  /  DUSK"
const WAYMARK:="展区示意"

var scene
var edited_cells:Array=[]
var parts:Dictionary={}
var wings:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var cue:Label
var active:=false
var desired:=false
var progress:=0.
var opened:=0

func prepare(play:Node3D,art:Node3D,original_cells:Array)->bool:
    var cfg:Variant=JSON.parse_string(FileAccess.get_file_as_string(CELLS))
    if not cfg is Dictionary or cfg.get("version")!="QS01" or not cfg.get("source") is Array or cfg.source.size()!=5:
        return false
    var tested:=0
    var trimmed:Array=[]
    for row:Dictionary in original_cells:
        if str(row.name).begins_with("QS_Envelope_north_hall.") or row.name=="ME_QS_QS_North_closed":
            var expected:int=cfg.source.find(row)
            if expected<0:return false
            tested+=1
        else:
            trimmed.append(row)
    if tested!=5 or not cfg.get("remaining_portions") is Array or cfg.remaining_portions.size()!=20:return false
    var donor:=KIT.instantiate()
    var picked:Dictionary={}
    var old:Dictionary={}
    for tag:StringName in ORIGINAL+ADDED:
        var m:=donor.find_child(str(tag),true,false) as MeshInstance3D
        if not is_instance_valid(m) or not is_instance_valid(m.mesh) or not m.transform.is_equal_approx(Transform3D.IDENTITY):
            donor.free()
            return false
        if tag in ORIGINAL:
            var src:=art.find_child(str(tag),true,false) as MeshInstance3D
            if not is_instance_valid(src) or not src.transform.is_equal_approx(Transform3D.IDENTITY) or not _counts(src.mesh,cfg.mesh_baseline[str(tag)]) or not _counts(m.mesh,cfg.mesh_candidate[str(tag)]):
                donor.free()
                return false
            old[tag]=src
        picked[tag]=m.mesh
    donor.free()
    for tag:StringName in ORIGINAL:old[tag].mesh=picked[tag]
    for tag:StringName in ADDED:parts[tag]=picked[tag]
    edited_cells=trimmed+cfg.remaining_portions
    scene=play
    return true

func _counts(m:Mesh,wanted:Dictionary)->bool:
    if not is_instance_valid(m) or m.get_surface_count()!=wanted.size():return false
    for i in m.get_surface_count():
        var mat:=m.surface_get_material(i)
        if not is_instance_valid(mat):return false
        var a:Array=m.surface_get_arrays(i)
        var mesh_indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
        if mesh_indices.size()/3!=int(wanted.get(str(mat.resource_name),-1)):return false
    return true

func _ready()->void:
    name="QS01_NorthGlass"
    position=ORIGIN
    rotation.y=ANGLE
    for tag:StringName in ADDED.slice(0,3):
        _mesh(self,tag)
    for n in 2:
        var side:float=-1. if n==0 else 1.
        var moving:=AnimatableBody3D.new()
        moving.name="QS01_WingL" if n==0 else "QS01_WingR"
        moving.collision_layer=1
        moving.collision_mask=0
        moving.sync_to_physics=false
        moving.set_meta("evidence",QS_METADATA)
        add_child(moving)
        _mesh(moving,ADDED[3+n])
        _shape(moving,Vector3(0.,1.339,0.),Vector3(1.043,2.698,.096))
        wings.append(moving)
        moving.position=_pivot(n,0.)
        # Retain the sides of the old static pane, down to its exact guard depth.
        _static("QS01_SidelightL" if n==0 else "QS01_SidelightR",Vector3(side*(HALF+3.235)*.5,1.61,.108),Vector3(3.235-HALF,3.24,.242),1,QS_METADATA)
        _static("QS01_WallL" if n==0 else "QS01_WallR",Vector3(side*3.116,1.43,-3.101),Vector3(.17,2.86,5.045))
        _static("QS01_ReturnL" if n==0 else "QS01_ReturnR",Vector3(side*2.108,1.382,-.421),Vector3(2.134,2.764,.075))
        _static("QS01_BenchL" if n==0 else "QS01_BenchR",Vector3(side*2.702,.268,-2.385 if n==0 else -2.675),Vector3(.56,.521,1.928))
    _static("QS01_Transom",Vector3(0.,(HEIGHT+3.23)*.5,.141),Vector3(2.096,3.23-HEIGHT,.207))
    _static("QS01_Floor",Vector3(0.,-.093,-2.898),Vector3(6.317,.186,5.564),2)
    _static("QS01_Ceiling",Vector3(0.,2.981,-2.885),Vector3(6.38,.192,5.561))
    _static("QS01_Rear",Vector3(0.,1.55,-5.584),Vector3(6.391,3.1,.15))
    _static("QS01_Display",Vector3(0.,.393,-5.077),Vector3(3.405,.792,.739))
    # The thin art samples also need an eye/capsule guard; do not let the
    # inherited spring arm look through their translucent front edges.
    _static("QS01_SpecimenGuard",Vector3(0.,1.361,-4.974),Vector3(1.997,1.16,.419))
    _label(LABEL_TEXT,Vector3(0.,2.56,-5.403),.211,Color("233645"))
    _label(LABEL_SUB,Vector3(0.,2.378,-5.403),.079,Color("3a5557"))
    _label(WAYMARK,Vector3(0.,.642,-4.712),.063,Color("e1dfbc"))
    _lamp(Vector3(0.,2.546,-1.265),Color("fff2da"),4.94,.77)
    _lamp(Vector3(-1.073,2.606,-3.482),Color("fff0d0"),5.45,1.01)
    _lamp(Vector3(1.218,2.504,-4.809),Color("e0eeff"),3.98,.61)
    _make_cue()
    active=true

func _mesh(parent:Node3D,tag:StringName)->MeshInstance3D:
    var m:=MeshInstance3D.new()
    m.name=tag
    m.mesh=parts[tag]
    parent.add_child(m)
    return m

func _shape(body:PhysicsBody3D,at:Vector3,size:Vector3)->void:
    var s:=CollisionShape3D.new()
    s.position=at
    var b:=BoxShape3D.new()
    b.size=size
    s.shape=b
    body.add_child(s)

func _static(tag:String,at:Vector3,size:Vector3,layer:=1,evidence:="QS01_game_interpretation")->void:
    var body:=StaticBody3D.new()
    body.name=tag
    body.collision_layer=layer
    body.collision_mask=0
    body.set_meta("evidence",evidence)
    add_child(body)
    _shape(body,at,size)

func _label(txt:String,at:Vector3,h:float,color:Color)->void:
    var text:=Label3D.new()
    text.name="QS01_Placard"
    text.text=txt
    text.position=at
    text.font=FONT
    text.font_size=105
    text.pixel_size=h/105.
    text.modulate=color
    text.outline_size=0
    text.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    text.shaded=true
    text.double_sided=false
    text.set_meta("evidence","fictional_display")
    add_child(text,true)

func _lamp(at:Vector3,tint:Color,distance:float,energy:float)->void:
    var light:=OmniLight3D.new()
    light.omni_range=distance
    light.omni_attenuation=1.37
    light.light_color=tint
    light.light_energy=energy
    light.shadow_enabled=false
    light.position=at
    add_child(light,true)
    lamps.append(light)

func _make_cue()->void:
    var hud:=CanvasLayer.new()
    hud.layer=15
    add_child(hud)
    cue=Label.new()
    cue.name="QS01_Cue"
    cue.hide()
    hud.add_child(cue)
    cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cue.add_theme_font_override("font",FONT)
    cue.add_theme_font_size_override("font_size",18)
    cue.add_theme_color_override("font_color",Color("fff1d6"))
    cue.add_theme_color_override("font_shadow_color",Color("152733"))
    cue.add_theme_constant_override("shadow_offset_x",1)
    cue.add_theme_constant_override("shadow_offset_y",2)
    cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    cue.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    cue.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    cue.offset_left=-188
    cue.offset_right=188
    cue.offset_top=-154
    cue.offset_bottom=-111

func _can_move()->bool:
    return active and is_instance_valid(scene) and is_instance_valid(scene.player) and scene.player.is_inside_tree() and scene.player.control_enabled and not scene.scene_snap and scene.player.camera.is_current() and not get_tree().paused

func _near(p:Vector3)->bool:
    return absf(p.x)<1.515 and absf(p.y)<.78 and p.z>-.44 and p.z<2.32

func _within(p:Vector3)->bool:
    return absf(p.x)<3.16 and absf(p.y)<.78 and p.z<-.10 and p.z> -5.63

func _pivot(i:int,t:float)->Vector3:
    return Vector3((-1. if i==0 else 1.)*(.5205+smoothstep(0.,1.,t)*LEAF_TRAVEL),0.,HANDLE_Z)

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.meta_pressed or event.ctrl_pressed or event.shift_pressed:return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_move() or (scene.test_mode and event.device!=17):return
    if not _near(to_local(scene.player.global_position)):return
    if not desired:opened+=1
    desired=true
    get_viewport().set_input_as_handled()

func _physics_process(dt:float)->void:
    if not _can_move():
        if is_instance_valid(cue) and cue.visible:cue.hide()
        return
    var p:=to_local(scene.player.global_position)
    var sq:=p.length_squared()
    if sq>1440. and not desired and progress<=0.:
        if cue.visible:cue.hide()
        return
    if sq>112.36:desired=false
    elif progress>0. and sq<13.:desired=true
    var t:=move_toward(progress,1. if desired else 0.,dt/.675)
    if t!=progress:
        progress=t
        for i in 2:wings[i].position=_pivot(i,t)
    var s:=""
    if not desired and _near(p):s=OPEN_CUE
    elif _within(p):s=IN_CUE
    var shown:bool=not s.is_empty() and is_instance_valid(scene.overlay) and scene.overlay.visible
    if shown and cue.text!=s:cue.text=s
    if cue.visible!=shown:cue.visible=shown

