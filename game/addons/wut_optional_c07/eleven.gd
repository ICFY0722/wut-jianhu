extends Node3D
## C07, one fictional athlete and two different real-field activities. No input capture.
const FIGURE:=preload("censhan.gd")
const A0:=Vector3(65.10,0.,103.70)
const M1:=Vector3(65.30,0.,107.10)
const M2:=Vector3(65.55,0.,110.85)
const A1:=Vector3(65.80,0.,114.25)
const SIDE:=Vector3(58.15,0.,112.95)
const OBS:=Vector3(59.40,0.,110.75)
## Visible pavement under M2 is higher than its flat physics floor.
const M2_RENDER_GROUND:=.0315
const FORW:=[A0,M1,M2,A1]
## Use the verified overall line (local chain varies less than 2 cm) to
## measure lateral clearance. Keep the authored route, positions and pace.
const PACE_AXIS:=Vector2(.06620513963,.997806033)
const SIDE_MIN:=.70
const SIDE_MAX:=2.24
const OPEN:="岑杉：一到最后几米，我就忘了怎么呼吸。\n1 并排慢跑     2 在边上记两次"
const SEEN_PACE:="岑杉：你上次领得不快，我才跑完。\n1 换你领跑一段     2 这次帮我记点"
const SEEN_MARK:="岑杉：腕表还留着你记的两段。\n1 这次并排跑     2 按上次节奏再试"
const CHOOSE_F:="F 说句话"
const SUPPORTED:="最后十一米"
var play:Node
var atlas:Node
var p:CharacterBody3D
var ledger:Dictionary
var story:Dictionary
var npc:Node3D
var board:PanelContainer
var words:Label
var font:FontFile
var phase:="idle"
var cause:="initial"
var branch:=""
var pace_sign:=1.
var nodes:Array=[]
var path_i:=0
var marks:Array[float]=[]
var crossing:=0
var movement_time:=0.
var pace_credit:=0.
var pace_npc_meter:=0.
var crossing_snapshot:=0.
var best_times:Array=[]
var pprev:=Vector3.INF
var pace_started:=Vector3.ZERO
var paused_out:=false
var f_is_down:=false
var pending_crossing:=0
var pending_frame:=-1
var pending_stamp:=0.
var pending_spot:=Vector3.ZERO
var input_count:=0
var prop_a:MeshInstance3D
var prop_b:MeshInstance3D
var cue_material:StandardMaterial3D
var hint_material:StandardMaterial3D
var case_seq:=0
var figure_art:Array[GeometryInstance3D]=[]
var figure_boxes:Array[AABB]=[]
var figure_rigid:=true
var figure_alpha:=1.
var support_soft_fade:=false

func xyz(a:Vector3)->Vector2:return Vector2(a.x,a.z)
func near(a:Vector3,b:Vector3,r:float)->bool:return xyz(a).distance_to(xyz(b))<=r and absf(a.y-b.y)<.24

func _floor_sweep(at:Vector3)->bool:
    for e:Vector2 in [Vector2.ZERO,Vector2(.25,.24),Vector2(-.25,-.24)]:
        var v:=at+Vector3(e.x,0.,e.y)
        var q:=PhysicsRayQueryParameters3D.create(v+Vector3.UP*.40,v-Vector3.UP*.20,3,[p.get_rid()])
        var hit:=p.get_world_3d().direct_space_state.intersect_ray(q)
        if hit.is_empty() or absf(hit.position.y-at.y)>.024 or hit.normal.y<.96:return false
    var shape:=BoxShape3D.new()
    shape.size=Vector3(.60,1.75,.62)
    var query:=PhysicsShapeQueryParameters3D.new()
    query.shape=shape
    query.collision_mask=3
    query.exclude=[p.get_rid()]
    query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.939)
    return p.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func try_build(scene:Node,r:Node,record:Dictionary,log:Dictionary,ui_font:FontFile)->bool:
    play=scene
    atlas=r
    p=play.get("player") as CharacterBody3D
    ledger=log
    story=record
    font=ui_font
    if not is_instance_valid(p) or font==null or not p.is_on_floor():return false
    for a:Vector3 in [A0,M1,M2,A1,OBS,SIDE]:
        if not _floor_sweep(a):return false
    for cells in [[A0,M1],[M1,M2],[M2,A1],[SIDE,A0]]:
        for j in range(1,7):
            var v:Vector3=cells[0].lerp(cells[1],float(j)/7.)
            if not _floor_sweep(v):return false
    npc=FIGURE.new()
    var last:String=story.mode
    cause="initial" if last.is_empty() else "return_"+last
    if last=="pace":npc.position=A1 if story.pace_at_end else A0
    elif last=="splits":npc.position=SIDE
    else:npc.position=A0
    npc.rotation.y=-1.43
    add_child(npc)
    for part:GeometryInstance3D in npc.find_children("*","GeometryInstance3D",true,false):
        figure_art.append(part)
        if part is MeshInstance3D and part.mesh!=null and part.skin==null:
            figure_boxes.append(part.mesh.get_aabb())
        else:
            figure_rigid=false
            figure_boxes.append(AABB())
    # Never add shapes to the player camera mask. The untouched camera has
    # immediate inward correction; an invisible shape would snap it.
    support_soft_fade=RenderingServer.get_current_rendering_method()==&"forward_plus"
    process_priority=p.process_priority+1
    _make_display()
    _make_marks()
    case_seq=int(story.visits)+1
    story.visits=case_seq
    _event("arrive",{"cause":cause,"spot":[npc.position.x,npc.position.z],"recorded":story.marks.duplicate()})
    return true

