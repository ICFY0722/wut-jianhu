extends Node3D
## BX01. Four nested entry fixtures, always in campus space. All local +Z
## axes look outside. The short, original halls are not surveyed interiors.
## No action remap, player transforms, camera overrides or scene switches.
const RECIPES:=preload("res://scripts/boxue_profile.gd").ENTRIES
const ASSET:="res://art/site/boxue_teaching.glb"
const PREFIX:="BoxueEntrances"
const HANDLE_PAD:=.107
const DISTANCE:=49.
class Gate extends Node3D:
    var spec:Dictionary
    var desired:=false
    var progress:=0.
    var near:=false
    var pivots:Array[AnimatableBody3D]=[]
    var lights:Array[OmniLight3D]=[]
    var shell:=StaticBody3D.new()
    var sun:=Vector2(-1.,-1.)
    func local_depth(x:Vector3)->float:
        return x.z-float(spec.threshold)
    func at_handle(x:Vector3)->bool:
        return absf(x.x)<1.73 and absf(local_depth(x))<2.04 and absf(x.y-spec.deck)<.75

var doors:Array[Gate]=[]
var active:=false
var game
var source:PackedScene
var mix_last:=0.
var has_mixer:=false

func _v(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

func _match_box(data:Array,r:Array)->bool:
    var i:int=int(r[0])
    if i<0 or i>=data.size():return false
    var old:Array=data[i]
    var ref:Array=r[1]
    return old.size()==5 and old[3]==1 and old[4]=="" and absf(old[2]-ref[2])<.00001 and _v(old[0]).distance_to(_v(ref[0]))<.00031 and _v(old[1]).distance_to(_v(ref[1]))<.00031

func _valid(layout:Dictionary)->bool:
    if not layout.has("modes") or not layout.modes.has("boxue") or not layout.has("boxes") or not layout.has("signs"):return false
    source=load(ASSET) as PackedScene
    if not source:return false
    var st:=source.get_state()
    var names:Dictionary={}
    for i in st.get_node_count():
        names[str(st.get_node_name(i))]=st.get_node_type(i)
    for spec:Dictionary in RECIPES:
        if layout.modes.boxue.landmarks.size()<=spec.pin:return false
        var p:Dictionary=layout.modes.boxue.landmarks[spec.pin]
        if p.osm!=spec.osm or p.label!=spec.label or _v(p.door).distance_to(_v(spec.origin))>.00031 or absf(p.yaw-spec.yaw)>.00001:return false
        if layout.signs.size()<=spec.plate[0]:return false
        var sign_data:Array=layout.signs[spec.plate[0]]
        if sign_data[0]!=spec.label or _v(sign_data[1]).distance_to(_v(spec.plate[1][1]))>.001:return false
        for row:Array in spec.sealed:
            if not _match_box(layout.boxes,row):return false
        for row:Array in spec.posts:
            if not _match_box(layout.boxes,row):return false
        for piece:String in spec.meshes:
            if names.get(piece,&"")!=&"MeshInstance3D":return false
    return true

func _block(body:PhysicsBody3D,center:Vector3,dims:Vector3,yaw:=0.)->void:
    var box:=BoxShape3D.new()
    box.size=dims
    var nd:=CollisionShape3D.new()
    nd.shape=box
    nd.position=center
    nd.rotation.y=yaw
    body.add_child(nd)

func _flight(body:StaticBody3D,r:Array)->void:
    var pts:=PackedVector3Array()
    for x:float in [r[0],r[1]]:
        pts.append(Vector3(x,r[4]-.118,r[2]))
        pts.append(Vector3(x,r[4]-.118,r[3]))
        pts.append(Vector3(x,r[4],r[3]))
        pts.append(Vector3(x,r[5],r[2]))
    var shape:=ConvexPolygonShape3D.new()
    shape.margin=.001
    shape.points=pts
    var part:=CollisionShape3D.new()
    part.name="StairSupport"
    part.shape=shape
    body.add_child(part)

func prepare(layout:Dictionary)->void:
    name=PREFIX
    # Refuse a bad model / shape / position combination before touching any
    # row. Avoid inserting or removing layout entries that other hooks index.
    if not _valid(layout):
        source=null
        push_warning("BX01: unrecognized geometry or door positions. Retained original closed walls.")
        return
    for spec:Dictionary in RECIPES:
        var gate:=Gate.new()
        gate.name=spec.id
        gate.spec=spec
        gate.rotation.y=spec.yaw
        gate.position=_v(spec.origin)
        gate.shell.name="Masonry"
        gate.add_child(gate.shell)
        add_child(gate)
        doors.append(gate)
        for parts:Array in spec.sealed:
            var row:Array=layout.boxes[parts[0]]
            row[0]=parts[2][0].duplicate()
            row[1]=parts[2][1].duplicate()
        for parts:Array in spec.boxes:
            _block(gate.shell,_v(parts),Vector3(parts[3],parts[4],parts[5]),parts[6])
        for ramp:Array in spec.slopes:
            _flight(gate.shell,ramp)
        layout.signs[spec.plate[0]]=spec.plate[2].duplicate(true)
        var mark:Dictionary=layout.modes.boxue.landmarks[spec.pin]
        mark.door=spec.door.duplicate()
        mark.geometry="BX01: exterior reference, inferred gameplay entrance and fictional short hall"
    active=true

func _glass(node:MeshInstance3D,glass:Material,tape:Material)->void:
    for i in node.mesh.get_surface_count():
        var m:=node.get_active_material(i)
        if not m:continue
        match m.resource_name:
            "BXGlass":node.set_surface_override_material(i,glass)
            "BXFrost":node.set_surface_override_material(i,tape)

func _panel(d:Gate,mesh:MeshInstance3D,side:float)->void:
    var r:=d.spec
    var pivot:=AnimatableBody3D.new()
    pivot.name="LeftRail" if side<0 else "RightRail"
    pivot.sync_to_physics=false
    pivot.position=Vector3(side*r.half*.5,r.deck,r.threshold)
    _block(pivot,Vector3(0,r.height*.5,0),Vector3(r.half+.014,r.height,.083))
    _block(pivot,Vector3(-side*(r.half*.5-HANDLE_PAD),1.15,0.),Vector3(.056,.811,.26))
    mesh.owner=null
    mesh.get_parent().remove_child(mesh)
    mesh.transform=Transform3D.IDENTITY
    pivot.add_child(mesh)
    d.add_child(pivot)
    d.pivots.append(pivot)

func _install(d:Gate,obj:Node,glass:Material,frost:Material)->void:
    var spec:=d.spec
    for i in spec.meshes.size():
        var item:=obj.find_child(spec.meshes[i],true,false) as MeshInstance3D
        _glass(item,glass,frost)
        if i==1:
            item.visibility_range_end=105.
            item.visibility_range_end_margin=7.
        if i>=2:_panel(d,item,float((i-2)*2-1))
    for r:Array in spec.lamps:
        var lamp:=OmniLight3D.new()
        lamp.position=_v(r)
        lamp.omni_range=r[3]
        lamp.omni_attenuation=1.16
        lamp.shadow_enabled=false
        lamp.light_specular=.16
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=21.
        lamp.distance_fade_length=13.
        d.add_child(lamp)
        d.lights.append(lamp)
    _light(d,0.,0.)
    for r:Array in spec.signs:
        var mark:=Label3D.new()
        mark.font=preload("res://ui/campus.ttf")
        mark.text=r[0]
        mark.position=Vector3(r[1],r[2],r[3])
        mark.rotation.y=r[6]
        mark.font_size=60
        mark.pixel_size=r[4]
        mark.modulate=Color(r[5])
        mark.shaded=false
        mark.outline_size=0
        mark.double_sided=false
        mark.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
        mark.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        mark.visibility_range_end=43.
        mark.visibility_range_end_margin=7.
        d.add_child(mark)

func finish(obj:Node)->void:
    source=null
    if not active:return
    var glass:=StandardMaterial3D.new()
    glass.resource_name="BXGlass"
    glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.albedo_color=Color(.36,.59,.648,.332)
    glass.roughness=.211
    glass.metallic=.16
    glass.cull_mode=BaseMaterial3D.CULL_DISABLED
    var frost:=StandardMaterial3D.new()
    frost.resource_name="BXFrost"
    frost.vertex_color_use_as_albedo=true
    frost.cull_mode=BaseMaterial3D.CULL_DISABLED
    frost.roughness=.675
    for d:Gate in doors:
        _install(d,obj,glass,frost)

func _ready()->void:
    game=get_parent().get_parent()
    has_mixer=is_instance_valid(game) and "sound" in game and is_instance_valid(game.sound) and "room_mix" in game.sound
    process_mode=Node.PROCESS_MODE_PAUSABLE

func _exit_tree()->void:
    if mix_last>0. and has_mixer and is_instance_valid(game) and is_instance_valid(game.sound):
        game.sound.room_mix=0.

func _light(d:Gate,dusk:float,night:float)->void:
    if d.sun.distance_squared_to(Vector2(dusk,night))<.000016:return
    d.sun=Vector2(dusk,night)
    var warm:=Color("fff1d8").lerp(Color("ffc986"),.56*dusk+.25*night)
    for i in d.lights.size():
        var lamp:=d.lights[i]
        var zone:int=d.spec.lamps[i][4]
        lamp.light_color=Color("d7efff").lerp(warm,.22+.51*night) if zone==0 else warm
        lamp.light_energy=(1.55+1.1*dusk+.68*night)*[.728,1.052,.857,1.188][zone]

func _live()->bool:
    return active and is_instance_valid(game) and "player" in game and "guide" in game and is_instance_valid(game.player) and is_instance_valid(game.guide) and game.player.is_inside_tree() and game.guide.is_inside_tree()

func _can_act()->bool:
    return _live() and game.player.control_enabled and not game.player.postcard and game.guide.page==game.guide.WALK and not game.guide.capturing

func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.is_command_or_control_pressed():return
    if (e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode)!=KEY_E or not _can_act():return
    for d:Gate in doors:
        var q:=d.to_local(game.player.global_position)
        if not d.at_handle(q):continue
        get_viewport().set_input_as_handled()
        if d.desired:return
        d.desired=true
        if game.guide.visible and game.guide.show_hud:
            game.guide.toast(d.spec.label+"   ·   室内为游戏示范" if d.local_depth(q)>=0. else "返回   ·   "+d.spec.label+"门前",2.87)
        return

func _drive(d:Gate,q:Vector3,dt:float)->void:
    var dz:=d.local_depth(q)
    var far:=absf(dz)>4.52 or absf(q.x)>7.62 or absf(q.y-d.spec.deck)>7.5
    if d.desired and far:
        # Let a chase camera pass the threshold before closing the leaves.
        var cam:=d.to_local(game.player.camera.global_position)
        if d.local_depth(cam)*signf(dz)>.61 or absf(q.x)>10. or absf(dz)>9.8:
            d.desired=false
    if not d.desired and d.progress>0. and absf(dz)<3.91 and absf(q.x)<4.61 and absf(q.y-d.spec.deck)<2.56:
        d.desired=true
    var next:=move_toward(d.progress,1. if d.desired else 0.,dt*(1.86 if d.desired else 1.34))
    if next==d.progress:return
    d.progress=next
    var x:float=d.spec.half*.5+(d.spec.half+.032)*smoothstep(0.,1.,next)
    d.pivots[0].position.x=-x
    d.pivots[1].position.x=x

func _physics_process(dt:float)->void:
    if not _live():return
    var p:Vector3=game.player.global_position
    var mix:=0.
    for d:Gate in doors:
        if d.global_position.distance_squared_to(p)>DISTANCE*DISTANCE and d.progress<=0. and not d.desired:
            d.near=false
            continue
        var q:=d.to_local(p)
        var dz:=d.local_depth(q)
        if "lighting" in game and is_instance_valid(game.lighting):
            _light(d,game.lighting.dusk,game.lighting.night)
        if has_mixer and absf(q.x)<d.spec.halfway and q.z>d.spec.back and q.y>=d.spec.deck-.05 and q.y<d.spec.top:
            mix=maxf(mix,smoothstep(.03,2.884,-dz))
        var near:=d.at_handle(q)
        if near and not d.desired and _can_act() and (not d.near or game.guide.note_time<=0.):
            if game.guide.visible and game.guide.show_hud:
                game.guide.toast((d.spec.label if dz>0. else "返回门前")+"   ·   E 开门",4.35)
        d.near=near
        if d.desired or d.progress>0.:_drive(d,q,dt)
    if has_mixer and (mix_last>0. or mix>0.):
        # In the merged project A03 uses this optional sound control too.
        # A map jump clears this fixture's mix before it can mask a second room.
        mix_last=0. if p.x> -600. else lerpf(mix_last,mix,1.-exp(-dt*8.65))
        if mix_last<.0001:mix_last=0.
        game.sound.room_mix=mix_last
