extends "res://test/route.gd"
## Route from the default spawn past the south entrance of Jian San, via every
## mapped residence. Do not call respawn() or move the actor here.
func run(scene: Node) -> void:
    root=scene
    p=root.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://world/acceptance.json"))
    var homes:Array=root.campus.manifest.modes.houses
    var visited:Dictionary={}
    last=p.position
    await tick(30)
    start_us=Time.get_ticks_usec()
    print("CAMPUS WALK ",RenderingServer.get_video_adapter_name()," ",get_window().size)
    check(p.is_on_floor() and p.position.distance_to(p.START)<.23,"ordinary start point")
    var n:=0
    for step in route:
        n+=1
        var label:String=step[2]
        if not await go(step[0],step[1],str(n)+" "+label):
            await shot("walk_blocked")
            break
        if label.is_empty():continue
        look(step[3],.116)
        await tick(23)
        var target:=Vector3(85.16,0.,55.57)
        if label.begins_with("home"):
            var room:Array=homes[int(label.right(2))]
            target=Vector3(room[3][0],0.,room[3][2])
            print("DOOR ",room[0]," OSM ",int(room[1]))
            check((root.sound.terrain(p.position)&128)==0,"paved approach "+label)
        var deviation:float=target.distance_to(p.position)
        check(not visited.has(label) and deviation<.7 and p.is_on_floor(),"approach "+label+" offset=%.3f"%deviation)
        visited[label]={"offset_m":snappedf(deviation,.001),"tick":uptime}
        await shot(label)
    var elapsed:float=(Time.get_ticks_usec()-start_us)*.000001
    check(n==route.size() and visited.size()==17 and captures==(0 if DisplayServer.get_name()=="headless" else 17),"Jian San and 16 residences")
    check(falls==0 and distance>1250.,"continuous ground distance %.2f m, falls %d"%[distance,falls])
    var out:=FileAccess.open(dir.path_join("course.json"),FileAccess.WRITE)
    out.store_string(JSON.stringify({"distance_m":distance,"visits":visited,"falls":falls,"samples":path_log,"ticks":uptime}))
    out.close()
    print("CAMPUS SIM ticks=",uptime," time_s=%.3f"%elapsed)
    print("END CAMPUS failures=",failures)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
