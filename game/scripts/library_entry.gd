extends Node3D
## 南湖图书馆 B01 — a study of the entrance level, not a room survey.
## The center door and the atrium gallery are playable. Side areas are views.
## No ActionMap, scene switch, teleport, camera override or global input hook.
const ORIGIN:=Vector3(-917.06825,0.,564.3105)
const YAW:=-.012754320102119956
const Y:=5.4
const DECK:=5.425
const LIP:=36.704
const HALF:=1.384
const HIGH:=8.21
const WIDTH:=1.407
const TARGETS:=[
    [2440,-937.77,527.8265,42.300436,48.64,.25],
    [2441,-895.3945,528.367,42.507458,48.64,.25],
    [2445,-896.4945,600.7925,42.547493,48.64,.25],
    [2446,-938.8655,600.251,42.251427,48.64,.25],
    [2450,-916.600243,527.618485,17.55,3.94,.65],
    [2465,-917.536257,601.002515,17.55,3.94,.65]]
var active:=false
var structure:=StaticBody3D.new()
var panes:Array[AnimatableBody3D]=[]
var progress:=[0.,0.]
var desired:=[false,false]
var game
var last_hint:=-1
var glass:=StandardMaterial3D.new()
var bronze:=StandardMaterial3D.new()
var silver:=StandardMaterial3D.new()
var stripe:=StandardMaterial3D.new()
var anchors:Array[Vector3]=[]

func prepare(manifest:Dictionary)->void:
    name="LibraryEntrance"
    position=ORIGIN
    rotation.y=YAW
    structure.name="Gallery"
    add_child(structure)
    # Refuse edits to another layout. Keep all other ordered rows intact.
    var rows:Array=manifest.boxes
    for t:Array in TARGETS:
        var i:int=t[0]
        if i>=rows.size():return
        var r:Array=rows[i]
        if absf(r[0][0]-t[1])>.001 or absf(r[0][2]-t[2])>.001 or r[3]!=1 or r[4]!="":return
        if absf(r[1][0]-t[3])>.001 or absf(r[1][1]-t[4])>.001 or absf(r[1][2]-t[5])>.001:return
    active=true
    for t:Array in TARGETS:
        var r:Array=rows[t[0]]
        var center:=Vector3(r[0][0],r[0][1],r[0][2])
        var oldpos:=transform.affine_inverse()*center
        var axis:=Basis(Vector3.UP,r[2])*Vector3.RIGHT
        var dir:float=axis.dot(basis.x)
        # Trim the end closest to the central leaves. The opposite end,
        # original Y span, angle, thickness and collision layer stay fixed.
        var polarity:float=signf(oldpos.x) if t[0]<2450 else -1.
        var length:float=r[1][0]
        var dr:float=(polarity*HALF-oldpos.x)/dir
        if signf(dir)*polarity>0.:
            center+=axis*(dr+length*.5)*.5
            r[1][0]=length*.5-dr
        else:
            center+=axis*(dr-length*.5)*.5
            r[1][0]=length*.5+dr
        r[0]=[center.x,center.y,center.z]
        if t[0]>=2450:
            # Other half of each split center collider. No whole-wall toggle.
            _bar(Vector3((HALF+8.775)*.5,7.366,oldpos.z),Vector3(8.775-HALF,3.94,.65))
    for s:float in [-1.,1.]:
        _bar(Vector3(0.,(48.64+HIGH)*.5,s*36.217),Vector3(HALF*2.,48.64-HIGH,.25))
        _bar(Vector3(0.,(9.336+HIGH)*.5,s*36.695),Vector3(HALF*2.,9.336-HIGH,.65))
        _bar(Vector3(0.,2.69,s*36.217),Vector3(HALF*2.,5.38,.25))
        # The pad spans the tiny surveyed-footprint/parametric-frame mismatch.
        _bar(Vector3(0.,DECK-.12,s*23.317),Vector3(39.56,.24,25.91))
        _bar(Vector3(s*16.7,DECK-.12,0.),Vector3(6.2,.24,20.82))
        _bar(Vector3(s*19.704,8.,0.),Vector3(.46,5.23,72.44))
        _bar(Vector3(0.,9.84,s*24.98),Vector3(39.69,.39,22.82))
        _bar(Vector3(s*17.218,9.73,0.),Vector3(5.22,.31,27.99))
        _bar(Vector3(0.,10.2,s*14.218),Vector3(39.58,1.526,.649))
        _bar(Vector3(s*14.814,10.2,0.),Vector3(.62,1.526,28.4))
        _bar(Vector3(0.,6.052,s*10.527),Vector3(27.265,1.317,.325))
        _bar(Vector3(s*13.717,6.052,0.),Vector3(.318,1.317,20.912))
        # Only the player is kept out of the sunken court; the camera can look across it.
        _bar(Vector3(0.,8.052,s*10.527),Vector3(27.265,2.718,.163),2)
        _bar(Vector3(s*13.717,8.052,0.),Vector3(.163,2.718,20.912),2)
        for t:float in [-1.,1.]:
            for x:float in [4.54,13.6]:
                for v:float in [19.38,27.49]:
                    _bar(Vector3(t*x,7.6,s*v),Vector3(.943,4.53,.943))
                _bar(Vector3(t*x,13.04,s*10.84),Vector3(.952,15.48,.952))
            _bar(Vector3(s*14.04,13.04,t*3.49),Vector3(.952,15.48,.952))
            _bar(Vector3(t*8.82,5.733,s*13.22),Vector3(3.52,.632,1.62))
            _bar(Vector3(t*8.82,6.121,s*13.22),Vector3(3.55,.237,.61))
            _bar(Vector3(t*5.98,7.02,s*12.16),Vector3(.211,3.275,.211))
            _bar(Vector3(t*12.003,5.747,s*12.18),Vector3(.85,.71,.85))
            _bar(Vector3(t*12.003,6.662,s*12.18),Vector3(.652,1.156,.652))
    _doors()
    _lighting()

