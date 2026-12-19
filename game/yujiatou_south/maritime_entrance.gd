extends Node3D
## Y02: photo-front entrance on the separately mapped Maritime Building.
## Its short playable foyer is a game interpretation, not the museum or floor plan.
const TITLES_FONT:=preload("res://campus_hub/Hub-Sans.otf")
const WATCH_FONT:=preload("res://yujiatou_south/Y01-Watch.otf")
const ORIGIN:=Vector3(-66.2591659563697,0.,782.8969652022537)
const YAW:=-2.6637930969746434
const DECK:=1.872
const LINTEL:=4.293
const HALF:=1.69
const TRACK:=.878
const WIDTH:=18.40
const STAIR_BEGIN:=2.551
const STAIR_END:=7.517
const BACK:=-6.25
const FRAME:=54*9
const BLUEPRINT_NODES:=["Y02Portico","Y02Steps","Y02Foyer","Y02HingeL","Y02HingeR"]
const APPROACH_TEXT:="航海楼  ·  石阶入口"
const OPEN_TEXT:="E  ·  打开航海楼门"
const EXIT_TEXT:="E  ·  打开出口"
const INTERIOR_TEXT:="航海楼  ·  门厅为游戏设计"
const BOARD_TEXT:="门厅为游戏设计"
const ANGLE:=1.642
var active:=false
var desired:=false
var progress:=0.
var swing:=1.
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var housing:StaticBody3D
var game
var prompt:Label
var font:FontVariation
var samples:=[]
var previous_time:=Vector2(-1.,-1.)

func _matches(layout:Dictionary,obj:Node3D)->bool:
    if not is_instance_valid(obj) or not layout.has_all(["tris","mesh_keys"]) or layout.mesh_keys.count("w158654391")!=1:return false
    for key:String in BLUEPRINT_NODES:
        var found:=obj.find_child(key,true,false) as MeshInstance3D
        if not found or not found.mesh or found.mesh.get_surface_count()==0:return false
        var ref:=found.transform
        var hop:=found.get_parent()
        while hop is Node3D and hop!=obj:
            ref=hop.transform*ref
            hop=hop.get_parent()
        var at:=Vector3.ZERO
        if key=="Y02HingeL":at=Vector3(-HALF,0.,TRACK)
        if key=="Y02HingeR":at=Vector3(HALF,0.,TRACK)
        if ref.origin.distance_to(transform*at)>.0015:return false
        if ref.basis.x.distance_to(basis.x)>.0003 or ref.basis.y.distance_to(basis.y)>.0003 or ref.basis.z.distance_to(basis.z)>.0003:return false
        if key.begins_with("Y02Hinge"):
            var bb:=found.mesh.get_aabb()
            if absf(bb.size.x-HALF)>.035 or absf(bb.size.y-(LINTEL-DECK))>.10:return false
    var tris:Array=layout.tris
    if tris.size()<FRAME+18:return false
    var v:=[Vector3(-42.19538,.009,770.43632),Vector3(-91.20646,.009,795.8151),
        Vector3(-91.20646,4.681,795.8151),Vector3(-42.19538,4.681,770.43632)]
    var order:=[0,1,2,0,2,3]
    for j in 6:
        var i:=FRAME+3*j
        if Vector3(tris[i],tris[i+1],tris[i+2]).distance_to(v[order[j]])>.0002:return false
    return true

func _wall(out:Array,a:float,b:float,low:float,hi:float)->void:
    for q:Vector3 in [Vector3(b,low,0.),Vector3(a,low,0.),Vector3(a,hi,0.),
            Vector3(b,low,0.),Vector3(a,hi,0.),Vector3(b,hi,0.)]:
        var p:=transform*q
        out.append_array([p.x,p.y,p.z])

func _box(p:Vector3,s:Vector3,tilt:=0.,attach:PhysicsBody3D=null)->void:
    var b:=BoxShape3D.new()
    b.size=s
    var co:=CollisionShape3D.new()
    co.shape=b
    co.position=p
    co.rotation.x=tilt
    (attach if attach!=null else housing).add_child(co)

