extends "res://test/route.gd"
## Arrive by map, walk the park with the normal input system, then return by map.
func tap(code:Key)->void:
    key(code,true)
    Input.flush_buffered_events()
    await get_tree().process_frame
    key(code,false)
    Input.flush_buffered_events()
    await get_tree().process_frame

func run(scene:Node)->void:
    root=scene
    p=scene.player
    dir=OS.get_environment("WHUT_QA_DIR")
    if dir.is_empty():dir="user://qa"
    DirAccess.make_dir_recursive_absolute(dir)
    await tap(KEY_M)
    await tap(KEY_6)
    last=p.position
    await tick(23)
    check(p.in_park() and p.is_on_floor(),"park by M 6")
    var contacts:int=root.sound.rubber_count
    var count:=0
    for t in [[-536.54,410.51,"Dachuang road",.0],[-496.75,410.51,"garden",.0],
            [-490.6,406.43,"pavement",.0],[-482.35,404.88,"lixing",-1.511],
            [-491.66,408.74,"junction",.0],[-488.67,424.66,"bend",.0],[-486.77,442.,"liyan",-1.546],
            [-486.44,454.74,"lane",.0],[-486.63,466.42,"ligong",-1.903]]:
        if not await go(t[0],t[1],t[2]):
            await shot("park_blocked")
            break
        if t[3]!=0.:
            look(t[3],.24)
            await tick(16)
            await shot(t[2])
            check((root.sound.terrain(p.position)&128)==0,"stone entrance "+t[2])
            count+=1
    check(count==3 and falls==0 and distance>165.,"park walk %.2f m, falls %d"%[distance,falls])
    check(root.sound.rubber_count-contacts==3,"three park speed humps")
    var out:=FileAccess.open(dir.path_join("park.json"),FileAccess.WRITE)
    out.store_string(JSON.stringify({"distance_m":distance,"falls":falls,"samples":path_log,"ticks":uptime}))
    out.close()
    await tap(KEY_M)
    await tap(KEY_1)
    for i in 15:await get_tree().physics_frame
    check(not p.in_park() and p.is_on_floor() and p.position.distance_to(p.START)<.23,"return to Jianhu by M 1")
    print("END PARK failures=",failures)
    await drain_test_audio()
    get_tree().quit(0 if failures==0 else 1)
