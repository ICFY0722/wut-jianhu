extends Node3D
## Y01. An interpreted threshold within the original Yujiatou planetarium.
## Coordinates below are local to the previously closed bay. No teleport,
## camera replacement, global actions, save data or changes to other sites.
const FONT:=preload("res://yujiatou_south/Y01-Watch.otf")
const ORIGIN:=Vector3(23.82253437,0.,703.04430955)
const YAW:=-1.076375974109931
const DECK:=.441
const LINTEL:=2.923
const HALF:=1.345
const TRACK:=.266
const FRAME:=1085*9
const PANEL_TEXT:="天象馆  ·  门厅为游戏设计"
const OPEN_TEXT:="E  ·  打开天象馆门"
const EXIT_TEXT:="E  ·  打开出口"
const ON_TEXT:="F  ·  点亮星图"
const OFF_TEXT:="沿斗口两星向外看，十字标出北极星。   F  ·  收起连线"
const APPROACH_TEXT:="天象馆入口  ·  台阶或侧坡"
const FRAME_NODES:=["Y01Quay","Y01Cabin","Y01Thread","Y01Port","Y01Starboard"]
var active:=false
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var housing:StaticBody3D
var game
var prompt:Label
var thread:MeshInstance3D
var thread_material:StandardMaterial3D
var desired:=false
var progress:=0.
var lit:=false
var glow:=0.
var previous_time:=Vector2(-1.,-1.)
var local_mix:=0.
var original_db:=-17.5
var applied_mix:=false

func _v(row:Array)->Vector3:
    return Vector3(row[0],row[1],row[2])

func _matches(layout:Dictionary,obj:Node)->bool:
    if not is_instance_valid(obj) or not layout.has_all(["boxes","tris","mesh_keys"]):return false
    for key in FRAME_NODES:
        var part:=obj.find_child(key,true,false) as MeshInstance3D
        if not part or not part.mesh or part.mesh.get_surface_count()==0:return false
        var pos:=part.transform
        var parent:=part.get_parent()
        while parent is Node3D and parent!=obj:
            pos=parent.transform*pos
            parent=parent.get_parent()
        var expected:=Vector3.ZERO
        if key=="Y01Port":expected=Vector3(-HALF*.5,0.,TRACK)
        if key=="Y01Starboard":expected=Vector3(HALF*.5,0.,TRACK)
        if pos.origin.distance_to(transform*expected)>.0015:return false
        if pos.basis.x.distance_to(basis.x)>.0003 or pos.basis.y.distance_to(basis.y)>.0003 or pos.basis.z.distance_to(basis.z)>.0003:return false
        if key=="Y01Port" or key=="Y01Starboard":
            var bounds:=part.mesh.get_aabb()
            if absf(bounds.size.x-HALF)>.01 or absf(bounds.size.y-(LINTEL-DECK))>.04:return false
    var ks:Array=layout.mesh_keys
    if ks.count("w1216414494")!=1:return false
    var rows:Array=layout.boxes
    var tri:Array=layout.tris
    if rows.size()<7 or tri.size()<FRAME+18:return false
    for i in 3:
        var b:Array=rows[4+i]
        var height:=DECK-.147*i
        var center:=transform*Vector3(0.,height*.5,.4085+.405*i)
        if b.size()!=5 or b[3]!=1 or b[4]!="" or absf(float(b[2])-YAW)>.00001:return false
        if _v(b[0]).distance_to(center)>.0004 or _v(b[1]).distance_to(Vector3(7.22,height,.408))>.0002:return false
    var base:=[Vector3(10.92504,.001,679.11928),Vector3(28.71328,.001,712.11671),
        Vector3(28.71328,14.002,712.11671),Vector3(10.92504,14.002,679.11928)]
    var corners:=[0,1,2,0,2,3]
    for i in 6:
        var j:=FRAME+3*i
        if Vector3(tri[j],tri[j+1],tri[j+2]).distance_to(base[corners[i]])>.0002:return false
    return true

func _wall(faces:Array,a:float,b:float,bottom:float,top:float)->void:
    for q:Vector3 in [Vector3(a,bottom,0.),Vector3(b,bottom,0.),Vector3(b,top,0.),
            Vector3(a,bottom,0.),Vector3(b,top,0.),Vector3(a,top,0.)]:
        var pt:=transform*q
        faces.append_array([pt.x,pt.y,pt.z])

