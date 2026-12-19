extends Node3D
## W02 | one game entrance to w240751132. This is NOT the auditorium.
## Exterior face and steps follow MW06. Short light study inside is fictional.
## No teleport, global state, navigation target, save mutation or new input map.
const PACK:=preload("res://addons/wut_mw_gdl/spectrum.glb")
const TYPE:=preload("res://campus_hub/Trail-SC.otf")
const O:=Vector3(-12.7755,0.,-4.877)
const THETA:=.2373044-PI
const PARTS:=["PortalSleeve","LightArchive","Iridescence","SlideLeft","SlideRight"]
const OUTSIDE:="工大楼   ·   登阶进入"
const PORCH:="工大楼   ·   走近双门"
const OPEN_CUE:="工大楼   ·   E 开门"
const INSIDE:="工大楼   ·   室内为游戏设计"
const EXHIBIT:="《光的样本》   ·   游戏展室"
const DEPTH:=-5.365
const HALF:=.544
const SLIDE:=1.095
var changed_index:=-1
var mesh_data:Dictionary={}
var host
var scene
var active:=false
var shapes:StaticBody3D
var wing:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var desired:=false
var progress:=0.
var caption:Label
var stamp:=0
var install_us:=0

func _row(x0:float,x1:float,y0:float,y1:float)->Array:
    var c:=transform*Vector3((x0+x1)*.5,(y0+y1)*.5,0.)
    return [[c.x,c.y,c.z],[x1-x0,y1-y0,.16],THETA]

func prepare(data:Dictionary)->bool:
    stamp=Time.get_ticks_usec()
    name="W02_PrismHall"
    position=O
    rotation.y=THETA
    if data.get("zone","")!="MW" or data.get("zone_origin_xz_m",[])!=[256.,-1024.]:return false
    var one:=0
    for item:Dictionary in data.get("buildings",[]):
        if item.get("uid")=="w240751132" and item.get("style")=="lab" and item.get("bounds_local_xz")==[-50.421,-13.982,29.015,21.304]:one+=1
    if one!=1:return false
    var old:=[[-12.7755,8.1,-4.877],[77.51685,16.2,.16],.2373044]
    if not data.has("colliders") or data.colliders.count(old)!=1:return false
    changed_index=data.colliders.find(old)
    var original:=PACK.instantiate()
    for key:String in PARTS:
        var m:=original.find_child(key,true,false) as MeshInstance3D
        if not is_instance_valid(m) or m.mesh==null or not m.transform.is_equal_approx(Transform3D.IDENTITY):
            original.free()
            return false
        mesh_data[key]=m.mesh
    original.free()
    # Split this one old collider in memory. Do not shift existing wall or fence indices.
    # Remainder spans the full old length. One continuous portico opens below its beam.
    data.colliders[changed_index]=_row(-38.758425,-10.19,0.,16.2)
    data.colliders.append(_row(10.19,38.758425,0.,16.2))
    data.colliders.append(_row(-10.19,10.19,7.772,16.2))
    set_meta("osm","w240751132")
    set_meta("scope","MW06 exterior; interpreted sliding doors and a fictional Light / Matter vestibule, no other rooms.")
    return true

func _ready()->void:
    process_priority=-1
    host=get_parent()
    scene=host.get_parent()
    shapes=StaticBody3D.new()
    shapes.name="PorticoAndFoyer"
    shapes.collision_layer=1
    shapes.collision_mask=0
    add_child(shapes)
    for name_:String in ["PortalSleeve","LightArchive","Iridescence"]:_mesh(name_,self)
    _structure()
    _slider(-1.)
    _slider(1.)
    _title("光的样本","Title",1.46,.183,Color("ffefc8"))
    _title("LIGHT     /     MATTER","Subtitle",1.233,.066,Color("dfbe82"))
    _lamp("WarmCove",Vector3(.06,3.227,-8.052),3.91,Color("ffe4be"))
    _lamp("Prism",Vector3(-.38,2.831,-9.589),2.24,Color("a7dfea"))
    _lamp("Portico",Vector3(0.,3.786,-3.894),3.32,Color("ffe7c4"))
    _cue()
    active=true
    sync(1.,0.)
    install_us=Time.get_ticks_usec()-stamp

func _mesh(key:String,parent:Node3D)->void:
    var m:=MeshInstance3D.new()
    m.name=key
    m.mesh=mesh_data[key]
    for i in m.mesh.get_surface_count():
        var original:=m.mesh.surface_get_material(i)
        var style:Material=host._style(original)
        if style and style!=original:m.set_surface_override_material(i,style)
    if key=="Iridescence":
        m.visibility_range_end=42.
        m.visibility_range_end_margin=6.
    if key.begins_with("Slide"):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    parent.add_child(m)