func _slope(a:Vector3,b:Vector3,w:float,h:float)->void:
    var v:=b-a
    var tilt:=atan2(-v.y,v.z)
    _box((a+b)*.5-Basis(Vector3.RIGHT,tilt)*Vector3(0.,h*.5,0.),Vector3(w,h,v.length()),tilt)

func prepare(layout:Dictionary,obj:Node3D)->void:
    name="MaritimeEntrance"
    position=ORIGIN
    rotation.y=YAW
    if not _matches(layout,obj):
        push_warning("Y02: original maritime collision retained; mismatched frontage.")
        return
    active=true
    var patch:Array=[]
    _wall(patch,-27.098595,-HALF,.009,4.681)
    _wall(patch,HALF,28.09351,.009,4.681)
    _wall(patch,-HALF,HALF,.009,DECK)
    _wall(patch,-HALF,HALF,LINTEL,4.681)
    var tris:Array=layout.tris
    for j in 18:tris[FRAME+j]=patch[j]
    tris.append_array(patch.slice(18))
    housing=StaticBody3D.new()
    housing.name="PhotoFrontage"
    add_child(housing)
    # Continuous grade under the 13 decorative rises. Maximum ideal
    # offset from visual tread height 72mm; no CharacterBody snaps/teleport.
    _slope(Vector3(0.,DECK,STAIR_BEGIN),Vector3(0.,0.,STAIR_END),WIDTH,.176)
    # Keep the low stone side walls and approach apron anchored to the ground.
    for i:float in [-1.,1.]:
        var x:=i*(WIDTH*.5+.104)
        _slope(Vector3(x,DECK+.146,STAIR_BEGIN),Vector3(x,.112,STAIR_END-.191),.205,.812)
        _box(Vector3(x,1.012,1.147),Vector3(.205,2.036,2.463))
        _box(Vector3(i*HALF+i*.115,3.082,.533),Vector3(.23,LINTEL-DECK,1.08))
        _box(Vector3(i*4.583,3.109,.663),Vector3(5.558,2.52,1.258))
        _box(Vector3(i*11.684,3.102,1.168),Vector3(9.11,2.523,.256))
        _box(Vector3(i*6.213,3.247,-3.125),Vector3(.282,2.75,6.51))
        _box(Vector3(i*5.298,2.179,-3.335),Vector3(.955,.654,2.111))
    _box(Vector3(0.,.931,1.214),Vector3(WIDTH,1.882,2.676))
    _box(Vector3(0.,DECK-.115,-3.258),Vector3(12.884,.23,6.531))
    _box(Vector3(0.,3.254,BACK),Vector3(12.749,2.77,.266))
    _box(Vector3(0.,4.591,-3.21),Vector3(12.713,.292,6.78))
    _box(Vector3(0.,4.439,.904),Vector3(3.68,.292,1.47))

func _piece(part:MeshInstance3D)->void:
    for i in part.mesh.get_surface_count():
        var old:=part.get_active_material(i)
        if not old or not old.resource_name.begins_with("Y02"):continue
        var k:=old.resource_name
        var material:=StandardMaterial3D.new()
        material.resource_name=k
        material.vertex_color_use_as_albedo=true
        material.roughness=.72
        if k in ["Y02DoorGlass","Y02ShadeGlass"]:
            material.albedo_color=Color(.44,.66,.705,.199) if k=="Y02DoorGlass" else Color(.31,.532,.565,.68)
            material.cull_mode=BaseMaterial3D.CULL_DISABLED
            material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            material.roughness=.24 if k=="Y02DoorGlass" else .29
            material.metallic=.19
        elif k=="Y02Etch":
            material.cull_mode=BaseMaterial3D.CULL_DISABLED
            material.emission_enabled=true
            material.emission=Color("87a8a6")
            material.emission_energy_multiplier=.24
        elif k=="Y02Lit":
            material.emission_enabled=true
            material.emission=Color("ffdfa4")
            material.emission_energy_multiplier=.52
        elif k=="Y02Board":
            material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        elif k=="Y02Frost":
            material.roughness=.51
            material.emission_enabled=true
            material.emission=Color("afbfbd")
            material.emission_energy_multiplier=.13
        part.set_surface_override_material(i,material)