func finish(obj:Node)->void:
    if not active:
        push_warning("B01: different library footprint; entrances remain sealed.")
    var silk:=StandardMaterial3D.new()
    silk.resource_name="B01Linen"
    silk.vertex_color_use_as_albedo=true
    silk.roughness=.96
    silk.cull_mode=BaseMaterial3D.CULL_DISABLED
    silk.emission_enabled=true
    silk.emission=Color("4b8963")
    silk.emission_energy_multiplier=.58
    for mesh:MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
        if mesh.name not in [&"B01Veil",&"B01Interior"]:continue
        mesh.visibility_range_end=92.
        mesh.visibility_range_end_margin=8.
        if mesh.name==&"B01Veil":
            mesh.material_override=silk
            mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _bar(pos:Vector3,size:Vector3,layer:=1)->void:
    var box:=CollisionShape3D.new()
    var form:=BoxShape3D.new()
    form.size=size
    box.shape=form
    box.position=pos
    if layer==1:
        structure.add_child(box)
    else:
        if not has_node("RailLimits"):
            var rail:=StaticBody3D.new()
            rail.name="RailLimits"
            rail.collision_layer=2
            add_child(rail)
        get_node("RailLimits").add_child(box)

func _part(node:Node3D,pos:Vector3,sz:Vector3,mat:Material)->void:
    var piece:=MeshInstance3D.new()
    var m:=BoxMesh.new()
    m.size=sz
    piece.mesh=m
    piece.position=pos
    piece.material_override=mat
    piece.visibility_range_end=100.
    piece.visibility_range_end_margin=5.
    piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.add_child(piece)

func _doors()->void:
    glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.albedo_color=Color(.29,.454,.558,.44)
    glass.roughness=.215
    glass.metallic=.28
    silver.albedo_color=Color("57616a")
    silver.metallic=.62
    silver.roughness=.37
    bronze.albedo_color=Color("d6b68a")
    bronze.metallic=.51
    bronze.roughness=.343
    stripe.albedo_color=Color("aec5c3")
    stripe.emission_enabled=true
    stripe.emission=Color("42545c")
    var h:=HIGH-Y
    for s:float in [-1.,1.]:
        for t:float in [-1.,1.]:
            var gate:=AnimatableBody3D.new()
            gate.name=("South" if s>0 else "North")+("East" if t>0 else "West")
            gate.sync_to_physics=false
            gate.position=Vector3(t*WIDTH*.5,Y+h*.5,s*LIP)
            anchors.append(gate.position)
            panes.append(gate)
            var shape:=CollisionShape3D.new()
            var rect:=BoxShape3D.new()
            rect.size=Vector3(WIDTH,h,.114)
            shape.shape=rect
            gate.add_child(shape)
            _part(gate,Vector3.ZERO,Vector3(WIDTH-.026,h-.1,.028),glass)
            for v:float in [-1.,1.]:
                _part(gate,Vector3(v*(WIDTH*.5-.018),0.,0.),Vector3(.036,h,.078),silver)
                _part(gate,Vector3(0.,v*(h*.5-.049),0.),Vector3(WIDTH,.098,.086),silver)
                _part(gate,Vector3(-t*.507,-.214,v*.072),Vector3(.039,.907,.052),bronze)
            _part(gate,Vector3(0.,-.132,0.),Vector3(WIDTH-.064,.055,.035),stripe)
            add_child(gate)