func _title(title:String,id:String,y:float,h:float,tint:Color)->void:
    var label:=Label3D.new()
    label.name=id
    label.text=title
    label.font=TYPE
    label.font_size=116
    label.pixel_size=h/116.
    label.position=Vector3(0.,y,-10.821)
    label.outline_size=0
    label.double_sided=false
    label.modulate=tint
    label.shaded=true
    label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    label.visibility_range_end=22.
    label.visibility_range_end_margin=4.
    label.set_meta("fiction",true)
    add_child(label)

func _lamp(id:String,at:Vector3,r:float,tint:Color)->void:
    var light:=OmniLight3D.new()
    light.name=id
    light.position=at
    light.omni_range=r
    light.omni_attenuation=1.46
    light.light_color=tint
    light.light_specular=.22
    light.distance_fade_enabled=true
    light.distance_fade_begin=17.
    light.distance_fade_length=13.
    light.shadow_enabled=false
    add_child(light)
    lamps.append(light)

func sync(dusk:float,night:float)->void:
    if not active:return
    lamps[0].light_energy=1.69+.82*dusk+.92*night
    lamps[1].light_energy=.76+.43*dusk+.55*night
    lamps[2].light_energy=.17+.59*dusk+1.23*night

func _box(node:Node3D,at:Vector3,size:Vector3)->void:
    var hull:=BoxShape3D.new()
    hull.size=size
    var c:=CollisionShape3D.new()
    c.shape=hull
    c.position=at
    node.add_child(c)

func _slab(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    _box(shapes,Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0))

func _slope(width:float,from_q:float,from_y:float,to_q:float,to_y:float)->void:
    var points:=PackedVector3Array()
    for x:float in [-width,width]:
        for dy:float in [-.137,0.]:
            points.append(Vector3(x,from_y+dy,from_q))
            points.append(Vector3(x,to_y+dy,to_q))
    var ramp:=ConvexPolygonShape3D.new()
    ramp.points=points
    ramp.margin=.004
    var c:=CollisionShape3D.new()
    c.shape=ramp
    shapes.add_child(c)

func _structure()->void:
    # Visual MW06 stair nosings at .080, -.269, -.618, -.967.
    # A continuous walkable surface follows the four rises without a body teleport.
    _slope(6.77,.228,0.,-1.169,.645)
    _slab(-6.775,6.775,-.06,.645,-5.817,-1.166)
    _slope(2.634,-4.925,.645,-5.271,.706)
    _slab(-2.648,2.648,.507,.706,-6.062,-5.27)
    _slab(-10.252,10.252,6.871,7.814,-5.809,-.566)
    for q:float in [-1.807,-4.018]:
        _box(shapes,Vector3(0.,6.355,q),Vector3(19.88,1.047,1.31))
    for s:float in [-1.,1.]:
        _box(shapes,Vector3(s*8.50,.321,-2.853),Vector3(3.468,.658,5.872))
        _box(shapes,Vector3(s*10.288,3.89,-2.879),Vector3(.191,7.78,5.843))
        # Both rows of six loadbearing square piers, including their stone bases.
        for u:float in [3.03,6.309,8.848]:
            _box(shapes,Vector3(s*u,3.764,-1.807),Vector3(.727,6.297,.757))
        for u:float in [2.516,5.83,9.047]:
            _box(shapes,Vector3(s*u,3.764,-4.018),Vector3(.612,6.297,.645))
        # Potted cycads; solid pot and trunk, no invisible leaf wall.
        _box(shapes,Vector3(s*9.255,.912,-.894),Vector3(.826,.542,.839))
        _box(shapes,Vector3(s*9.255,1.389,-.894),Vector3(.272,.524,.272))
        # Keep the original sidelights blocked; only the middle opens.
        _box(shapes,Vector3(s*5.655,1.555,-5.788),Vector3(9.194,3.11,.153))
        _box(shapes,Vector3(s*1.823,1.89,-5.652),Vector3(1.53,2.49,.827))
        _box(shapes,Vector3(s*3.601,1.889,-5.638),Vector3(1.933,2.185,.224))
        _box(shapes,Vector3(s*7.222,2.226,-5.689),Vector3(5.238,2.241,.158))
        # Return panelling, exhibit cases and full-height side walls.
        _box(shapes,Vector3(s*2.333,2.27,-5.943),Vector3(2.538,3.397,.251))
        _box(shapes,Vector3(s*3.495,2.245,-8.576),Vector3(.309,3.58,5.353))
        _box(shapes,Vector3(s*3.026,1.454,-8.495),Vector3(.799,1.546,3.016))
    _slab(-10.263,10.263,3.054,7.786,-5.882,-5.658)
    _slab(-2.66,2.66,3.02,3.421,-6.045,-5.291)
    _slab(-3.614,3.614,.51,.706,-11.18,-6.059)
    _slab(-3.609,3.609,3.838,4.139,-11.349,-5.832)
    _slab(-2.925,2.925,3.512,3.864,-9.53,-7.378)
    _slab(-3.591,3.591,.519,3.951,-11.355,-10.591)
    _slab(-3.431,3.431,.541,1.11,-10.664,-10.526)