func _sign(text:String,at:Vector3,size:float,c:Color,f:Font)->void:
    var item:=MeshInstance3D.new()
    item.name="MaritimeSign"+str(samples.size())
    var glyph:=TextMesh.new()
    glyph.text=text
    glyph.font=f
    glyph.font_size=144
    glyph.pixel_size=size/144.
    glyph.depth=.036 if at.z>0. else .008
    glyph.curve_step=.72
    var coat:=StandardMaterial3D.new()
    coat.albedo_color=c
    coat.metallic=.36 if at.z>0. else .085
    coat.roughness=.52
    if at.z<0.:
        coat.emission_enabled=true
        coat.emission=c
        coat.emission_energy_multiplier=.34
    glyph.material=coat
    item.mesh=glyph
    item.position=at-glyph.get_aabb().get_center()
    item.visibility_range_end=115. if at.z>0 else 48.
    item.visibility_range_end_margin=8.
    add_child(item)
    samples.append(item)

func finish(obj:Node3D)->void:
    if not active:return
    for k:String in BLUEPRINT_NODES:
        var part:=obj.find_child(k,true,false) as MeshInstance3D
        _piece(part)
        if k=="Y02Foyer":
            part.visibility_range_end=88.
            part.visibility_range_end_margin=7.
    for i in 2:
        var side:=float(2*i-1)
        var part:=obj.find_child(BLUEPRINT_NODES[3+i],true,false) as MeshInstance3D
        var body:=AnimatableBody3D.new()
        body.name="GlassLeft" if i==0 else "GlassRight"
        body.position=Vector3(side*HALF,0.,TRACK)
        body.sync_to_physics=false
        _box(Vector3(-side*(HALF-.026)*.5,(DECK+LINTEL)*.5,0.),Vector3(HALF+.004,LINTEL-DECK,.105),0.,body)
        part.owner=null
        part.get_parent().remove_child(part)
        part.transform=Transform3D.IDENTITY
        body.add_child(part)
        add_child(body)
        leaves.append(body)
    for at:Vector3 in [Vector3(0.,3.943,2.106),Vector3(-3.493,4.138,-2.12),
            Vector3(3.493,4.138,-2.12),Vector3(0.,4.138,-4.781)]:
        var light:=OmniLight3D.new()
        light.name="FoyerLight"+str(lamps.size())
        light.position=at
        light.omni_range=4.87
        light.omni_attenuation=1.44
        light.light_specular=.135
        light.shadow_enabled=false
        light.distance_fade_enabled=true
        light.distance_fade_begin=31.
        light.distance_fade_length=14.
        add_child(light)
        lamps.append(light)
    _light(.0,.0)
    _sign("航 海 楼",Vector3(0.,7.678,1.375),.816,Color("ccae76"),TITLES_FONT)
    _sign("航海楼",Vector3(1.353,3.551,BACK+.198),.371,Color("f2e0b9"),TITLES_FONT)
    _sign(BOARD_TEXT,Vector3(1.353,3.025,BACK+.198),.233,Color("c2d0c7"),WATCH_FONT)

func _light(dusk:float,night:float)->void:
    var t:=Vector2(dusk,night)
    if previous_time.distance_squared_to(t)<.000016:return
    previous_time=t
    for i in lamps.size():
        var lamp:=lamps[i]
        var c:=Color("ffefd1").lerp(Color("ffd196"),dusk*.55)
        lamp.light_color=c.lerp(Color("b6cddb"),.37-night*.23) if i==0 else c
        lamp.light_energy=(1.529+.615*dusk+.528*night)*(.74 if i==0 else 1.)

