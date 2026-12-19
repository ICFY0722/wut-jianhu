extends Node3D
## A03. Continuous vestibule behind the upper center doors, not a room survey.
## World-space +Z is the plaza. No player transforms, camera or scene changes.
const DECK := 6.12
const LIP := 13.071
const TOP := 8.764
const HALF := 1.224
const ANGLE := 1.554
const CLEAR := 9.24
const PATCH := [
    [41, Vector3(-.0255,38.7,11.829), Vector3(75.642,77.4,.245), -PI],
    [48, Vector3(0.,9.63,12.68), Vector3(23.61,8.21,.765), 0.],
    [51, Vector3(0.,3.06,16.8), Vector3(23.59,6.12,10.12), 0.]]
var active := false
var shell := StaticBody3D.new()
var leaves:Array[AnimatableBody3D] = []
var lamps:Array[OmniLight3D] = []
var progress := 0.
var desired := false
var approach := 1.
var nearby := false
var game
var room_mix := 0.
var cached_sun := Vector2(-1.,-1.)

func _v(r:Array)->Vector3:
    return Vector3(r[0],r[1],r[2])

func _box(pos:Vector3,size:Vector3,parent:PhysicsBody3D=shell)->void:
    var shape:=BoxShape3D.new()
    shape.size=size
    var component:=CollisionShape3D.new()
    component.shape=shape
    component.position=pos
    parent.add_child(component)