func _row(c:Vector3,size:Vector3)->Array:
    var w:=transform*c
    return [[w.x,w.y,w.z],[size.x,size.y,size.z],YAW,1,""]

func _box(pos:Vector3,size:Vector3,tilt:=Vector3.ZERO,parent:PhysicsBody3D=null)->void:
    var item:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=size
    item.shape=shape
    item.position=pos
    item.rotation=tilt
    (parent if parent!=null else housing).add_child(item)

func _slope(a:Vector3,b:Vector3,across:float,thick:float,side:bool)->void:
    # Continuous contact envelope under the three visible treads; equivalent
    # to a +/-73.5 mm offset at the edge of a riser, no vertical player snaps.
    var shift:=b-a
    var tilt:=Vector3(0.,0.,atan2(shift.y,shift.x)) if side else Vector3(atan2(-shift.y,shift.z),0.,0.)
    var pad:=Basis.from_euler(tilt)*Vector3(0.,thick*.5,0.)
    var size:=Vector3(shift.length(),thick,across) if side else Vector3(across,thick,shift.length())
    _box((a+b)*.5-pad,size,tilt)

func prepare(layout:Dictionary,obj:Node)->void:
    name="PlanetariumEntrance"
    position=ORIGIN
    rotation.y=YAW
    if not _matches(layout,obj):
        push_warning("Y01: incompatible maritime bay; retained the original wall.")
        return
    active=true
    var faces:Array=[]
    _wall(faces,-27.18,-HALF,.001,14.002)
    _wall(faces,HALF,10.306712,.001,14.002)
    _wall(faces,-HALF,HALF,.001,DECK)
    _wall(faces,-HALF,HALF,LINTEL,14.002)
    # Reuse the legacy two triangle slots, then append the six additional
    # triangles. Other buildings, ground, viaduct and bridge remain untouched.
    var triangles:Array=layout.tris
    for i in 18:triangles[FRAME+i]=faces[i]
    triangles.append_array(faces.slice(18))
    var rows:Array=layout.boxes
    rows[4]=_row(Vector3(0.,.231,.9375),Vector3(7.22,.42,2.105))
    rows[5]=_row(Vector3(0.,.231,-2.94),Vector3(6.664,.42,5.65))
    rows[6]=_row(Vector3(0.,3.355,.825),Vector3(7.654,.316,2.42))
    housing=StaticBody3D.new()
    housing.name="Gallery"
    add_child(housing)
    _slope(Vector3(0.,DECK,1.99),Vector3(0.,0.,3.13),7.22,.19,false)
    _slope(Vector3(-9.61,0.,1.3625),Vector3(-3.61,DECK,1.3625),1.635,.18,true)
    # Paired handrails on ramp and steps. Collision follows their actual
    # slope and end points, never seals the top junction to the landing.
    for z in [.59,2.135]:
        _slope(Vector3(-9.596,.934,z),Vector3(-3.624,1.368,z),.081,1.018,true)
    for s:float in [-1.,1.]:
        _slope(Vector3(3.555*s,1.369,2.09),Vector3(3.555*s,.923,3.138),.109,1.215,false)
        _box(Vector3(3.333*s,1.83,.046),Vector3(.389,2.772,.911))
        _box(Vector3(2.253*s,1.691,.057),Vector3(1.816,2.502,.197))
        _box(Vector3(3.376*s,1.829,-2.828),Vector3(.221,2.8,5.756))
        _box(Vector3(3.208*s,2.05,-2.80),Vector3(.116,2.608,2.496))
        for z in [-4.261,-1.34]:_box(Vector3(3.215*s,1.902,z),Vector3(.20,2.433,.232))
        _box(Vector3(2.95*s,.69,-2.79),Vector3(.548,.52,1.981))
        _box(Vector3(3.215*s,1.148,-2.79),Vector3(.084,.453,1.981))
        _box(Vector3(3.088*s,3.09,-2.939),Vector3(.425,.247,5.365))
    _box(Vector3(3.555,.912,1.335),Vector3(.105,.972,1.602))
    _box(Vector3(0.,1.825,-5.558),Vector3(6.747,2.803,.393))
    _box(Vector3(0.,3.271,-2.881),Vector3(6.867,.226,5.831))
    _box(Vector3(0.,3.071,.092),Vector3(6.532,.296,.603))