func _slider(s:float)->void:
    var door:=AnimatableBody3D.new()
    door.name="InnerLeft" if s<0. else "InnerRight"
    door.sync_to_physics=false
    door.collision_layer=1
    door.collision_mask=0
    door.position=Vector3(s*HALF,0.,DEPTH)
    _box(door,Vector3(0.,1.869,.036),Vector3(HALF*2.,2.342,.156))
    _mesh("SlideLeft" if s<0. else "SlideRight",door)
    add_child(door)
    wing.append(door)

func _cue()->void:
    var layer:=CanvasLayer.new()
    layer.name="PrismThreshold"
    layer.layer=8
    add_child(layer)
    var ink:=StyleBoxFlat.new()
    ink.bg_color=Color("182f3ae6")
    ink.border_color=Color("dfbf82dc")
    ink.border_width_bottom=2
    ink.set_corner_radius_all(7)
    caption=Label.new()
    caption.name="EntryHint"
    caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    caption.add_theme_font_override("font",TYPE)
    caption.add_theme_font_size_override("font_size",18)
    caption.add_theme_color_override("font_color",Color("fff0d1"))
    caption.add_theme_stylebox_override("normal",ink)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    layer.add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    caption.offset_left=-169.
    caption.offset_right=169.
    caption.offset_top=-162.
    caption.offset_bottom=-116.
    caption.hide()

func _can_act()->bool:
    return active and is_instance_valid(scene) and is_instance_valid(scene.get("player")) and scene.player.is_inside_tree() and scene.player.control_enabled and scene.player.camera.is_current() and not get_tree().paused

func _near(q:Vector3)->bool:
    return absf(q.x)<1.84 and q.z>=-5.82 and q.z<=-2.307 and q.y>.38 and q.y<1.27

func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.is_command_or_control_pressed():return
    if (e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode)!=KEY_E:return
    if not _can_act() or (scene.testing and e.device!=17):return
    if not _near(to_local(scene.player.global_position)):return
    get_viewport().set_input_as_handled()
    desired=true

# Bind the visual-only foot adapter when this exact entrance is instantiated.
# A missing/mismatched source keeps the original hero pose and physics.
var _foot_art: Array = []
var _stair_bound := false
const TREAD_LIBRARY := "007bb28d83bd89fb41d4970383464ae4fb72f9c7a85ea705889c6ab39ad5d55a"
const TREAD_BYTES := "6fca4a9000e264a18bb164be22e1c22d2ca3a4761d6e872ec4f2dbce86937db4"
const PEGASUS_ROAD := "556021afd3390e9edd8c347e3a04ad36935665737a81e371ea5346409d6ee06c"
const YIFU_ROAD := "f5a79db16f08b1e6e6a5681f73c88b0612811d455a5ff589c5ce9a421cfa8709"

func _bind_stair_look(actor: CharacterBody3D, q: Vector3) -> void:
    if _stair_bound or absf(q.z) > 4. or absf(q.x) > 6.77:
        return
    _stair_bound = true
    if not actor.visual.has_method("accepts_tread_provider") or not actor.visual.accepts_tread_provider():
        return
    var site_path := str(host.get_script().resource_path)
    if not site_path in ["res://addons/wut_mw/site.gd", "res://addons/wut_mw_library/site.gd",
            "res://addons/wut_mw_yifu/site.gd", "res://addons/wut_mw_luoying/site.gd"]:
        return
    var library := site_path != "res://addons/wut_mw/site.gd"
    var extended := (site_path == "res://addons/wut_mw_yifu/site.gd" or site_path == "res://addons/wut_mw_luoying/site.gd")
    var asset := "res://addons/wut_mw_library/mw_detail.glb" if library else "res://art/site/mw_detail.glb"
    var approach := "res://addons/wut_mw_yifu/yifu_street.glb" if extended else "res://art/site/mw_routes.glb"
    for pair: Array in [[asset, TREAD_LIBRARY if library else TREAD_BYTES], [approach, YIFU_ROAD if extended else PEGASUS_ROAD]]:
        if FileAccess.file_exists(pair[0]) and FileAccess.get_sha256(pair[0]) != pair[1]:
            return
    for name_: String in ["mw_detail", "yifu_street" if extended else "mw_routes"]:
        var match_: Node = host.get_node_or_null(name_)
        if match_ == null:
            return
        var surface := match_ as MeshInstance3D
        if surface == null:
            surface = match_.find_child(name_, true, false) as MeshInstance3D
        if surface == null or surface.mesh == null:
            return
        _foot_art.append([surface, surface.mesh.generate_triangle_mesh()])
    if _foot_art[0][1] == null or _foot_art[1][1] == null:
        return
    actor.visual.set_tread_provider(_steps_scope, _step_surface)

