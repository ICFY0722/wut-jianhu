extends Node
## Fixed paths for *camera* only. No fixed-fps option for this test.
var p
var root
var report:={}
var failures:=0

func measure(label:String,at:Vector3,heading:float,period:int,detail:bool=true,pitch:float=-.038) -> void:
    root.lighting.set_time(period,true)
    root.set_detail(detail)
    p.respawn(at,heading,pitch)
    for i in 52:
        await get_tree().process_frame
    var frames:=PackedFloat64Array()
    var start:=Time.get_ticks_usec()
    var last:=start
    var calls:int=0
    var primitives:int=0
    for i in 250:
        var u:=float(i)/249.
        p.yaw=heading+.29*sin(u*TAU)
        p.pitch=pitch+.075*sin(u*TAU+.67)
        await get_tree().process_frame
        var now:=Time.get_ticks_usec()
        frames.append(float(now-last)/1000.)
        last=now
        calls=maxi(calls,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
        primitives=maxi(primitives,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    frames.sort()
    var data:={"fps":snappedf(frames.size()*1e6/(last-start),.1),
              "median_ms":snappedf(frames[frames.size()>>1],.01),
              "p95_ms":snappedf(frames[int(frames.size()*.95)],.01),
              "p99_ms":snappedf(frames[int(frames.size()*.99)],.01),
              "primitives_max":primitives,"draws_max":calls,"frames":frames.size()}
    report[label]=data
    print("BENCH ",label," ",data)
    if data.fps<=0.:failures+=1

func run(scene:Node):
    root=scene
    p=root.player
    Engine.max_fps=0
    var directory:=OS.get_environment("WHUT_QA_DIR")
    if directory.is_empty():directory="user://qa"
    DirAccess.make_dir_recursive_absolute(directory)
    report["device"]=RenderingServer.get_video_adapter_name()
    report["view"]=str(get_window().size)
    report["engine"]=Engine.get_version_info().string
    report["vsync"]=DisplayServer.window_get_vsync_mode()
    print("BENCH SYSTEM ",report)
    await measure("plaza",Vector3(0.,.17,61.7),.0,0)
    await measure("avenue",Vector3(-54.,.17,76.),1.55,0)
    await measure("lake",Vector3(-85.,.14,127.),1.65,0)
    await measure("sunset",Vector3(-85.,.14,127.),1.9,1)
    await measure("jian3",Vector3(87.86,.12,68.05),.016,0,true,.157)
    await measure("residences",Vector3(-12.52,.12,-145.28),.0,1,true,.118)
    await measure("nanhu_night",Vector3(-536.54,.12,468.79),-1.0464,2,true,.301)
    await measure("lightweight",Vector3(-85.,.14,127.),1.9,1,false)
    var data:=FileAccess.open(directory.path_join("benchmark.json"),FileAccess.WRITE)
    data.store_string(JSON.stringify(report,"  "))
    data.close()
    print("END BENCH failures=",failures)
    get_tree().quit(failures)
