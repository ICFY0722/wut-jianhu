extends Node
## Camera demonstration rendered from the running level. Frame timing targets 60 fps.
const END:=3120
const CUTS:=[0,251,488,904,1184,1412,1830,2040,2220,2420,2818,END]
var world
var p
var directory:String
var film_overlay:CanvasLayer
var fade:ColorRect
var heading:Label
var sub:Label
var wash:TextureRect
var clip:=0
var actual:=false
var failures:=0

func caption(pos:Vector2,title:String,px:int,shade:Color)->Label:
    var text:=Label.new()
    text.add_theme_font_override("font",preload("res://ui/campus.ttf"))
    text.add_theme_font_size_override("font_size",px)
    text.add_theme_color_override("font_color",shade)
    text.add_theme_color_override("font_outline_color",Color("0e234179"))
    text.add_theme_constant_override("outline_size",4 if px>20 else 3)
    text.text=title
    text.position=pos
    film_overlay.add_child(text)
    return text

func install_captions()->void:
    film_overlay=CanvasLayer.new()
    film_overlay.layer=48
    film_overlay.scale=Vector2.ONE*(get_viewport().get_visible_rect().size.x/1600.)
    add_child(film_overlay)
    wash=TextureRect.new()
    var dark:=Gradient.new()
    dark.offsets=PackedFloat32Array([.0,.32,.64,1.])
    dark.colors=PackedColorArray([Color("0b193dc4"),Color("0c2045a2"),Color("10234445"),Color("172a4700")])
    var tex:=GradientTexture2D.new()
    tex.width=320
    tex.height=150
    tex.gradient=dark
    tex.fill=GradientTexture2D.FILL_RADIAL
    tex.fill_from=Vector2(.05,.92)
    tex.fill_to=Vector2(.88,.29)
    wash.texture=tex
    wash.size=Vector2(805,547)
    wash.position=Vector2(0,353)
    film_overlay.add_child(wash)
    heading=caption(Vector2(62,652),"鉴湖  ·  晴日",57,Color("fff8ed"))
    sub=caption(Vector2(64,736),"WHUT OPEN WORLD     /     武汉理工大学鉴湖校区",21,Color("fffffc"))
    var attribution:=caption(Vector2(40,853),"© OpenStreetMap contributors   ·   ODbL 1.0   ·   openstreetmap.org/copyright",15,Color("ffffffce"))
    attribution.position.x=1556.-attribution.size.x
    fade=ColorRect.new()
    fade.color=Color("101c36")
    film_overlay.add_child(fade)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_position(place:Vector3,yaw:float,pitch:float,radius:float=4.85)->void:
    p.control_enabled=true
    p.set_close_up(false)
    p.radius=radius
    p.respawn(place,yaw,pitch)
    p.visual.turn=0.
    p.visual.yaw_prev=p.visual.rotation.y
    p.visual.weight=0.
    p.visual.run=0.
    p.visual.air=0.
    p.visual.landing=0.
    p.visual.last_velocity=0.
    p.visual.swing_speed=0.
    p.camera.fov=53.
    p.camera.current=true
    Input.action_release("go_up")
    Input.action_release("sprint")
    Input.action_release("hop")

