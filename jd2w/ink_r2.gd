extends Node3D
## A short fictional Jianhu campus encounter. Never writes user data, input maps,
## colliders, camera state or world materials. The owning NN scene frees everything.
const SPOT := Vector3(-119.65,0.,89.25)
const RADIUS := 2.65
const ART := "res://cast/campus_actor.gd"
const WORDS := [
    "许渺  ·  窗外的风", "鉴一那扇小窗，画在楼上，还是湖里？",
    "留在楼上","藏进倒影","我给它留个座。等你走过来，灯就亮了。",
    "看，风一吹，又多出两扇窗。", "再画一张","看画","翻页","1","2","F",
    "你又来了。那扇窗还给你亮着。","刚才的风，翻到下一页了。",
    "靠近看画","许渺","·","鉴湖北岸","合上","还有一张纸。再画一张？"
]
const BOOKFONTS := [
 "res://story_c01/Evening-SC.otf", "res://story_c01/Afterword-SC.otf",
 "res://campus_hub/Trail-SC.otf","res://yujiatou_south/Y01-Watch.otf",
 "res://addons/wut_mw_hall/W01SideHall.otf","res://ui/campus.ttf"
]
var scene
var hub
var hero
var actor
var canvas:CanvasLayer
var paper:Control
var font:FontVariation
var phase := 0 # 0: idle, 1: choose, 2: afterword
var picked := 0
var secs := 0.
var in_reach := false
var built := false
var denied := ""
var inked := false
var handoffs := 0
var history := 0
var resume_page := false
var visible_hint := false
var attachment:BoneAttachment3D
var light_mark:Node3D
var wind_mark:Node3D
var stamp_clock := 0.
var ink_w := 0.
var ring_d := 0.

func bind(host:Node, router:Node)->bool:
    if not is_instance_valid(host) or not is_instance_valid(router): return false
    if host.scene_file_path!="res://main.tscn" or host.get_tree().current_scene!=host or router.active_id!="NN" or router.busy: return false
    if host.has_node("JianhuWindowInk") or host.testing: return false
    name="JianhuWindowInk"
    scene=host
    hub=router
    hero=host.player
    process_mode=Node.PROCESS_MODE_ALWAYS
    host.add_child(self)
    return true