func _event(tag:String,data:Dictionary={})->void:
    var row:Dictionary=data.duplicate()
    row["at"]=tag
    row["visit"]=case_seq
    row["phase"]=phase
    ledger.events.append(row)

func _phase(v:String)->void:
    if phase==v:return
    phase=v
    _event("phase",{"mode":branch})

func _make_display()->void:
    var cv:=CanvasLayer.new()
    cv.layer=12
    add_child(cv)
    var layout:=Control.new()
    layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cv.add_child(layout)
    layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    board=PanelContainer.new()
    board.mouse_filter=Control.MOUSE_FILTER_IGNORE
    layout.add_child(board)
    board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    board.offset_left=-230
    board.offset_right=230
    board.offset_top=-159
    board.offset_bottom=-78
    var paint:=StyleBoxFlat.new()
    paint.bg_color=Color("202c32ee")
    paint.border_color=Color("ac7770")
    paint.set_border_width_all(1)
    paint.set_corner_radius_all(11)
    paint.content_margin_top=11
    paint.content_margin_bottom=13
    paint.content_margin_left=19
    paint.content_margin_right=14
    board.add_theme_stylebox_override("panel",paint)
    words=Label.new()
    words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    words.mouse_filter=Control.MOUSE_FILTER_IGNORE
    words.add_theme_font_override("font",font)
    words.add_theme_font_size_override("font_size",20)
    words.add_theme_color_override("font_color",Color("f5e6cb"))
    board.add_child(words)
    board.hide()

func _strip(pos_:Vector3,tone:StandardMaterial3D,tag:String,surface_y:float=0.)->MeshInstance3D:
    var a:=MeshInstance3D.new()
    a.name=tag
    var m:=BoxMesh.new()
    m.size=Vector3(.28,.019,.09)
    a.mesh=m
    a.material_override=tone
    a.position=pos_+Vector3(.33,surface_y+.013,0.)
    a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(a)
    return a

func _make_marks()->void:
    cue_material=StandardMaterial3D.new()
    cue_material.albedo_color=Color("e1a568")
    cue_material.roughness=.86
    hint_material=StandardMaterial3D.new()
    hint_material.albedo_color=Color("566a74")
    hint_material.roughness=.94
    prop_a=_strip(M1,hint_material,"PersonalMarkOne")
    prop_b=_strip(M2,hint_material,"PersonalMarkTwo",M2_RENDER_GROUND)
    prop_a.hide()
    prop_b.hide()

func _valid()->bool:
    return is_instance_valid(atlas) and is_instance_valid(play) and is_instance_valid(p) and is_instance_valid(npc) \
        and get_tree().current_scene==play and atlas.active_id=="ME" and not atlas.busy and not get_tree().paused \
        and p.control_enabled and p.camera.current and not p.get("close_up") and not play.scene_snap and play.overlay.visible

func _body_distance()->float:
    return xyz(p.global_position).distance_to(xyz(npc.global_position))

func _talkable()->bool:
    return near(p.position,npc.position,3.18) and _body_distance()>=.67 and npc.visible and figure_alpha>.25

func _figure_eye_clearance(world_eye:Vector3)->float:
    # Conservative garment/limb envelope in the figure's own coordinates.
    # The camera returns a near <= .055 and full vertical FOV <= 56 degrees.
    # Hide before penetration even if it is an extreme rapid mouse turn.
    var a:=npc.to_local(world_eye)
    return Vector3(maxf(absf(a.x)-.39,0.),maxf(maxf(-.055-a.y,a.y-1.71),0.),
        maxf(absf(a.z)-.49,0.)).length()

