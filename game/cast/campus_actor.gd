extends Node3D
## C01 cast: one articulated 27-joint layout, three independently modelled classmates.
## Art faces +Z. The factory returns a feet-at-origin Node3D looking along -Z.
## Standalone, no group, player, global input, camera or save dependencies.

const PROFILES := {
    "xu_miao":  {"name":"许渺","scale":0.96313912,"stride":1.010,"rate":1.08,"lean":.026,"swing":.151,"period":4.31,"seed":.23,"state":"sketch"},
    "shen_ke":  {"name":"沈珂","scale":1.05567136,"stride":1.132,"rate":1.17,"lean":.045,"swing":.198,"period":5.17,"seed":1.01,"state":"listen"},
    "qiao_yue": {"name":"乔悦","scale":0.999354339,"stride":1.061,"rate":1.45,"lean":.062,"swing":.295,"period":3.67,"seed":1.71,"state":"listen"}
}
const PATH := "res://cast/"
const KINDS := {"cloth":0,"hair":1,"skin":2,"ink":3}
const LEFT_GRIP := Vector3(.145,-.055873715,-.038576262)
const RIGHT_GRIP := Vector3(-.104,.006948314,-.083580625)
const SKIN_SHADER = preload("res://cast/cloth.gdshader")
static var _mats: Dictionary = {}
var actor_id: String
var display_name: String
var state: String
var rig: Skeleton3D
var _b := {}
var _p: Dictionary
var _time := 0.0
var _walking := 0.0
var _focus := 0.0
var _nod := 1.0
var _phase := 0.0
var _stride := 1.0
var _target_velocity := 0.0
var _manual_step := false
var _habit := 0.0

static func create_actor(id: String) -> Node3D:
    if not PROFILES.has(id):
        return null
    var path := PATH + id + ".glb"
    if not ResourceLoader.exists(path):
        return null
    var asset := load(path) as PackedScene
    if not asset:
        return null
    var body := asset.instantiate() as Node3D
    var bones := body.find_children("*","Skeleton3D",true,false)
    if bones.size() != 1:
        body.free()
        return null
    var a = new()
    a.actor_id = id
    a.name = "Classmate_" + id
    a._p = PROFILES[id]
    a.display_name = a._p.name
    a.rig = bones[0]
    for index in a.rig.get_bone_count():
        a._b[a.rig.get_bone_name(index)] = index
    if a.rig.get_bone_count() != 27 or not a._b.has("Nib"):
        body.free()
        a.free()
        return null
    for obj:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
        for j in obj.mesh.get_surface_count():
            var key := obj.mesh.surface_get_material(j).resource_name
            if not _mats.has(key):
                var mat := ShaderMaterial.new()
                mat.shader = SKIN_SHADER
                mat.set_shader_parameter("kind",KINDS.get(key,0))
                _mats[key] = mat
            obj.set_surface_override_material(j,_mats[key])
    body.scale = Vector3.ONE * float(a._p.scale)
    body.rotation.y = PI
    a.add_child(body)
    a._stride = float(a._p.stride)
    a.state = a._p.state
    a._focus = 1.0 if a.state == "sketch" else 0.0
    a.set_meta("cast_id",id)
    a.set_meta("display_name",a.display_name)
    a.step_pose(0.)
    return a

func set_state(next: String) -> void:
    if not next in ["sketch","listen","nod","walk","idle"]:
        return
    if next == "nod":
        if state != "nod" or _nod >= 1.0:
            _nod = 0.
    elif state == "nod":
        _nod = 1.
    state = next
    _target_velocity = float(_p.rate) if next == "walk" else 0.

func set_walk_speed(metres_per_second: float) -> void:
    # No implicit root motion: use the path controller's actual speed as input.
    _target_velocity = clampf(metres_per_second,0.,2.15)
    state = "walk" if _target_velocity > .001 else "idle"

func set_external_clock(enabled: bool) -> void:
    _manual_step = enabled

func _process(dt: float) -> void:
    if _manual_step or not is_visible_in_tree():
        return
    step_pose(minf(dt,.1))

func _turn(key: String, x := 0., y := 0., z := 0.) -> void:
    rig.set_bone_pose_rotation(_b[key], Quaternion.from_euler(Vector3(x,y,z)))

func _pose(key: String) -> Transform3D:
    return rig.get_bone_global_pose(_b[key])

func _point(key: String) -> Vector3:
    return _pose(key).origin

func _rest(key: String) -> Vector3:
    return rig.get_bone_rest(_b[key]).origin