func _empty(a:Vector3,b:Vector3)->bool:
    var q:=PhysicsRayQueryParameters3D.create(a,b,3,[hero.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _safe()->bool:
    # R2 parked on existing north quay; moved off the atlas M2 paved vehicle lane.
    if FileAccess.get_sha256("res://art/site/streets.glb")!="85d4fb00b954b3b256bfc861c69eb24482d2ee959536109600c8c9c4fec0c7bd":return false
    for u in [-.22,0.,.22]:
        for v in [-.19,0.,.19]:
            var p:=SPOT+Vector3(u,0.,v)
            var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.45,p-Vector3.UP*.15,1,[hero.get_rid()])
            var hit:=get_world_3d().direct_space_state.intersect_ray(q)
            if hit.is_empty() or hit.normal.y<.96 or absf(hit.position.y)>.035 or scene.sound.terrain(p)>=128: return false
            if not _empty(p+Vector3.UP*.09,p+Vector3.UP*1.82):return false
    return true

func _build()->void:
    if not _safe():
        denied="ground"
        return
    font=FontVariation.new()
    font.base_font=load(BOOKFONTS[0])
    var ff:Array[Font]=[]
    for i in range(1,BOOKFONTS.size()):ff.append(load(BOOKFONTS[i]) as Font)
    font.fallbacks=ff
    for line:String in WORDS:
        for c in line.length():
            var cp:int=line.unicode_at(c)
            if not font.base_font.has_char(cp) and not ff.any(func(f):return f.has_char(cp)):
                denied="glyph "+line.substr(c,1)
                return
    var maker:=load(ART) as Script
    actor=maker.call("create_actor","xu_miao")
    if not is_instance_valid(actor):
        denied="cast"
        return
    add_child(actor)
    actor.position=SPOT
    actor.rotation.y=.38
    actor.set_state("sketch")
    actor.reset_physics_interpolation()
    actor.set_external_clock(true)
    _attach_paper()

    canvas=CanvasLayer.new()
    canvas.layer=9
    add_child(canvas)
    paper=Control.new()
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    paper.focus_mode=Control.FOCUS_NONE
    paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    paper.visible=false
    canvas.add_child(paper)
    paper.draw.connect(_draw_page)
    built=true

func _allowed()->bool:
    return scene==get_tree().current_scene and not get_tree().paused and not hub.busy and hub.active_id=="NN" and hero.control_enabled and hero.camera.is_current() and not hero.close_up and not hero.postcard and scene.guide.page==0 and scene.guide.visible and scene.guide.show_hud and not scene.guide.capturing

func _focused()->bool:
    var chest:=SPOT+Vector3.UP*1.18
    var cam:Camera3D=hero.camera
    var d:float=hero.global_position.distance_to(SPOT)
    return _allowed() and hero.is_on_floor() and d<RADIUS and d>.55 and cam.is_position_in_frustum(chest) and _empty(cam.global_position,chest) and _empty(hero.global_position+Vector3.UP*1.2,chest)

func _physics_process(dt:float)->void:
    if not denied.is_empty() or not is_instance_valid(hero):return
    var distance:float=hero.global_position.distance_to(SPOT)
    if not built:
        if distance>26. or not _allowed():return
        _build()
        if not built:
            print("INK: ",denied)
            return
    actor.visible=distance<33. and distance>.45 and hero.camera.global_position.distance_to(SPOT+Vector3.UP*1.08)>.82
    if not actor.visible:
        if not in_reach and not visible_hint and not paper.visible:return
        paper.visible=false
        in_reach=false
        phase=0
        _finish_strokes()
        visible_hint=false
        return
    if not _allowed():
        visible_hint=false
        in_reach=false
        phase=0
        _finish_strokes()
        paper.visible=false
        return
    actor.step_pose(minf(.05,dt))
    stamp_clock+=dt
    if picked!=0:
        light_mark.visible=picked==1
        wind_mark.visible=picked==2
        light_mark.scale.y=maxf(.018,ink_w)
        wind_mark.scale.y=maxf(.018,ring_d)
        wind_mark.rotation.x=.12*sin(stamp_clock*3.1)
        light_mark.rotation.x=.034*sin(stamp_clock*2.8)
    var can:=_focused()
    var sight:=SPOT+Vector3.UP*1.19
    var tip:bool=history==0 and not can and distance>RADIUS and distance<7.4 and hero.camera.is_position_in_frustum(sight) and _empty(hero.camera.global_position,sight)
    if tip!=visible_hint:
        visible_hint=tip
        paper.visible=tip or can
        paper.queue_redraw()

    if can!=in_reach:
        in_reach=can
        paper.visible=can or visible_hint
        phase=0
        resume_page=can and history>0
        actor.set_state("sketch")
        if not can:
            secs=0.
            # A revealed note stays under the real pad even after walking away.
            _finish_strokes()
        paper.queue_redraw()
    var look:Vector3=hero.global_position-SPOT
    var yaw:float=atan2(-look.x,-look.z) if in_reach else .38
    if phase==2:
        secs+=dt
        var t:=smoothstep(.0,.8,secs)
        if picked==1:
            ink_w=t
        else:
            ring_d=t
        if secs>.8 and not inked:
            actor.set_state("sketch")
            inked=true
        if secs>.8 and secs<2.8:
            yaw=lerp_angle(yaw,.20 if picked==1 else 2.81,sin((secs-.8)*PI*.5)*.48)
        if secs<3.1:paper.queue_redraw()
    actor.rotation.y=lerp_angle(actor.rotation.y,yaw,1.-exp(-5.*dt))

func _finish_strokes()->void:
    ink_w=1. if picked==1 else 0.
    ring_d=1. if picked==2 else 0.

func _unhandled_key_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo or e.is_command_or_control_pressed() or e.alt_pressed or e.shift_pressed:return
    var k:int=e.physical_keycode if e.physical_keycode else e.keycode
    if not built or not in_reach or not _allowed():return
    if k==KEY_F:
        if phase==0 and resume_page:
            phase=2
            secs=3.20
            inked=true
            actor.set_state("nod")
        else:
            resume_page=false
            _finish_strokes()
            phase=0 if phase==1 else 1
            secs=0.
            actor.set_state("listen" if phase==1 else "sketch")
    elif phase==1 and k in [KEY_1,KEY_2]:
        phase=2
        picked=1 if k==KEY_1 else 2
        history+=1
        secs=0.
        ink_w=0.
        ring_d=0.
        inked=false
        actor.set_state("nod" if picked==1 else "sketch")
    else:return
    handoffs+=1
    paper.queue_redraw()
    get_viewport().set_input_as_handled()

# Authored geometry tied to the Pad bone: the existing 240mm notebook's page
# occupies y=[-.0885,.0885] in its local (.72,.693974) plane. The hanging tabs
# meet its lower binding and outer cover, not the wrist, ground or free world.
func _attach_paper()->void:
    attachment=BoneAttachment3D.new()
    attachment.name="PageNotch"
    actor.rig.add_child(attachment)
    attachment.bone_name="Pad"
    var edge:=Node3D.new()
    attachment.add_child(edge)
    edge.rotation.x=atan2(.693974,.72)
    edge.position=Basis(Vector3.RIGHT,edge.rotation.x)*Vector3(.032,-.077,.0149)
    light_mark=Node3D.new()
    wind_mark=Node3D.new()
    light_mark.name="WarmWindow"
    wind_mark.name="LakeRibbon"
    edge.add_child(light_mark)
    edge.add_child(wind_mark)
    for marker in [light_mark,wind_mark]:marker.visible=false
    _stamp(light_mark,[-.024,0.,.024,0.,.024,-.103,0.,-.087,-.024,-.103],"d06a3c",0.)
    _stamp(light_mark,[-.015,-.027,.015,-.027,.015,-.059,-.015,-.059],"ffe0a0",.0017)
    _stamp(light_mark,[-.002,-.027,.002,-.027,.002,-.059,-.002,-.059],"955748",.0034)
    _stamp(light_mark,[-.015,-.038,.015,-.038,.015,-.042,-.015,-.042],"955748",.0034)
    _stamp(wind_mark,[-.023,0.,.023,0.,.017,-.05,.025,-.094,.018,-.122,-.017,-.098,-.025,-.057],"157985",0.)
    for i in 3:
        var y:float=-.032-.015*i
        var x:float=.003*sin(i*2.2)
        _stamp(wind_mark,[x-.012,y,x+.011,y-.002,x+.013,y-.006,x-.013,y-.005],"d5f5d6",.0018)

func _stamp(host:Node3D,points:Array,col:String,lift:float)->void:
    var loop:=PackedVector2Array()
    var verts:=PackedVector3Array()
    var normals:=PackedVector3Array()
    for j in range(0,points.size(),2):
        var pt:=Vector2(points[j],points[j+1])
        loop.append(pt)
        verts.append(Vector3(pt.x,pt.y,lift))
        normals.append(Vector3.BACK)
    var arr:Array=[]
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX]=verts
    arr[Mesh.ARRAY_NORMAL]=normals
    arr[Mesh.ARRAY_INDEX]=Geometry2D.triangulate_polygon(loop)
    var geo:=ArrayMesh.new()
    geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color(col)
    mat.roughness=.9
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    var stroke:=MeshInstance3D.new()
    stroke.mesh=geo
    stroke.material_override=mat
    stroke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(stroke)