func _span(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    _box(Vector3(x0+x1,y0+y1,z0+z1)*.5,Vector3(x1-x0,y1-y0,z1-z0))

func _split(row:Array,half_width:float)->void:
    # Keep indices untouched for the northern overlays. Left part stays
    # in the original row and cell builder; right part is a local fixture.
    var point:=_v(row[0])
    var size:=_v(row[1])
    var left:=point.x-size.x*.5
    var right:=point.x+size.x*.5
    row[0][0]=(left-half_width)*.5
    row[1][0]=-half_width-left
    _box(Vector3((half_width+right)*.5,point.y,point.z),Vector3(right-half_width,size.y,size.z))

func prepare(layout:Dictionary)->void:
    name="AiteEntrance"
    shell.name="Gallery"
    add_child(shell)
    var rows:Array=layout.boxes
    for spec:Array in PATCH:
        if rows.size()<=spec[0]:return
        var row:Array=rows[spec[0]]
        if row.size()!=5 or row[3]!=1 or row[4]!="" or absf(row[2]-spec[3])>.0001:return
        if _v(row[0]).distance_to(spec[1])>.0005 or _v(row[1]).distance_to(spec[2])>.0005:return
    active=true
    # Only the in-memory split at rows 41 and 48. Keep the old stair
    # plane and slab, the remaining 75 m wall and both original side bays.
    _split(rows[41],3.785)
    _split(rows[48],3.785)
    _span(-3.785,3.785,0.,DECK,11.7065,11.9515)
    _span(-3.785,3.785,13.151,77.4,11.7065,11.9515)
    _span(-3.785,3.785,5.525,DECK,12.2975,13.0625)
    _span(-3.785,3.785,13.151,13.735,12.2975,13.0625)
    _span(-3.785,3.785,TOP,13.151,12.958,13.133)
    # One flush plane runs under the foyer, joining the old granite slab.
    # Nothing below the landing, beyond the back wall or above is opened.
    _span(-4.944,4.944,5.852,DECK,1.152,11.769)
    _span(-4.944,4.944,13.151,13.46,1.152,13.155)
    _span(-4.944,4.944,DECK,13.2,1.019,1.416)
    _span(-3.488,3.488,7.294,11.499,1.413,1.732)
    _span(-4.822,4.822,12.781,13.19,9.886,10.223)
    for s:float in [-1.,1.]:
        _box(Vector3(s*2.5045,(DECK+TOP)*.5,13.042),Vector3(2.561,TOP-DECK,.166))
        _box(Vector3(s*3.794,9.656,11.547),Vector3(.193,7.098,3.185))
        _box(Vector3(s*4.338,9.654,10.102),Vector3(1.299,7.1,.322))
        _box(Vector3(s*4.867,9.654,5.692),Vector3(.314,7.1,9.077))
        for z:float in [2.09,9.578]:
            _box(Vector3(s*4.591,9.655,z),Vector3(.494,7.1,.512))
        _box(Vector3(s*4.656,9.46,5.763),Vector3(.15,5.646,4.733))
        _box(Vector3(s*4.15,6.381,5.755),Vector3(.79,.539,3.088))
        _box(Vector3(s*4.497,6.914,5.755),Vector3(.134,.499,3.055))
        _box(Vector3(s*4.122,6.397,8.354),Vector3(.671,.598,.671))
        _box(Vector3(s*4.122,7.194,8.354),Vector3(.607,1.049,.607))

func finish(obj:Node)->void:
    if not active:
        push_warning("A03: different footprint; keep the original entrance sealed.")
        return
    var inside:=obj.find_child("A03Vestibule",true,false) as MeshInstance3D
    var west:=obj.find_child("A03West",true,false) as MeshInstance3D
    var east:=obj.find_child("A03East",true,false) as MeshInstance3D
    if not (inside and west and east):
        active=false
        _span(-HALF,HALF,DECK,TOP,12.972,13.125)
        push_warning("A03: matching GLB not found; entrance remains closed.")
        return
    for item:MeshInstance3D in [inside,west,east]:
        # One double-sided transparent surface per set of glass lights.
        # Keep the campus's original satin/stone/lamp shaders on all metalwork.
        for i in item.mesh.get_surface_count():
            var mat:Material=item.get_active_material(i)
            if mat and mat.resource_name in ["A03Frost","A03Leaf"]:
                var satin:=StandardMaterial3D.new()
                satin.resource_name=mat.resource_name
                satin.vertex_color_use_as_albedo=true
                satin.cull_mode=BaseMaterial3D.CULL_DISABLED
                satin.roughness=.8
                if mat.resource_name=="A03Frost":
                    satin.emission_enabled=true
                    satin.emission=Color("738c8e")
                    satin.emission_energy_multiplier=.21
                item.set_surface_override_material(i,satin)
            if mat and mat.resource_name=="A03Glass":
                var clear:=StandardMaterial3D.new()
                clear.resource_name="A03Glass"
                clear.cull_mode=BaseMaterial3D.CULL_DISABLED
                clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
                clear.albedo_color=Color(.326,.567,.663,.239)
                clear.metallic=.23
                clear.roughness=.191
                item.set_surface_override_material(i,clear)
    # Imported pivots, meshes and both physical leaves are in the same frame.
    for i in 2:
        var s:=float(i*2-1)
        var panel:MeshInstance3D=west if i==0 else east
        var hinge:=AnimatableBody3D.new()
        hinge.name="WestPivot" if i==0 else "EastPivot"
        hinge.sync_to_physics=false
        hinge.position=Vector3(s*HALF,DECK,LIP)
        _box(Vector3(-s*HALF*.5,1.341,0.),Vector3(HALF,2.602,.094),hinge)
        _box(Vector3(-s*1.05,1.13,0.),Vector3(.06,.792,.326),hinge)
        panel.owner=null
        panel.get_parent().remove_child(panel)
        panel.transform=Transform3D.IDENTITY
        hinge.add_child(panel)
        leaves.append(hinge)
        add_child(hinge)
    var kit:=Node3D.new()
    kit.name="LocalLights"
    add_child(kit)
    for at:Vector3 in [Vector3(0.,10.12,10.592),Vector3(-2.037,10.55,6.238),
            Vector3(2.037,10.55,6.238),Vector3(0.,9.928,3.764)]:
        var lamp:=OmniLight3D.new()
        lamp.position=at
        lamp.omni_range=5.62 if at.z<4. or at.z>9. else 6.1
        lamp.omni_attenuation=1.13
        lamp.light_specular=.149
        lamp.shadow_enabled=false
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=23.
        lamp.distance_fade_length=14.
        kit.add_child(lamp)
        lamps.append(lamp)
    _lighting(0.,0.)

func _lighting(dusk:float,night:float)->void:
    if cached_sun.distance_squared_to(Vector2(dusk,night))<.000016:return
    cached_sun=Vector2(dusk,night)
    for i in lamps.size():
        var lamp:=lamps[i]
        var warm:=Color("fff0d6").lerp(Color("ffc88b"),.61*dusk)
        lamp.light_color=Color("ddf4ff").lerp(warm,.42+.35*night) if i==0 else warm
        lamp.light_energy=(1.72+1.07*dusk+.717*night)*(.87 if i==0 else 1.07 if i==3 else 1.)

func _ready()->void:
    game=get_parent().get_parent()
    process_mode=Node.PROCESS_MODE_PAUSABLE

func _exit_tree()->void:
    if room_mix>0. and is_instance_valid(game) and "sound" in game and is_instance_valid(game.sound) and "room_mix" in game.sound:
        game.sound.room_mix=0.

func _can_play()->bool:
    return active and is_instance_valid(game) and "player" in game and "guide" in game and is_instance_valid(game.player) and game.player.is_inside_tree() and is_instance_valid(game.guide) and game.guide.is_inside_tree()

func _near(p:Vector3)->bool:
    return absf(p.x)<1.36 and absf(p.z-LIP)<2.35 and absf(p.y-DECK)<1.3

func _physics_process(dt:float)->void:
    if not _can_play():return
    var p:Vector3=game.player.global_position
    var dz:=p.z-LIP
    if absf(p.x)>46. or absf(dz)>46.:
        if not desired and progress<=0. and room_mix<=0.:
            nearby=false
            return
    if "lighting" in game and is_instance_valid(game.lighting):
        _lighting(game.lighting.dusk,game.lighting.night)
    var inside:=absf(p.x)<4.93 and p.z>1.104 and p.y>=DECK-.025 and p.y<13.12
    var depth:=smoothstep(.025,2.736,-dz) if inside else 0.
    if room_mix>0. or depth>0.:
        room_mix=lerpf(room_mix,depth,1.-exp(-dt*8.65))
        if room_mix<.0001:room_mix=0.
        if "sound" in game and is_instance_valid(game.sound) and "room_mix" in game.sound:
            game.sound.room_mix=room_mix
    var near:=_near(p)
    if near and not desired and game.guide.page==game.guide.WALK and (not nearby or game.guide.note_time<=0.):
        if game.guide.visible and game.guide.show_hud and not game.guide.capturing:
            game.guide.toast("爱特楼中门   ·   E 开门" if dz>0. else "返回鉴湖广场   ·   E 开门",4.5)
    nearby=near
    # A 7.6 m chase camera and both leaf sweeps must be clear. A fast
    # reversal while closing reopens smoothly, never pushes the player.
    if desired and (absf(dz)>CLEAR or absf(p.x)>11.5 or absf(p.y-DECK)>6.):
        desired=false
    if not desired and progress>0. and absf(dz)<8.74 and absf(p.x)<7.61 and absf(p.y-DECK)<2.7:
        desired=true
    var amount:=move_toward(progress,1. if desired else 0.,dt*(1.74 if desired else 1.23))
    if amount==progress:return
    progress=amount
    var angle:=approach*ANGLE*smoothstep(0.,1.,amount)
    leaves[0].rotation.y=angle
    leaves[1].rotation.y=-angle

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_play() or not game.player.control_enabled or game.player.postcard:return
    if game.guide.page!=game.guide.WALK or game.guide.capturing:return
    var p:Vector3=game.player.global_position
    if not _near(p):return
    get_viewport().set_input_as_handled()
    if desired:return
    if progress<=0.:
        approach=1. if p.z>=LIP else -1.
    desired=true
    if game.guide.visible and game.guide.show_hud:
        game.guide.toast("爱特楼   ·   入口展厅（示意）" if approach>0. else "鉴湖   ·   门前广场",2.65)