func run(scene:Node)->void:
    world=scene
    p=scene.player
    directory=OS.get_environment("WHUT_QA_DIR")
    if directory=="":directory="user://qa"
    DirAccess.make_dir_recursive_absolute(directory)
    actual=OS.has_feature("movie") or not Engine.get_write_movie_path().is_empty()
    print("TOUR ",get_window().size," capture=",actual," audio=",AudioServer.get_driver_name())
    install_captions()
    var duration:=101 if OS.get_cmdline_user_args().has("--film-check") else END
    for i in duration:
        var changed:=false
        if i==0:changed=true
        elif i==CUTS[clip+1]:
            clip+=1
            changed=true
        var frame:int=i-CUTS[clip]
        var span:int=CUTS[clip+1]-CUTS[clip]
        var t:=float(frame)/float(span-1)
        var u:=smoothstep(0.,1.,t)
        if changed:
            print("SHOT ",clip," tick=",i," position=",p.position)
            if clip>0 and p.position.y<-.01:
                failures+=1
        match clip:
            0:
                if changed:
                    set_position(Vector3(0.,.0,61.7),.0,-.04)
                    p.control_enabled=false
                p.visual.update_pose(1./60.,0.,true,.0)
                p.camera.global_position=Vector3(-20.3+9.4*t,13.78-6.52*t,64.3-6.6*t)
                p.camera.look_at(Vector3(1.3,9.38-2.45*t,23.3))
            1:
                if changed:
                    set_position(Vector3(0.,.0,61.7),.0,-.04)
                    p.set_close_up(true)
                p.yaw=PI+.58-.93*u
                p.pitch=-.074+.052*u
                p.radius=1.39-.259*u
            2:
                if changed:set_position(Vector3(0.,.0,61.7),.0,-.036)
                if frame==12:Input.action_press("go_up")
                if frame==120: Input.action_press("sprint")
                if frame==235: Input.action_press("hop")
                if frame==238: Input.action_release("hop")
                if frame==384:
                    Input.action_release("go_up")
                    Input.action_release("sprint")
                p.pitch=-.043+.248*u
                p.radius=4.85+.35*sin(t*PI)
                if frame>398:p.yaw=.176*smoothstep(398.,415.,frame)
            3:
                if changed:
                    set_position(Vector3(-101.6,.0,75.65),-1.556,-.018,4.49)
                    Input.action_press("go_up")
                    Input.action_press("sprint")
                p.pitch=-.185+.12*u
            4:
                if changed:set_position(Vector3(-117.35,.0,87.8),-2.977,.079,5.)
                p.yaw=3.306-.623*u
                p.pitch=.08+.204*smoothstep(.04,.54,t)
            5:
                if changed:set_position(Vector3(-85.,.0,127.),1.9,-.061)
                p.yaw=1.66+.328*u
                p.pitch=-.112+.145*u
                if frame==82:world.lighting.select(true)
            6:
                if changed:
                    set_position(Vector3(87.73,.0,69.76),.0,.14)
                    Input.action_press("go_up")
                if frame==127:Input.action_release("go_up")
                p.yaw=.11-.235*u
                p.pitch=.236-.145*u
                p.radius=5.14-.82*u
            7:
                if changed:set_position(Vector3(36.4,.0,-39.2),.94,.162)
                p.yaw=1.25-.457*u
                p.pitch=.127+.06*u
                p.radius=4.29+1.31*u
            8:
                if changed:
                    set_position(Vector3(-10.18,.0,-145.28),.0,.118)
                    Input.action_press("go_up")
                p.yaw=.103-.339*u
                p.pitch=.147-.172*u
                p.radius=5.44
                if frame==90:world.lighting.set_time(2)
            9:
                if changed:
                    world.lighting.set_time(2,true)
                    set_position(Vector3(-536.54,.0,468.79),-1.0464,.301)
                    p.set_postcard(true)
                p.camera.global_position=p.PHOTO_ORIGIN+Vector3(1.2,1.04,4.52)*(1.-u)
                p.camera.rotation=p.PHOTO_ANGLES+Vector3(-.093,.104,.009)*(1.-u)
                p.camera.fov=p.PHOTO_FOV+2.6*(1.-u)
            10:
                if changed:
                    world.lighting.set_time(1,true)
                    set_position(Vector3(2.4,.0,52.35),.0,-.046,3.46)
                    p.visual.rotation.y=.06
                    p.visual.yaw_prev=.06
                p.yaw=.22+.25*u
                p.radius=3.01+.91*u
                p.pitch=-.161+.068*u
        var rise:=smoothstep(6.,51.,i)*(1.-smoothstep(174.,236.,i))
        if clip>=6 and clip<=9:
            var places:=["鉴湖第三教学楼","学海公寓","学海园区","和成中心"]
            var labels:=["鉴湖校区    /    鉴三","鉴湖校区    /    A 栋","鉴湖校区    /    三舍与六舍","南湖大创园视角    /    「武理之根」"]
            heading.text=places[clip-6]
            heading.add_theme_font_size_override("font_size",43)
            sub.text=labels[clip-6]
            rise=smoothstep(11.,46.,frame)*(1.-smoothstep(span-61.,span-15.,frame))
        if clip==10:
            heading.text="WHUT OPEN WORLD"
            heading.add_theme_font_size_override("font_size",41)
            sub.text="鉴湖校区     /     0.1.0"
            rise=smoothstep(24.,96.,frame)*(1.-smoothstep(256.,293.,frame))
        heading.modulate.a=rise
        sub.modulate.a=rise
        wash.modulate.a=rise
        var a:=1.-smoothstep(0.,32. if clip==0 else 5.,frame)
        var b:=1.-smoothstep(0.,49. if clip==10 else 5.,span-frame-1)
        fade.color.a=maxf(a,b)
        if clip==10:AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,1.-smoothstep(178.,277.,frame))))
        if i==duration-22:
            # Movie Maker stops its offline audio driver immediately on quit.
            # Let the mixer release the looping Vorbis playbacks beforehand.
            for track in world.sound.get_children():
                track.stop()
                track.stream=null
        await get_tree().process_frame
        if frame in [28,span>>1,span-27] or (clip==2 and frame==254):
            await RenderingServer.frame_post_draw
            var img:=get_viewport().get_texture().get_image()
            if img.save_png(directory.path_join("shot%d_%d.png"%[clip,frame]))!=OK:failures+=1
    print("END TOUR failures=",failures)
    get_tree().quit(failures)