func _draw_page()->void:
    var full:=paper.size
    if full.x<300 or full.y<270:return
    var sc:=minf(1.,minf((full.x-40.)/784.,(full.y-128.)/171.))
    var w:=290. if phase==0 else 760.
    var h:=48. if phase==0 else 156.
    var origin:=Vector2((full.x-w*sc)*.5,full.y-104.-h*sc)
    paper.draw_set_transform(origin,0.,Vector2.ONE*sc)
    _slip(0,0,w,h,"10263dec",12.)
    _slip(0,0,5,h,"ffce82",2.)
    if phase==0:
        if visible_hint:
            _type("许渺     ·     靠近看画",26,31,19,"ffebcf")
        else:
            _slip(16,9,33,30,"ffe0a5",6.)
            _type("F",27,31,18,"173651")
            _type("许渺    ·    窗外的风",63,31,19,"fff8df")
        return
    _type("许渺",24,35,23,"ffce8a")
    _type("鉴湖北岸  /  窗外的风",107,33,16,"b6d8dd")
    _type(reply_line(),24,79,23,"fffdf6")
    if phase==1:
        _choice(24,"1",WORDS[2],"f7c67d")
        _choice(221,"2",WORDS[3],"96e2d9")
    else:
        _choice(24,"F",WORDS[6],"f8e2bd")
    paper.draw_set_transform(origin+Vector2(531,13)*sc,-.032,Vector2.ONE*sc)
    _sketch()