func _aim(a: String,b: String,world: Vector3) -> void:
    var idx: int = _b[a]
    var base := rig.get_bone_global_pose(rig.get_bone_parent(idx)).basis
    var local := base.transposed() * world
    rig.set_bone_pose_rotation(idx,Quaternion(_rest(b).normalized(),local.normalized()))

func _chain(a: String,b: String,c: String,target: Vector3,pole: Vector3,end: Basis) -> void:
    # Solve analytically. Wrist and ankle return to full target orientation.
    var start := _point(a)
    var length1 := _rest(b).length()
    var length2 := _rest(c).length()
    var reach := target-start
    var normal := reach.normalized()
    var dist := clampf(reach.length(),absf(length1-length2)+.00001,length1+length2-.00001)
    var out := (pole-normal*normal.dot(pole)).normalized()
    var along := (dist*dist+length1*length1-length2*length2)/(2.*dist)
    var height := sqrt(maxf(0.,length1*length1-along*along))
    var joint := normal*along+out*height
    _aim(a,b,joint)
    _aim(b,c,normal*dist-joint)
    rig.set_bone_pose_rotation(_b[c],( _pose(b).basis.transposed()*end ).orthonormalized().get_rotation_quaternion())

func _foot(bias: float, s: float) -> Vector3:
    # Linear stance speed equals route speed. Cubic recovery matches contact velocity.
    var t := fposmod(_phase+bias,1.)
    var u := clampf((t-.5)*2.,0.,1.)
    var stride := _stride*_walking
    var z := (.25-t)*stride
    var lift := 0.
    if t > .5:
        z += u*u*(3.-2.*u)*stride
        lift = sin(PI*u)*sin(PI*u)*(.066 if actor_id != "qiao_yue" else .088)*_walking
    return Vector3(s*.094,.112+lift,z)

