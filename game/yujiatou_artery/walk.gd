extends "res://yujiatou_west/walk.gd"
## New scene only. F5 and the Hub12 Westwalk slot still load their untouched originals.
const START_LANE:=Vector3(-255.76306,.192,358.33134)
const LANE_YAW:=1.55008897
const VIEWS:=[
    [Vector3(-300.691,1.082,358.371),Vector3(-341.144,6.002,355.334),46.5,"林荫步道"],
    [Vector3(-341.263,1.792,353.112),Vector3(-340.511,3.578,324.516),47.8,"交通四路西侧"],
    [Vector3(-338.914,1.543,312.613),Vector3(-360.618,5.419,317.436),47.4,"树影里的远景"]]
var lane:=preload("res://yujiatou_artery/site.gd").new()
var active_lane:=false
var previous_lane_light:=Vector3(-1.,-1.,-1.)

func _ready()->void:
    guide.free()
    guide=preload("res://yujiatou_artery/guide.gd").new()
    super._ready()
    add_child(lane)
    if not joined or not lane.open_edge(west):
        push_error("Artery05 requires the exact Westwalk04 seam and complete scene")
        player.control_enabled=false
        get_tree().quit(2)
        return
    lane.join_light(lighting)
    north.exclude_from_mirror(lane)
    guide.set("lane",lane.manifest)
    active_lane=true
    heading.text="YUJIATOU   /   AFTER THE RAIN"
    player.respawn(START_LANE,LANE_YAW,.046)
    _sync_grade()
    if OS.get_cmdline_user_args().has("--yt05-qa"):
        testing=true
        player.test_mode=true
        for pair in [["go_up",KEY_W],["sprint",KEY_SHIFT]]:
            var key:=InputEventKey.new()
            key.device=17
            key.physical_keycode=pair[1]
            InputMap.action_add_event(pair[0],key)
        hud.visible=false
        qa=load("res://yujiatou_artery/route.gd").new()
        add_child(qa)
        qa.call_deferred("run",self)

func current_note()->int:
    if active_lane and player.position.x< -336. and player.position.z<322.:return 8
    return super.current_note()

func _update_hud()->void:
    super._update_hud()
    if not active_lane:return
    if view_index:
        place.text=VIEWS[view_index-1][3]+"  ·  "+lighting.TITLES[lighting.period]
    elif player.position.x< -266.:
        var area:="林荫步道" if player.position.z>=322. else "外墙远景  ·  原路返回"
        place.text=area+"  ·  "+lighting.TITLES[lighting.period]

func _postcard(index:int)->void:
    var i:=posmod(index,VIEWS.size()+1)
    if i==0:
        super._postcard(0)
        return
    guide.hide()
    guide.reading=-1
    view_index=i
    player.control_enabled=false
    player.velocity=Vector3.ZERO
    player.visual.visible=false
    var shot:Array=VIEWS[i-1]
    look.global_position=shot[0]
    look.look_at(shot[1],Vector3.UP)
    look.fov=shot[2]
    look.current=true
    look.reset_physics_interpolation()
    elapsed=0.

func _reset()->void:
    reset_count+=1
    _postcard(0)
    player.respawn(START_LANE,LANE_YAW,.046)
    elapsed=0.

func _sync_grade()->void:
    super._sync_grade()
    if not active_lane or previous_lane_light.is_equal_approx(last_light):return
    lane.update_light(lighting)
    previous_lane_light=last_light

func _footstep(mps:float)->void:
    if not active_lane or player.position.x>=-266.6:
        super._footstep(mps)
        return
    var hard:=lane.hard_surface(player.position)
    steps+=1
    if hard:hard_steps+=1
    else:soft_steps+=1
    if testing:return
    output.stream=SOUNDS[("stone" if hard else "grass")+str(steps%2)]
    output.pitch_scale=.948+sin(steps*2.173)*.049+clampf((mps-2.55)*.025,.0,.104)
    output.play()