func _lighting()->void:
    # Local practicals, not a global exposure or sun change.
    var kit:=Node3D.new()
    kit.name="GalleryLights"
    add_child(kit)
    for p:Vector3 in [Vector3(0,8.84,-31.64),Vector3(0,8.84,31.64),Vector3(0,8.86,-18.51),Vector3(0,8.86,18.51),
            Vector3(-16.23,8.92,0),Vector3(16.23,8.92,0),Vector3(0,10.23,-5.27),Vector3(0,10.23,5.27)]:
        var lamp:=OmniLight3D.new()
        var court:=absf(p.z)<6. and absf(p.x)<1.
        lamp.position=p
        lamp.omni_range=15.3 if court else 10.3
        lamp.light_energy=4.21 if court else 3.04
        lamp.omni_attenuation=1.01
        lamp.light_color=Color("def7e7") if court else Color("ffe7c8")
        lamp.light_specular=.15
        lamp.shadow_enabled=false
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=27.
        lamp.distance_fade_length=13.
        kit.add_child(lamp)

func _ready()->void:
    game=get_parent().get_parent()
    process_mode=Node.PROCESS_MODE_PAUSABLE

func _near(p:Vector3)->int:
    if absf(p.x)>1.72 or absf(p.y-Y)>1.38 or absf(absf(p.z)-LIP)>2.37:return -1
    return 0 if p.z<0. else 1

func _physics_process(dt:float)->void:
    if not active or not is_instance_valid(game) or not "player" in game or not "guide" in game or not is_instance_valid(game.player) or not game.player.is_inside_tree():return
    var p:=to_local(game.player.global_position)
    if p.length_squared()>120.*120. and not desired.has(true) and progress[0]==0. and progress[1]==0.:
        last_hint=-1
        return
    var near:=_near(p)
    if near!=-1 and not desired[near] and game.guide.page==game.guide.WALK and (near!=last_hint or game.guide.note_time<=0.):
        if game.guide.visible and game.guide.show_hud and not game.guide.capturing:
            game.guide.toast(("图书馆北门" if near==0 else "图书馆南门")+"   ·   按 E 开门",4.8)
    last_hint=near
    for i in 2:
        var dist:=Vector2(p.x,p.z-anchors[2*i].z)
        # Even a fully extended chase camera has cleared the door before closing.
        if desired[i] and dist.length_squared()>100. and absf(dist.y)>1.7:desired[i]=false
        if progress[i]>0. and progress[i]<1. and absf(dist.x)<2. and absf(dist.y)<1.31:desired[i]=true
        var amount:=move_toward(progress[i],1. if desired[i] else 0.,dt*1.88)
        if amount==progress[i]:continue
        progress[i]=amount
        var slide:=smoothstep(0.,1.,amount)*1.451
        for j in range(i*2,i*2+2):
            var a:=anchors[j]
            panes[j].position=a+Vector3(signf(a.x)*slide,0.,0.)

func _unhandled_input(event:InputEvent)->void:
    if not active or not event is InputEventKey or not event.pressed or event.echo:return
    if event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not is_instance_valid(game) or not "player" in game or not "guide" in game or not is_instance_valid(game.player) or not game.player.control_enabled:return
    if game.player.postcard or game.guide.page!=game.guide.WALK or game.guide.capturing:return
    var side:=_near(to_local(game.player.global_position))
    if side<0:return
    get_viewport().set_input_as_handled()
    if not desired[side]:
        desired[side]=true
        if game.guide.visible and game.guide.show_hud:game.guide.toast("图书馆   ·   南北门可通行，侧廊可绕行",3.)