func _ready()->void:
    if not active:return
    game=get_parent().get_parent()
    process_mode=Node.PROCESS_MODE_PAUSABLE
    if not is_instance_valid(game) or not "hud" in game:return
    font=FontVariation.new()
    font.base_font=TITLES_FONT
    font.fallbacks=[WATCH_FONT]
    prompt=Label.new()
    prompt.name="MaritimeEntryPrompt"
    prompt.position=Vector2(39.,96.)
    prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
    prompt.add_theme_font_override("font",font)
    prompt.add_theme_font_size_override("font_size",18)
    prompt.add_theme_color_override("font_color",Color("ffdfab"))
    prompt.add_theme_color_override("font_shadow_color",Color(.018,.035,.058,.92))
    prompt.add_theme_constant_override("shadow_offset_x",1)
    prompt.add_theme_constant_override("shadow_offset_y",2)
    prompt.add_theme_constant_override("shadow_outline_size",3)
    prompt.hide()
    game.hud.add_child(prompt)

func _eligible()->bool:
    return active and leaves.size()==2 and is_instance_valid(game) and "player" in game and is_instance_valid(game.player) and game.player.is_inside_tree() and "guide" in game and is_instance_valid(game.guide) and game.guide.is_inside_tree()

func _can_act()->bool:
    return game.player.control_enabled and not game.unlocked and not game.view_index and not game.guide.visible

func _near(p:Vector3)->bool:
    return absf(p.x)<1.93 and absf(p.y-DECK)<.61 and absf(p.z-TRACK)<1.958

func _inside(p:Vector3)->bool:
    return absf(p.x)<6.135 and p.z<TRACK-.035 and p.z>BACK+.13 and absf(p.y-DECK)<.28

func _caption(p:Vector3)->String:
    if not _can_act():return ""
    if _inside(p):
        return INTERIOR_TEXT+("\n"+EXIT_TEXT if not desired and _near(p) else "")
    if _near(p) and not desired:return OPEN_TEXT
    if absf(p.x)<10.26 and p.z>2.647 and p.z<10.74 and p.y<DECK+.06:return APPROACH_TEXT
    return ""

func _physics_process(dt:float)->void:
    if not _eligible():return
    var p:=to_local(game.player.global_position)
    if absf(p.x)>51. or absf(p.z)>37.:
        if is_instance_valid(prompt) and prompt.visible:prompt.hide()
        if not desired and progress==0.:return
    if is_instance_valid(prompt):
        var caption:=_caption(p)
        if caption!=prompt.text:prompt.text=caption
        prompt.visible=caption!=""
    if "lighting" in game and is_instance_valid(game.lighting):
        _light(game.lighting.dusk,game.lighting.night)
    var d:=p.z-TRACK
    # Animation envelopes never close across the avatar, even on an immediate return.
    # No timeout to trap someone lingering in the doorway; reverse well before sweep.
    if desired and (d>5.25 or d< -4.81 or absf(p.x)>5.61 or absf(p.y-DECK)>2.87):desired=false
    if not desired and progress>0. and d<2.86 and d> -3.92 and absf(p.x)<5.08 and absf(p.y-DECK)<2.8:desired=true
    var blend:=move_toward(progress,1. if desired else 0.,dt*(1.51 if desired else 1.05))
    if blend==progress:return
    progress=blend
    var angle:=swing*ANGLE*smoothstep(0.,1.,progress)
    leaves[0].rotation.y=angle
    leaves[1].rotation.y=-angle

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if code!=KEY_E or not _eligible() or not _can_act():return
    if game.testing and event.device!=17:return
    var p:=to_local(game.player.global_position)
    if not _near(p) or desired:return
    # Double-action leaves swing away from the requesting side. Reversing
    # an active closure retains the current direction until fully shut.
    if progress<=.0001:swing=1. if p.z>=TRACK else -1.
    desired=true
    get_viewport().set_input_as_handled()

func _exit_tree()->void:
    if is_instance_valid(prompt):prompt.queue_free()