func _steps_scope(v: Vector3) -> float:
    var q := to_local(v)
    if q.z < -1.985 or q.z > .827 or absf(q.x) > 6.438 or q.y > .72:
        return 0.
    var on_run := smoothstep(-1.985, -1.34, q.z) * (1. - smoothstep(.235, .827, q.z))
    return on_run * (1. - smoothstep(5.92, 6.438, absf(q.x)))

func _step_surface(v: Vector3) -> float:
    var q := to_local(v)
    if q.z < -2.18 or q.z > 1.1 or absf(q.x) > 6.54:
        return NAN
    var a := Vector3(v.x, .897, v.z)
    var b := Vector3(v.x, -.014, v.z)
    var top := -INF
    for pair: Array in _foot_art:
        var m: MeshInstance3D = pair[0]
        var tree: TriangleMesh = pair[1]
        var hit := tree.intersect_segment(m.to_local(a), m.to_local(b))
        if not hit.is_empty() and (m.global_basis * hit.normal).y > .75:
            top = maxf(top, m.to_global(hit.position).y)
    return top


func _physics_process(dt:float)->void:
    if not _can_act():
        if is_instance_valid(caption):caption.hide()
        return
    var q:=to_local(scene.player.global_position)
    _bind_stair_look(scene.player,q)
    var dist:=Vector2(q.x,q.z-DEPTH).length_squared()
    if dist>1470. and not desired and progress<=0.:
        if caption.visible:caption.hide()
        return
    # Hold until the whole gallery, actor and chase camera are clear. An
    # immediate return during closure reverses the stroke instead of trapping.
    if dist>114.49:desired=false
    elif progress>0. and dist<35.4:desired=true
    var phase:=move_toward(progress,1. if desired else 0.,dt/.683)
    if progress!=phase:
        progress=phase
        var d:=HALF+SLIDE*smoothstep(0.,1.,phase)
        wing[0].position.x=-d
        wing[1].position.x=d
    var msg:=""
    if _near(q) and not desired:msg=OPEN_CUE
    elif q.z< -5.82 and q.z> -10.91 and absf(q.x)<3.47 and q.y<3.0:msg=EXHIBIT if q.z< -8.62 else INSIDE
    elif not desired and absf(q.x)<5.97 and q.z> -5.45 and q.z<-.337:msg=PORCH
    elif absf(q.x)<5.4 and q.z>=-.337 and q.z<22.89:msg=OUTSIDE
    var show_:bool=not msg.is_empty() and is_instance_valid(scene.hud) and scene.hud.visible
    if show_ and caption.text!=msg:caption.text=msg
    if caption.visible!=show_:caption.visible=show_

# On a jump the third-person pivot rises above the top of the physical capsule.
# A shape cast starting inside a low ceiling misses that ceiling entirely. Limit
# only the local jump frame before Explorer does its own camera sweep. Restore
# its public setting immediately after idle processing; never write the camera,
# player transform, movement, controls or a project-wide preset.
func _process(_dt:float)->void:
    if not _can_act():return
    var actor:CharacterBody3D=scene.player
    if actor.global_position.distance_squared_to(global_position)>174.:return
    var q:=to_local(actor.get_global_transform_interpolated().origin)
    if q.y<.738 or absf(q.x)>3.81 or q.z> -3.62 or q.z< -11.10:return
    var lintel:=smoothstep(.748,1.96,absf(q.z+5.667))
    var room:=smoothstep(-6.63,-5.43,q.z)
    var cap:=minf(lerpf(2.742,4.66,lintel),lerpf(3.21,4.66,room))
    var original:float=actor.focus_height
    var limited:=maxf(1.024,cap-q.y)
    if original<=limited:return
    actor.focus_height=limited
    _release_pivot.call_deferred(actor,original,limited)

func _release_pivot(actor:CharacterBody3D,before:float,temporary:float)->void:
    if is_instance_valid(actor) and is_equal_approx(actor.focus_height,temporary):actor.focus_height=before
