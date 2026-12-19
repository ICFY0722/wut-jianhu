extends Node3D
## HY01: one original foyer behind the photographed Hongyi south entrance.
## No warp, no new camera, no changes to the old secondary entrances, cameras, or routes.
const KIT=preload("res://addons/wut_me_academic/hy01_south_portal.glb")
const FONT=preload("res://campus_hub/Trail-SC.otf")
const CELLS="res://addons/wut_me_academic/hy01_cells.json"
const ORIGINAL:=[&"ME_Hongyi",&"ME_Hongyi_Door"]
const ADDED:=[&"HY01Room",&"HY01Portal",&"HY01Furniture",&"HY01LeafL",&"HY01LeafR"]
const ORIGIN:=Vector3(87.7845,.518,-202.284)
const ANGLE:=.016320673295377573
const HALF:=1.285
const HEIGHT:=2.585
const HINGE_Z:=.166
const SWING:=1.4835298641951802
const OPEN_CUE:="弘毅楼 · 南门   /   E 开门"
const IN_CUE:="弘毅楼 · 室内示意"
const LABEL_TEXT:="南广场"
const LABEL_SUB:="SOUTH  PLAZA"
const WAYMARK:="游戏示意"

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
    if not cfg is Dictionary or cfg.get("version")!="HY01" or not cfg.get("source") is Array or cfg.source.size()!=9:
        return false
    var tested:Dictionary={}
    var trimmed:Array=[]
    for row:Dictionary in original_cells:
        if str(row.name).begins_with("ME_Hongyi_Shell.") or row.name=="ME_Hongyi_Door_Closure":
            var expected:int=cfg.source.find(row)
            if expected<0 or tested.has(expected):return false
            tested[expected]=true
        else:
            trimmed.append(row)
    if tested.size()!=9 or not cfg.get("remaining_portions") is Array or cfg.remaining_portions.size()!=37:return false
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
    name="HY01_SouthEntry"
    position=ORIGIN
    rotation.y=ANGLE
    for tag:StringName in ADDED.slice(0,3):
        _mesh(self,tag)
    for n in 2:
        var side:float=-1. if n==0 else 1.
        var leaf:=AnimatableBody3D.new()
        leaf.name="HY01_LeafL" if n==0 else "HY01_LeafR"
        leaf.collision_layer=1
        leaf.collision_mask=0
        leaf.sync_to_physics=false
        leaf.position=Vector3(side*1.153,0.,HINGE_Z)
        leaf.set_meta("evidence","HY01_animated_game_interpretation")
        add_child(leaf)
        _mesh(leaf,ADDED[3+n])
        _shape(leaf,Vector3(-side*.575,1.239,0.),Vector3(1.149,2.466,.077))
        if n==0:_shape(leaf,Vector3(1.149,1.248,.047),Vector3(.024,2.453,.029))
        wings.append(leaf)
        _static("HY01_JambL" if n==0 else "HY01_JambR",Vector3(side*1.224,1.278,.147),Vector3(.145,2.556,.46))
        _static("HY01_ThroatL" if n==0 else "HY01_ThroatR",Vector3(side*1.215,1.269,-.343),Vector3(.147,2.545,.729))
        _static("HY01_ReturnL" if n==0 else "HY01_ReturnR",Vector3(side*1.924,1.49,-.697),Vector3(1.463,2.98,.092))
        _static("HY01_WallL" if n==0 else "HY01_WallR",Vector3(side*2.709,1.496,-3.448),Vector3(.128,2.992,5.63))
        _static("HY01_BenchL" if n==0 else "HY01_BenchR",Vector3(side*2.216,.246,-3.941),Vector3(.628,.492,1.828))
        _static("HY01_BackrestL" if n==0 else "HY01_BackrestR",Vector3(side*2.443,.668,-3.941),Vector3(.092,.405,1.758))
    _static("HY01_Header",Vector3(0.,2.550,.04),Vector3(2.573,.155,.767))
    # Keep the inherited porch intact and avoid a coplanar physical edge.
    _static("HY01_Floor",Vector3(0.,-.101,-3.164),Vector3(5.482,.202,6.079),2)
    _static("HY01_Ceiling",Vector3(0.,3.048,-3.424),Vector3(5.485,.184,5.879))
    _static("HY01_NoticeWall",Vector3(0.,1.515,-6.193),Vector3(5.55,3.03,.161))
    _label(LABEL_TEXT,Vector3(0.,2.277,-6.061),.225,Color("ded7c4"))
    _label(LABEL_SUB,Vector3(0.,2.132,-6.050),.079,Color("acb7a1"))
    _label(WAYMARK,Vector3(0.,1.100,-6.044),.096,Color("e8e2cc"))
    _lamp(Vector3(0.,2.724,-1.865),Color("fff4e0"),4.97,.94)
    _lamp(Vector3(-.395,2.644,-4.356),Color("fff0d3"),4.66,1.13)
    _lamp(Vector3(.986,2.617,-5.283),Color("e7f4ed"),3.7,.54)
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

func _static(tag:String,at:Vector3,size:Vector3,layer:=1,evidence:="HY01_game_interpretation")->void:
    var body:=StaticBody3D.new()
    body.name=tag
    body.collision_layer=layer
    body.collision_mask=0
    body.set_meta("evidence",evidence)
    add_child(body)
    _shape(body,at,size)

func _label(txt:String,at:Vector3,h:float,color:Color)->void:
    var text:=Label3D.new()
    text.name="HY01_Placard"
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
    cue.name="HY01_Cue"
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
    return absf(p.x)<1.61 and absf(p.y)<.78 and p.z>.324 and p.z<2.44

func _within(p:Vector3)->bool:
    return absf(p.x)<2.75 and absf(p.y)<.78 and p.z<-.10 and p.z> -6.14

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
        for i in 2:wings[i].rotation.y=(1. if i==0 else -1.)*smoothstep(0.,1.,t)*SWING
    var s:=""
    if not desired and _near(p):s=OPEN_CUE
    elif _within(p):s=IN_CUE
    var shown:bool=not s.is_empty() and is_instance_valid(scene.overlay) and scene.overlay.visible
    if shown and cue.text!=s:cue.text=s
    if cue.visible!=shown:cue.visible=shown