func _finish_piece(part:MeshInstance3D)->void:
    for i in part.mesh.get_surface_count():
        var base:=part.get_active_material(i)
        if not base or not base.resource_name.begins_with("Y01"):continue
        var finish:=StandardMaterial3D.new()
        finish.resource_name=base.resource_name
        finish.vertex_color_use_as_albedo=true
        finish.roughness=.78
        if base.resource_name=="Y01Glass":
            finish.albedo_color=Color(.35,.61,.694,.256)
            finish.cull_mode=BaseMaterial3D.CULL_DISABLED
            finish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            finish.metallic=.17
            finish.roughness=.19
        elif base.resource_name=="Y01Etch":
            finish.cull_mode=BaseMaterial3D.CULL_DISABLED
            finish.emission_enabled=true
            finish.emission=Color("74999e")
            finish.emission_energy_multiplier=.28
        elif base.resource_name=="Y01Panel":
            # Colour carried by the original, untextured exhibit geometry.
            finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        elif base.resource_name=="Y01Stars":
            finish.emission_enabled=true
            finish.emission=Color("ffe6a8")
            finish.emission_energy_multiplier=1.04
        elif base.resource_name=="Y01Thread":
            finish.emission_enabled=true
            finish.emission=Color("a0d9df")
            finish.emission_energy_multiplier=0.
            thread_material=finish
        part.set_surface_override_material(i,finish)

func finish(obj:Node3D)->void:
    if not active:
        var rejected:=obj.find_child("Y01Thread",true,false) as MeshInstance3D
        if rejected:rejected.hide()
        return
    for key in FRAME_NODES:
        var part:=obj.find_child(key,true,false) as MeshInstance3D
        _finish_piece(part)
        if key=="Y01Cabin":
            part.visibility_range_end=88.
            part.visibility_range_end_margin=8.
        if key=="Y01Thread":
            thread=part
            thread.visible=false
            thread.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for i in 2:
        var side:=float(i*2-1)
        var item:=obj.find_child(FRAME_NODES[3+i],true,false) as MeshInstance3D
        var body:=AnimatableBody3D.new()
        body.sync_to_physics=false
        body.name="PortGlass" if i==0 else "StarboardGlass"
        body.position=Vector3(side*HALF*.5,0.,TRACK)
        _box(Vector3(0.,(DECK+LINTEL)*.5,0.),Vector3(HALF,LINTEL-DECK,.105),Vector3.ZERO,body)
        item.owner=null
        item.get_parent().remove_child(item)
        item.transform=Transform3D.IDENTITY
        body.add_child(item)
        add_child(body)
        leaves.append(body)
    for at:Vector3 in [Vector3(0.,2.651,-1.298),Vector3(-1.421,2.487,-3.9),Vector3(1.42,2.487,-3.9)]:
        var lamp:=OmniLight3D.new()
        lamp.name="CabinLight"+str(lamps.size())
        lamp.position=at
        lamp.omni_range=3.94
        lamp.omni_attenuation=1.29
        lamp.light_specular=.12
        lamp.shadow_enabled=false
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=20.
        lamp.distance_fade_length=13.
        add_child(lamp)
        lamps.append(lamp)
    _light(0.,0.)

func _light(dusk:float,night:float)->void:
    var t:=Vector2(dusk,night)
    if previous_time.distance_squared_to(t)<.000016:return
    previous_time=t
    for i in lamps.size():
        var lamp:=lamps[i]
        var warm:=Color("ffefce").lerp(Color("ffd09c"),.61*dusk)
        lamp.light_color=Color("d5f2fc").lerp(warm,.38+.37*night) if i==0 else warm
        lamp.light_energy=(1.35+.63*dusk+.441*night)*(.85 if i==0 else 1.)

func _ready()->void:
    if not active:return
    game=get_parent().get_parent() if get_parent()!=null else null
    process_mode=Node.PROCESS_MODE_PAUSABLE
    if not is_instance_valid(game) or not "hud" in game:return
    prompt=Label.new()
    prompt.name="SkyWatchPrompt"
    prompt.position=Vector2(39.,96.)
    prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
    prompt.add_theme_font_override("font",FONT)
    prompt.add_theme_font_size_override("font_size",18)
    prompt.add_theme_color_override("font_color",Color("ffdc9f"))
    prompt.add_theme_color_override("font_shadow_color",Color(.023,.05,.105,.86))
    prompt.add_theme_constant_override("shadow_offset_x",1)
    prompt.add_theme_constant_override("shadow_offset_y",2)
    prompt.add_theme_constant_override("shadow_outline_size",3)
    prompt.hide()
    game.hud.add_child(prompt)
    if "ambience" in game and is_instance_valid(game.ambience):
        original_db=game.ambience.volume_db

