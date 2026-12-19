extends Node
var scene
var p
var directory:String
var failures:=0

func wait_frames(n:int)->void:
    for i in n:await get_tree().process_frame

func check(ok:bool,why:String)->void:
    if not ok:failures+=1
    print(("PASS " if ok else "FAIL ")+why)

func shot(label:String):
    await RenderingServer.frame_post_draw
    var frame:=get_viewport().get_texture().get_image()
    if p.postcard:
        frame=p.postcard_image(frame)
    check(frame.save_png(directory.path_join(label+".png"))==OK,"capture "+label)

func run(main:Node)->void:
    p=main.player
    scene=main
    directory=OS.get_environment("WHUT_QA_DIR")
    if directory=="":directory="user://qa"
    DirAccess.make_dir_recursive_absolute(directory)
    print("LANDMARKS ",get_window().size)
    p.respawn(Vector3(-536.54,.1,468.79),-1.0464,.301)
    await wait_frames(25)
    check(p.is_on_floor() and p.in_park(),"park arrival")
    check(main.campus.style_cache.has("diamond") and main.campus.style_cache.has("hecheng"),"shared Hecheng model")
    await shot("nanhu")
    p.set_postcard(true)
    var labels:=["day","dusk","night"]
    for mode in 3:
        main.lighting.set_time(mode,true)
        await wait_frames(12)
        await shot("hecheng_"+labels[mode])
    p.set_postcard(false)
    await wait_frames(8)
    await shot("nanhu_night")
    for row in [["north_bank",Vector3(-117.35,.13,87.8),2.902,.272],["arrival",Vector3(0.,.12,61.7),0.,-.04],
                ["road",Vector3(-94,.12,75.),-1.475,.011],["willow",Vector3(-85.,.09,127.),2.065,.093]]:
        p.respawn(row[1],row[2],row[3])
        await wait_frames(17)
        await shot("night_"+row[0])
        check(p.is_on_floor(),"ground "+row[0])
    print("END LANDMARKS failures=",failures)
    get_tree().quit(0 if failures==0 else 1)