func _rigid_eye_clearance(world_eye:Vector3, cap:float)->float:
    # Every current piece is rigidly jointed. Mesh-local bounds plus each
    # live joint transform conservatively contain the real draw geometry.
    var nearest:=cap*cap
    for i in figure_art.size():
        var piece:=figure_art[i]
        if not piece.visible:continue
        var b:=figure_boxes[i]
        var sample:=piece.to_local(world_eye).clamp(b.position,b.end)
        nearest=minf(nearest,world_eye.distance_squared_to(piece.to_global(sample)))
        if nearest<=.00000001:break
    return sqrt(nearest)

func _present_figure()->void:
    if not is_instance_valid(npc) or not is_instance_valid(p) or not is_instance_valid(play) or get_tree().current_scene!=play:return
    var cam:=get_viewport().get_camera_3d()
    if not is_instance_valid(cam):return
    var eye_gap:=_figure_eye_clearance(cam.global_position)
    var viewport:=cam.get_viewport().get_visible_rect().size
    var aspect:=maxf(viewport.x/maxf(viewport.y,1.),viewport.y/maxf(viewport.x,1.))
    var frustum:=tan(deg_to_rad(cam.fov*.5))
    var trim:=maxf(.105,cam.near*sqrt(1.+frustum*frustum*(1.+aspect*aspect))+.018)
    var arm:float=p.arm if cam==p.camera else 4.85
    var fade_distance:=clampf(.24+.045*arm,.33,.59)
    # Cheap overall envelope outside the fade zone. Refine with the real
    # current piece bounds near cloth, where a broad silhouette hides too soon.
    if figure_rigid and eye_gap<trim+fade_distance:
        eye_gap=_rigid_eye_clearance(cam.global_position,trim+fade_distance)
    var a:=smoothstep(trim,trim+fade_distance,eye_gap)
    if p.control_enabled and cam==p.camera and absf(p.global_position.y-npc.global_position.y)<1.82:
        a=minf(a,smoothstep(.57,.735,_body_distance()))
    if support_soft_fade:
        npc.visible=a>.012
        if a!=figure_alpha and (absf(a-figure_alpha)>.004 or a==1. or a==0.):
            figure_alpha=a
            for part:GeometryInstance3D in figure_art:part.transparency=1.-a
    else:
        # Compatibility has no per-instance soft transparency. Keep exact
        # clipping safety with a small hysteresis, not a new collider.
        npc.visible=a>(.54 if npc.visible else .72)
        figure_alpha=a

func _show(s:String)->void:
    board.visible=not s.is_empty()
    if board.visible and words.text!=s:words.text=s

func _speech()->String:
    if cause=="return_pace":return SEEN_PACE
    if cause=="return_splits":
        if story.marks.size()==2:
            return SEEN_MARK+"\n腕表 %.2f 秒 / %.2f 秒"%[story.marks[0],story.marks[1]]
        return SEEN_MARK
    return OPEN

func _begin(v:String)->void:
    branch=v
    pprev=p.position
    movement_time=0.
    marks.clear()
    best_times=story.marks.duplicate() if v=="splits" and story.marks.size()==2 else []
    crossing=0
    crossing_snapshot=0.
    pace_credit=0.
    pace_npc_meter=0.
    path_i=0
    prop_a.visible=v=="splits";prop_b.visible=v=="splits"
    prop_a.material_override=hint_material;prop_b.material_override=hint_material
    pace_sign=-1. if near(npc.position,A1,.10) else 1.
    nodes=[A0,M1,M2,A1] if pace_sign>0. else [A1,M2,M1,A0]
    if v=="splits":nodes=[A0,M1,M2,A1];pace_sign=1.
    if not near(npc.position,nodes[0],.09):_phase("prep")
    elif v=="pace":_start_pace()
    else:_phase("observe")
    _event("choice",{"mode":v,"actual_player":[p.position.x,p.position.z],"replay_targets":best_times.duplicate()})

func _start_pace()->void:
    pace_started=p.position
    path_i=1
    _phase("pace")

func _alongside(at:Vector3)->bool:
    if not near(at,npc.position,2.80):return false
    var offset:=xyz(at)-xyz(npc.position)
    var lateral:=absf(offset.cross(PACE_AXIS))
    var lead:=offset.dot(PACE_AXIS)*pace_sign
    return lateral>=SIDE_MIN and lateral<=SIDE_MAX and lead>=-1.30 and lead<=2.30