func reply_line()->String:
    return WORDS[1] if phase==1 else WORDS[(11 if resume_page else 3)+picked]
    
func _slip(x:float,y:float,w:float,h:float,col:String,r:float)->void:
    var box:=StyleBoxFlat.new()
    box.bg_color=Color(col)
    box.set_corner_radius_all(int(r))
    paper.draw_style_box(box,Rect2(x,y,w,h))

func _choice(x:float,key:String,answer:String,tint:String)->void:
    _slip(x,103,173,37,"ffffff12",6.)
    _slip(x+6.,108,27,27,tint,5.)
    _type(key,x+14,128,17,"20344b")
    _type(answer,x+47,128,18,"f8fbfa")

func _type(s:String,x:float,y:float,px:int,col:String)->void:
    paper.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(col))

func _sketch()->void:
    # An animated, original miniature study on the dialogue sheet. All weather,
    # building materials and real windows remain untouched.
    _slip(3,4,210,135,"04152d8e",3.)
    _slip(0,0,210,134,"fff5db",3.)
    var mint:=Color("c0dcd2")
    var teal:=Color("34596b")
    paper.draw_rect(Rect2(10,10,190,113),Color("a4c6d3"))
    paper.draw_circle(Vector2(178,37),15,Color("fce3a8"),true,-1,true)
    paper.draw_rect(Rect2(10,22,155,62),Color("ffedd3"))
    paper.draw_rect(Rect2(10,22,155,7),Color("dfd2b9"))
    paper.draw_line(Vector2(10,21),Vector2(168,20),teal,2.,true)
    paper.draw_line(Vector2(164,21),Vector2(164,85),teal,1.3,true)
    for i in 3:
        var ax:=19.+34.*i
        paper.draw_rect(Rect2(ax,35,22,39),teal)
        paper.draw_rect(Rect2(ax+2,37,17,34),Color("6591a1"))
        paper.draw_line(Vector2(ax,46),Vector2(ax+22,45),Color("fff0db"),2.,true)
        paper.draw_line(Vector2(ax+11,35),Vector2(ax+11,73),Color("fff0db"),1.5,true)
        paper.draw_line(Vector2(ax-3,74),Vector2(ax+25,75),teal,1.5,true)
        for j in 3:
            var d:=float(j)*2.
            paper.draw_line(Vector2(ax+d,92+j*9),Vector2(ax+20+d,93+j*9),Color("749ca7"),2.,true)
    paper.draw_line(Vector2(10,85),Vector2(200,83),Color("fbf2d2"),3.,true)
    paper.draw_line(Vector2(10,81),Vector2(165,82),teal,1.3,true)
    for i in 9:
        var y:=89.+fmod(13.*i,31.)
        var x:=11.+fmod(41.*i,164.)
        paper.draw_line(Vector2(x,y),Vector2(x+17,y+1),mint,1.4,true)
    if phase==1:
        for i in 4:
            var x:=121.+8.*i
            paper.draw_line(Vector2(x,35),Vector2(x+5,35),Color("d79b6a"),1.4)
    elif picked==1:
        paper.draw_rect(Rect2(120,35,32*ink_w,18),Color("9e5a43"))
        paper.draw_rect(Rect2(122,37,28*ink_w,14),Color("ffba54"))
        if ink_w>.60:
            paper.draw_line(Vector2(136,35),Vector2(136,53),Color("fff7cf"),2.)
            paper.draw_line(Vector2(119,54),Vector2(154,54),teal,1.5)
            for i in 3:
                paper.draw_line(Vector2(123+i*4,91+i*7),Vector2(150-i*3,92+i*7),Color("fce6ae"),2.,true)
    elif picked==2:
        for i in 4:
            var x:=124.+(i-1.4)*sin(secs*5.)*5.
            paper.draw_line(Vector2(x,93+i*7),Vector2(x+28.*ring_d,93+i*7),Color("fff0b4"),3.,true)
            if i<3:paper.draw_arc(Vector2(140.,100.),(10.+i*13.)*ring_d,.15,1.32,16,Color("e5f6ef"),1.5,true)
    for i in 3:
        paper.draw_circle(Vector2(80+i*24,6),2.15,Color("a78e73"))
    paper.draw_rect(Rect2(90,-3,33,9),Color("dfad77"))