func step_pose(dt: float) -> void:
    _time += dt
    _nod = minf(1.,_nod+dt/.82)
    _focus = lerpf(_focus,1. if state == "sketch" else 0.,1.-exp(-dt*7.6))
    _walking = move_toward(_walking,clampf(_target_velocity/.9,0.,1.),dt*4.5)
    _phase = fposmod(_phase+dt*_target_velocity/(_stride*float(_p.scale)),1.)
    var f := _time+float(_p.seed)
    var wave := sin(_phase*TAU)
    var arc := cos(_phase*TAU)
    var nod := pow(sin(PI*_nod),2.)
    var effort := _walking
    var breath := sin(f*2.34)
    var drawing := actor_id == "xu_miao"
    var brisk := actor_id == "qiao_yue"
    # Short, character-specific resting gestures. Ease out if dialogue or walking begins.
    var cycle := fposmod(_time+(.02 if brisk else .13),5.8 if brisk else 7.3)
    var wanted := smoothstep(.35,1.15,cycle)*(1.-smoothstep(1.47,2.38,cycle))
    if state not in ["idle","listen"]:
        wanted = 0.
    _habit = lerpf(_habit,wanted,1.-exp(-dt*14.))
    var left := _foot(0.,1.)
    var right := _foot(.5,-1.)
    var pelvis := _rest("Pelvis")
    pelvis.x += .011*sin(f*1.35)*(1.-effort)+.024*wave*effort
    var sway := .037*arc*effort
    _turn("Pelvis",0.,-sway,0.)
    var max_leg := _rest("KneeL").length()+_rest("FootL").length()-.002
    for k in ["L","R"]:
        var target := left if k=="L" else right
        var hip := _pose("Pelvis").basis*_rest("Leg"+k)
        var reach := target-pelvis-hip
        pelvis.y = minf(pelvis.y,target.y+sqrt(maxf(0.,max_leg*max_leg-reach.x*reach.x-reach.z*reach.z))-hip.y)
    rig.set_bone_pose_position(_b.Pelvis,pelvis)
    _turn("Spine",-.016-float(_p.lean)*effort-.057*_focus,.069*arc*effort,.013*wave*effort)
    _turn("Chest",-.008*breath-.020*_focus,.038*arc*effort+.026*sin(f*.85)*(1.-effort),.006*breath)
    # +Z art basis: a positive X rotation lowers the gaze.
    var idle_glance := (.055 if drawing else (.132 if brisk else .074))*sin(f*1.27)
    var tilt := (.015 if drawing else (.036 if brisk else .018))*sin(f*.97)
    if not drawing:
        tilt += (.036 if brisk else -.047)*_habit
    _turn("Neck",.126*_focus+.067*nod,0.,tilt*.38)
    _turn("Head",-.023+.506*_focus+.185*nod+.02*sin(f*1.71)+(.171*_habit if brisk else 0.),idle_glance*(1.-.64*_focus)-.041*_focus,tilt)
    _turn("Hair",.013*sin(f*1.96)+.047*effort*sin(_phase*TAU*2.-.7),
          .09*wave*effort-.38*idle_glance,.026*sin(f*1.18)-.038*effort*arc)
    _turn("Satchel",.01*sin(f*1.47)+.038*effort*wave-.04*_habit if brisk else .012*effort*wave, .015*effort*arc,.016*wave*effort)
    _turn("Hem",.006*effort,0.,.006*effort*wave)
    _turn("Pad",.083-.127*_focus+.016*breath,-.057+.012*sin(f*2.),.03-.019*_focus)
    var stroke := sin(f*6.31)+.43*sin(f*12.5)
    var nib := _rest("Nib")
    nib.x += .008*stroke*_focus
    var mark := .009*cos(f*4.1)*_focus
    var raise := .021*(1.-_focus)+.004*maxf(0.,sin(f*2.8))*_focus
    nib.y += .72*mark+.693974*raise
    nib.z += .693974*mark-.72*raise
    rig.set_bone_pose_position(_b.Nib,nib)
    _turn("Nib",-.074*stroke*_focus,.031*sin(f*6.7)*_focus)
    var blink := fposmod(f,float(_p.period))
    var open := 1. if blink>.174 else 1.-.974*pow(sin(PI*blink/.174),2.)
    for k in ["L","R"]:
        var s := 1. if k=="L" else -1.
        _chain("Leg"+k,"Knee"+k,"Foot"+k,left if k=="L" else right,Vector3(.05*s,0.,1.),Basis.IDENTITY)
        rig.set_bone_pose_scale(_b["Lid"+k],Vector3(1.,open,1.))
        var brow := _rest("Brow"+k)
        brow.y += .0026*(1.-_focus)+.0028*nod-.0015*(1.-open)
        rig.set_bone_pose_position(_b["Brow"+k],brow)
        if drawing:
            var anchor := _pose("Pad") if k=="L" else _pose("Nib")
            var grip := LEFT_GRIP if k=="L" else RIGHT_GRIP
            _chain("Arm"+k,"Elbow"+k,"Hand"+k,anchor*grip,Vector3(.49*s,-1.,-.63),anchor.basis)
        else:
            var swing := s*float(_p.swing)*arc*effort
            var flick := s*wave*effort
            _turn("Arm"+k,.091+swing+.018*sin(f*1.69+s),-.024*s,s*(.060+.016*flick))
            _turn("Elbow"+k,-.183-(.28 if brisk else .115)*effort-.08*flick,-.024*s,.018*s)
            _turn("Hand"+k,.066*effort*sin(_phase*TAU-.42)*s+.025*sin(f*1.94),.08*s,.012*s)
            if (brisk and k == "L") or (not brisk and k == "R"):
                _idle_gesture(k, brisk)

func _idle_gesture(k: String, brisk: bool) -> void:
    if _habit < .0001:
        return
    # The hand follows the prop or the glasses, not a point fixed in air.
    var t := _habit
    var hand := "Hand"+k
    var start := _pose(hand)
    var origin := _pose("Satchel") if brisk else _pose("Head")
    var grab := Vector3(.093,-.043,.084) if brisk else Vector3(-.102,-.035,.192)
    # Pass the palm forward on the way up, never backwards through the sleeve.
    var twist := Basis(Vector3.RIGHT,.42*t)*Basis(Vector3.BACK,-1.07*t) if brisk else Basis(Vector3.RIGHT,-(PI+.31)*t)
    var target := start.origin.lerp(origin*grab,t)
    target += Vector3(.035 if brisk else -.051,0.,.11 if brisk else .232)*sin(t*PI)
    var rot := start.basis.slerp(origin.basis,t)*twist
    var pole := Vector3(.98 if brisk else -.78,-.74,-.49)
    var old_arm := rig.get_bone_pose_rotation(_b["Arm"+k])
    var old_elbow := rig.get_bone_pose_rotation(_b["Elbow"+k])
    var old_hand := rig.get_bone_pose_rotation(_b[hand])
    _chain("Arm"+k,"Elbow"+k,hand,target,pole,rot)
    if t < .22:
        var blend := smoothstep(0.,.22,t)
        for pair in [["Arm"+k,old_arm],["Elbow"+k,old_elbow],[hand,old_hand]]:
            var idx: int = _b[pair[0]]
            rig.set_bone_pose_rotation(idx,pair[1].slerp(rig.get_bone_pose_rotation(idx),blend))