func _forward(offset:Vector3)->float:
    return xyz(offset).dot(PACE_AXIS)*pace_sign

func _commit(mode:String)->void:
    if mode=="pace":
        var net:=_forward(p.position-pace_started)
        if pace_credit<8.15 or net<8.15 or not _alongside(p.position):return
        story.pace_at_end=pace_sign>0.
        story.marks=[]
        _event("complete_pace",{"actual_m":pace_credit,"net_game_m":net,"closest_return":story.pace_at_end})
    else:
        if crossing!=2 or marks.size()!=2:return
        story.marks=marks.duplicate()
        _event("complete_splits",{"exact_records":marks.duplicate()})
    story.mode=mode
    story.completed=int(story.completed)+1
    prop_a.hide();prop_b.hide()
    npc.cue(false)
    _phase("done")

func _move_to(q:Vector3,ds:float)->float:
    var before:=npc.position
    var d:=q-before
    if d.length()<.0001:return 0.
    npc.rotation.y=lerp_angle(npc.rotation.y,atan2(d.x,d.z),.16)
    npc.position=before.move_toward(q,ds)
    return npc.position.distance_to(before)

func _mark_near()->bool:
    return near(p.position,OBS,1.50) and p.is_on_floor()

func _mark_seen()->bool:
    if not _mark_near() or not is_instance_valid(p.camera):return false
    var cam:Camera3D=p.camera
    # Check several actual body locations and the corresponding orange
    # marker. A single invisible center or one covered wrist need not fail.
    var points:=[npc.to_global(Vector3(-.14,1.08,-.035)),npc.to_global(Vector3(.14,1.08,-.035)),
        npc.to_global(Vector3(0.,1.30,-.035)),npc.to_global(Vector3(-.053,1.54,-.02)),
        npc.to_global(Vector3(.053,1.54,-.02)),npc.to_global(Vector3(0.,1.611,-.013))]
    var marker:=prop_a if crossing==1 else prop_b
    if marker.visible:
        points.append(marker.global_position+Vector3.UP*.011)
        points.append(marker.global_position+Vector3(.11,.011,0.))
    var visible:=cam.get_viewport().get_visible_rect().grow(-24.)
    for anchor:Vector3 in points:
        if not cam.is_position_in_frustum(anchor) or not visible.has_point(cam.unproject_position(anchor)):continue
        # As in established C03/C06 focus tests, exclude the controlled
        # player's collision proxy: it is not the actual drawn silhouette.
        var sight:=PhysicsRayQueryParameters3D.create(cam.get_camera_transform().origin,anchor,1,[p.get_rid()])
        if p.get_world_3d().direct_space_state.intersect_ray(sight).is_empty():return true
    return false

func _consume_mark()->void:
    var requested:=pending_crossing
    pending_crossing=0
    if requested==0 or Engine.get_process_frames()-pending_frame>1:return
    if not _valid() or phase!="mark" or crossing!=requested or marks.size()>=crossing:return
    if crossing_snapshot!=pending_stamp or npc.position!=pending_spot or not _mark_seen():return
    marks.append(crossing_snapshot)
    _event("write_split",{"crossing_id":crossing,"run_seconds":crossing_snapshot,
        "world_position":[npc.position.x,npc.position.z]})
    npc.cue(false)
    movement_time=0.
    path_i+=1
    input_count+=1
    _phase("timed")

func _process(_d:float)->void:
    _present_figure()
    _consume_mark()

func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey:return
    var key:int=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
    if not e.pressed:
        if key==KEY_F:f_is_down=false
        return
    if e.echo or e.alt_pressed or e.ctrl_pressed or e.meta_pressed or e.shift_pressed:return
    if not _valid() or not p.is_on_floor():return
    if key==KEY_F and not f_is_down:
        if phase in ["idle","done"] and _talkable():
            _phase("choose")
            _event("open")
        elif phase=="choose":
            _phase("idle")
        elif phase=="mark" and _mark_near() and marks.size()<crossing and pending_crossing==0:
            pending_crossing=crossing
            pending_frame=Engine.get_process_frames()
            pending_stamp=crossing_snapshot
            pending_spot=npc.position
            f_is_down=true
            # Leave the event available to previous scene handlers. Only this
            # isolated mark is considered here, after the real camera updates.
            return
        else:return
        f_is_down=true
    elif phase=="choose" and _talkable() and key in [KEY_1,KEY_2]:
        _begin("pace" if key==KEY_1 else "splits")
    else:return
    input_count+=1
    get_viewport().set_input_as_handled()