func _eligible()->bool:
    return active and leaves.size()==2 and is_instance_valid(game) and "player" in game and is_instance_valid(game.player) and game.player.is_inside_tree() and "guide" in game and is_instance_valid(game.guide) and game.guide.is_inside_tree()

func _can_act()->bool:
    return game.player.control_enabled and not game.unlocked and not game.view_index and not game.guide.visible

func _near(p:Vector3)->bool:
    return absf(p.x)<1.764 and absf(p.z-TRACK)<2.204 and absf(p.y-DECK)<.725

func _inside(p:Vector3)->bool:
    return absf(p.x)<3.32 and p.z> -5.5 and p.z<.086 and p.y>DECK-.062 and p.y<2.97

func _chart(p:Vector3)->bool:
    return _inside(p) and p.z< -1.326 and absf(p.x)<2.91

func _caption(p:Vector3)->String:
    if not _can_act():return ""
    if _inside(p):
        var hint:=""
        if _chart(p):hint=OFF_TEXT if lit else ON_TEXT
        elif _near(p) and not desired:hint=EXIT_TEXT
        return PANEL_TEXT+("\n"+hint if hint!="" else "")
    if _near(p) and not desired:return OPEN_TEXT
    if p.z>2.42 and p.z<8.5 and absf(p.x)<4.5 and not desired:return APPROACH_TEXT
    return ""

func _mix(amount:float)->void:
    if not "ambience" in game or not is_instance_valid(game.ambience):return
    game.ambience.volume_db=original_db-amount*7.8
    applied_mix=amount>0.

func _physics_process(dt:float)->void:
    if not _eligible():return
    var p:=to_local(game.player.global_position)
    if absf(p.z)>35. or absf(p.x)>35.:
        if is_instance_valid(prompt) and prompt.visible:prompt.hide()
        if not desired and progress<=0. and local_mix<=0. and not lit and glow<=0.:return
    if is_instance_valid(prompt):
        var text:=_caption(p)
        if text!=prompt.text:prompt.text=text
        prompt.visible=text!=""
    if "lighting" in game and is_instance_valid(game.lighting):
        _light(game.lighting.dusk,game.lighting.night)
    var indoors:=_inside(p)
    if local_mix>0. or indoors:
        var target:=smoothstep(.09,2.386,-p.z) if indoors else 0.
        # Slew-limit at sprint speed as well: at 60 Hz, less than 0.252 dB/tick.
        local_mix=move_toward(local_mix,lerpf(local_mix,target,1.-exp(-dt*8.3)),dt*1.93)
        if local_mix<.0001:local_mix=0.
        _mix(local_mix)
    if lit and not indoors:lit=false
    var k:=move_toward(glow,1. if lit else 0.,dt*(2.65 if lit else 4.))
    if k!=glow:
        glow=k
        thread.visible=glow>.003
        if is_instance_valid(thread_material):
            thread_material.emission_energy_multiplier=1.026*glow
            thread_material.albedo_color=Color.WHITE*maxf(.02,glow)
    var d:=p.z-TRACK
    # Open on E only; continue to hold both panels well clear of the capsule.
    # Never close based on a timeout, including when walking the side ramp.
    if desired and (d>5.65 or d< -3.276 or absf(p.x)>5.204 or absf(p.y-DECK)>3.25):
        desired=false
    if not desired and progress>0. and absf(d)<2.845 and absf(p.x)<4.552 and absf(p.y-DECK)<2.9:
        desired=true
    var next:=move_toward(progress,1. if desired else 0.,dt*(1.486 if desired else 1.037))
    if next==progress:return
    progress=next
    var shift:=HALF*.5+1.396*smoothstep(0.,1.,progress)
    leaves[0].position.x=-shift
    leaves[1].position.x=shift

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if code not in [KEY_E,KEY_F] or not _eligible() or not _can_act():return
    if game.testing and event.device!=17:return
    var p:=to_local(game.player.global_position)
    if code==KEY_E and _near(p) and not desired:
        desired=true
    elif code==KEY_F and _chart(p):
        lit=not lit
    else:return
    get_viewport().set_input_as_handled()

func _exit_tree()->void:
    if applied_mix and is_instance_valid(game):_mix(0.)
    if is_instance_valid(prompt):prompt.queue_free()
