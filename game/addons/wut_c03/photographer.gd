extends RefCounted
## Optional C03 presentation layer for C02 Press on its original stop interval.
## Never changes a route, root, asset, scene, or save. Uses one existing rig.
const PRESS := "res://addons/wut_crowd_c02/press.glb"
const PRESS_SHA := "73840565711f5006fe71512bf4416f1159509be9973d9b45ec7492e088df72ab"
const ROUTES_SHA := "445da37704d65736ab62b0d39a508ff6fdadf99fd52445481e6f952cbf5ae46e"
const RIGHT := ["ArmR","ElbowR","HandR"]
const TRACKED := ["ArmR","ElbowR","HandR","Head"]
var _walker
var _rig:Skeleton3D
var _bones:Dictionary
var _saved:Array[Quaternion]=[]
var _begin := -1.
var _release := -1.
var _release_level := 0.
var _mix := 0.

static func for_press(walker, routes_sha:String) -> RefCounted:
    if routes_sha != ROUTES_SHA or walker.cast_override != null:
        return null
    if walker.root.scene_file_path != PRESS or walker.rig.get_bone_count()!=25:
        return null
    if not FileAccess.file_exists(PRESS) or FileAccess.get_sha256(PRESS)!=PRESS_SHA:
        return null
    for key:String in TRACKED+["Chest","Pack"]:
        if not walker.bones.has(key):
            return null
    var c03=new()
    c03._walker=walker
    c03._rig=walker.rig
    c03._bones=walker.bones
    return c03

func restore() -> void:
    # The normal controller repopulates poses after this. Even while culled,
    # its unanimated bones must never inherit the last presentation keyframe.
    if _saved.is_empty():
        return
    for i:int in TRACKED.size():
        _rig.set_bone_pose_rotation(_bones[TRACKED[i]],_saved[i])
    _saved.clear()

func _pose(key:String) -> Transform3D:
    return _rig.get_bone_global_pose(_bones[key])

func _rest(key:String) -> Vector3:
    return _rig.get_bone_rest(_bones[key]).origin

func _aim(a:String, b:String, direction:Vector3) -> void:
    var joint:int=_bones[a]
    var parent:=_rig.get_bone_global_pose(_rig.get_bone_parent(joint)).basis
    _rig.set_bone_pose_rotation(joint,
        Quaternion(_rest(b).normalized(),(parent.transposed()*direction).normalized()))

func _gesture(t:float) -> void:
    var anchor:=_pose("Pack")
    var wrist:=anchor*Vector3(-.194,-.124,.087)
    var target:=wrist-_pose("ArmR").origin
    if target.length_squared()<.000001:
        return
    var along:=target.normalized()
    var l1:=_rest("ElbowR").length()
    var l2:=_rest("HandR").length()
    var reach:=clampf(target.length(),absf(l1-l2)+.001,l1+l2-.001)
    var pole:=Vector3(-.82,-.88,.26)
    var middle:=(pole-along*along.dot(pole)).normalized()
    var projection:=(reach*reach+l1*l1-l2*l2)/(2.*reach)
    var elbow:=along*projection+middle*sqrt(maxf(0.,l1*l1-projection*projection))
    for k:String in TRACKED:
        _saved.append(_rig.get_bone_pose_rotation(_bones[k]))
    _aim("ArmR","ElbowR",elbow)
    _aim("ElbowR","HandR",along*reach-elbow)
    var grip:=anchor.basis*Basis(Vector3.FORWARD,-1.24)*Basis(Vector3.RIGHT,.36)
    _rig.set_bone_pose_rotation(_bones.HandR,
        (_pose("ElbowR").basis.transposed()*grip).orthonormalized().get_rotation_quaternion())
    for i:int in RIGHT.size():
        var id:int=_bones[RIGHT[i]]
        _rig.set_bone_pose_rotation(id,_saved[i].slerp(_rig.get_bone_pose_rotation(id),t))
    _rig.set_bone_pose_rotation(_bones.Head,
        _saved[3]*Quaternion.from_euler(Vector3(.225*t,-.056*t,-.049*t)))

func _view_permits(hero) -> bool:
    if not _walker.root.visible or not hero.control_enabled or hero.moving_speed>=.11:
        return false
    var eye:Camera3D=hero.camera
    if not eye.is_current():
        return false
    var point:=_rig.global_transform*_pose("Chest").origin
    var origin:=eye.get_camera_transform().origin
    var dist:=origin.distance_squared_to(point)
    if dist<2.3*2.3 or dist>=14.*14.:
        return false
    if _rig.global_transform.basis.z.normalized().dot((origin-point).normalized())<=.54:
        return false
    if not eye.is_position_in_frustum(point):
        return false
    var rect:=eye.get_viewport().get_visible_rect().grow(-40.)
    if not rect.has_point(eye.unproject_position(point)):
        return false
    var ray:=PhysicsRayQueryParameters3D.create(origin,point,0xFFFFFFFF,[hero.get_rid()])
    return hero.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func finish_tick(hero) -> void:
    # The original stop itself is the clock; neither looking at this walker
    # repeatedly nor changing camera view can restart it during one stop.
    if _walker.speed>=.001 or _walker.wait<=0.:
        _begin=-1.; _release=-1.; _release_level=0.; _mix=0.
        return
    var age:float=_walker.slack-_walker.wait
    var allowed := false
    if _begin < 0.:
        if age<.10 or age>.45 or not _view_permits(hero):
            return
        _begin=age
        allowed=true
    elif _release<0. and age<1.07:
        allowed=_view_permits(hero)
    if not allowed and _release<0.:
        _release=age
        _release_level=_mix
    var window:=smoothstep(.10,.40,age)*(1.-smoothstep(.64,1.07,age))
    if _release>=0.:
        _mix=minf(window,_release_level*(1.-smoothstep(0.,.265,age-_release)))
    else:
        _mix=window*smoothstep(0.,.255,age-_begin)
    if _mix>0. and _walker.root.visible:
        _gesture(_mix)