func _physics_process(delta:float)->void:
    if not _valid() or (not near(p.position,A0,8.0) and not near(p.position,A1,8.0) and not near(p.position,OBS,8.0)):
        if is_instance_valid(board):board.hide()
        pprev=Vector3.INF
        return
    var near_npc:=near(p.position,npc.position,3.18)
    var d:=0.
    var grounded_step:=Vector3.ZERO
    if not pprev.is_finite():pprev=p.position
    if p.is_on_floor() and absf(p.position.y-pprev.y)<.08 and p.position.distance_to(pprev)<.13:
        grounded_step=p.position-pprev
    pprev=p.position
    match phase:
        "idle":
            var cue:="到我一侧，留一步。" if _body_distance()<.67 else "看过来，再按 F。"
            _show(CHOOSE_F if _talkable() else (cue if near_npc else ""))
        "choose":
            if near_npc:_show(_speech())
            else:_phase("idle");_show("")
        "prep":
            _show("我走回起点。你可以慢慢来。")
            d=_move_to(nodes[0],1.52*delta)
            if npc.position.distance_to(nodes[0])<.003:
                if branch=="pace":_start_pace()
                else:_phase("observe")
        "pace":
            var paired:=_alongside(p.position)
            var forward:=_forward(grounded_step)
            # A plausible gap and forward progress on both ends of this real
            # step are required. Crossing, stopping and circling earn none.
            if paired and forward>maxf(.0005,xyz(grounded_step).length()*.64) and _alongside(p.position-grounded_step):pace_credit+=forward
            # At most 1.10 m follow-through. Forward displacement as well as
            # credited side-by-side steps prevent a loop from moving the NPC.
            var net:=_forward(p.position-pace_started)
            var follow:=minf(1.10,pace_credit*.24)
            var forward_slack:=minf(1.18,pace_credit*.26)
            var earned:=minf(pace_credit+follow,net+forward_slack)-pace_npc_meter
            if paired and pace_credit>.015 and earned>.0006 and path_i<nodes.size():
                d=_move_to(nodes[path_i],minf(1.515*delta,earned))
                pace_npc_meter+=d
            if path_i<nodes.size() and npc.position.distance_to(nodes[path_i])<.003:path_i+=1
            if path_i>=nodes.size():_commit("pace")
            _show("到我一侧，再一起慢跑。" if not _alongside(p.position) else "别抢最后几步，我跟得上。")
        "observe":
            _show("站到跑道外侧。过点后按 F，我会等你，不限时。")
            if near(p.position,OBS,1.50) and p.is_on_floor():path_i=1;_phase("timed")
        "timed":
            if not near(p.position,OBS,1.50):
                _show("你回来我再继续，不赶时间。")
            else:
                _show("等我过记号。")
                var pace:=1.64
                if path_i<=2 and best_times.size()==2 and float(best_times[path_i-1])>0.:
                    var length:float=nodes[path_i].distance_to(nodes[path_i-1])
                    pace=clampf(length/float(best_times[path_i-1]),1.10,2.20)
                d=_move_to(nodes[path_i],pace*delta)
                if d>.0005:movement_time+=delta
                if npc.position.distance_to(nodes[path_i])<.003:
                    if path_i<3:
                        crossing=path_i
                        crossing_snapshot=movement_time
                        if crossing==1:prop_a.material_override=cue_material
                        else:prop_b.material_override=cue_material
                        npc.cue(true)
                        _phase("mark")
                        _event("physical_crossing",{"crossing_id":crossing,"world_position":[npc.position.x,npc.position.z],"elapsed":crossing_snapshot,"prior_interval":best_times[crossing-1] if best_times.size()==2 else null})
                    else:_commit("splits")
        "mark":
            _show(("第一个" if crossing==1 else "第二个")+"点到了。看过来，准备好再按 F。")
        "done":
            _show(("岑杉：原来最后几步不用抢。下次你带头。" if branch=="pace" else
                ("岑杉：这两段我留在腕表上。%.2f 秒 / %.2f 秒"%[story.marks[0],story.marks[1]])) if near_npc or near(p.position,OBS,1.5) else "")
    var display_watch:=phase=="mark" or (phase=="done" and branch=="splits") or (phase=="choose" and cause=="return_splits")
    npc.pose(delta,d,display_watch,phase=="choose" and cause=="return_splits")

