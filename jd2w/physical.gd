extends SceneTree
## New N04e-only qualification of this Windows-imported stock geometry.
## No game scene or actor; both original cutter calls operate on detached resources only.
const REV:="6b1d9928daae3867beddb1110a99468b4b09cf34"
const EXE:="8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c"
const ENTRYP:="b58651f35d6c2bca749e1edc9ec314f6ae087e6a9b85859a77784378dd25550d"
const CUTP:="c4960387f8598c613f23a38bb8c7523044f6a4cfbc9d68b8457b880e72ee3122"
const R2P:="45ddc3d167c1ae8674f84c3be9e64234ba9c34cfac13a9f1414d1385f24e92ab"
const QAP:="d11f673facfa40ed0fd68c0f961a188324be2bf7f9984871e41c45a879bd44ef"
const TITLE:="门内为游戏设计"
const LOADS:=["res://art/site/architecture_n03.glb","res://art/site/architecture.glb","res://art/site/streets.glb","res://ui/campus.ttf"]
const POSE:=Transform3D(Basis(Vector3.UP,.032783281464725346),Vector3(56.2305,0.,35.014))
const UNSAFE:=["llvmpipe","lavapipe","swiftshader","softpipe","software","microsoft basic","warp"]
func _initialize()->void:check_imported.call_deferred()
func miss(reason:String)->void:
    print("JD2W_QUAL_REFUSED ",reason)
    quit(95)
func check_imported()->void:
    if OS.get_name()!="Windows" or not OS.has_feature("x86_64"):
        miss("native-win64-only");return
    var expected:=OS.get_environment("JD2W_EXPECT").simplify_path()
    var actual:=OS.get_user_data_dir().simplify_path()
    var v:=Engine.get_version_info()
    if v.hash!=REV or v.string!="4.8-stable (official)" or expected.is_empty() or expected!=actual or not OS.get_cmdline_user_args().is_empty() or FileAccess.get_sha256(OS.get_executable_path())!=EXE:
        miss("native-engine-or-profile");return
    var kind:=RenderingServer.get_video_adapter_type()
    var gpu:=RenderingServer.get_video_adapter_name().strip_edges()
    if RenderingServer.get_rendering_device()==null or RenderingServer.get_current_rendering_method()!="forward_plus" or RenderingServer.get_current_rendering_driver_name()!="vulkan" or DisplayServer.get_name().to_lower()!="windows" or gpu.is_empty() or kind not in [RenderingDevice.DEVICE_TYPE_DISCRETE_GPU,RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU]:
        miss("real-windows-forward-plus-only");return
    for s:String in UNSAFE:
        if gpu.to_lower().contains(s):
            miss("software-renderer");return
    if current_scene!=null or not is_instance_valid(root.get_node_or_null("WutCampusHub")):
        miss("original-autoload-only");return
    var raw_path:String=get_script().resource_path.get_base_dir()
    var entry_path:=raw_path+"/n04/entry.gd"
    var cut_path:=raw_path+"/n04/cut.gd"
    if FileAccess.get_sha256(entry_path)!=ENTRYP or FileAccess.get_sha256(cut_path)!=CUTP:
        miss("original-author-byte-lock");return
    var entry:=load(entry_path) as Script
    var cutter:=load(cut_path) as Script
    if entry==null or cutter==null or not entry.can_instantiate() or not cutter.can_instantiate():
        miss("original-author-did-not-compile");return
    var items:Dictionary={}
    for n:String in LOADS:
        var as_kind:="FontFile" if n.ends_with(".ttf") else "PackedScene"
        var file:=ResourceLoader.load(n,as_kind,ResourceLoader.CACHE_MODE_IGNORE)
        if not is_instance_valid(file) or (as_kind=="PackedScene" and (not file is PackedScene or not file.can_instantiate() or file.get_state().get_node_count()<1)) or (as_kind=="FontFile" and not file is Font):
            miss("native load "+n);return
        items[n]=file
    var font:Font=items[LOADS[3]]
    for c in TITLE:
        if not font.has_char(c.unicode_at(0)):
            miss("stock notice glyph");return
    var model:Node=items[LOADS[0]].instantiate()
    var main:MeshInstance3D=(model if model.name=="architecture" else model.get_node_or_null("architecture")) as MeshInstance3D
    if main==null or not main.mesh is ArrayMesh or main.mesh.get_surface_count()!=5:
        model.free();miss("stock architecture surface");return
    var room:MeshInstance3D=main.get_node_or_null("N04WestWing/N04SouthRecess") as MeshInstance3D
    var box:CollisionShape3D=main.get_node_or_null("N04WestWing/N04Arcade/CollisionShape3D") as CollisionShape3D
    if room==null or not room.mesh is ArrayMesh or room.mesh.get_surface_count()!=7 or box==null or not box.shape is ConcavePolygonShape3D or box.shape.get_faces().size()!=240:
        model.free();miss("untouched n04 recess or arcade faces");return
    var c:RefCounted=cutter.new()
    var a:ArrayMesh=c.mesh(main.mesh,POSE.affine_inverse(),"base")
    var b:ArrayMesh=c.mesh(room.mesh,Transform3D.IDENTITY,"recess") if a!=null else null
    var sh:ConcavePolygonShape3D=c.collision_cut(box.shape) if b!=null else null
    model.free()
    if a==null or b==null or sh==null:
        miss("native author cutter refused: "+str(c.why));return
    var rp:=raw_path+"/ink_r2.gd"
    var qp:=raw_path+"/jd2_resources.gd"
    if FileAccess.get_sha256(rp)!=R2P or FileAccess.get_sha256(qp)!=QAP:
        miss("r2-author-or-independent-resource-proof-bytes");return
    var rr:=load(qp) as Script
    if rr==null or not rr.can_instantiate():
        miss("native independent R2 witness");return
    var rq:RefCounted=rr.new()
    var r2_read:Dictionary=rq.inspect(rp,expected)
    if r2_read.get("ok")!=true or r2_read.get("platform")!="Windows" or r2_read.get("driver")!="vulkan" or r2_read.get("game_route_played")!=false or r2_read.get("win_or_visual_release_approved")!=false:
        miss("independent R2 native evidence: "+str(r2_read.get("error","wrong scope")));return
    await RenderingServer.frame_post_draw
    var frame:=root.get_texture().get_image()
    if frame==null or frame.is_empty() or frame.get_width()<64 or frame.get_height()<64:
        miss("native renderer frame not proved");return
    var out:=FileAccess.open("user://physical.json",FileAccess.WRITE)
    if out==null:
        miss("no scoped proof write");return
    out.store_string(JSON.stringify({"platform":OS.get_name(),"user_dir":actual,"version":v.string,"hash":v.hash,"driver":"vulkan","method":"forward_plus","adapter":gpu,"device_type":int(kind),"display":DisplayServer.get_name(),"loaded":true,"resources":LOADS,"width":frame.get_width(),"height":frame.get_height(),"n04_detached_cut":true,"original_author":{"entry.gd":ENTRYP,"cut.gd":CUTP},"atlas_started":false,"r2_resources":r2_read,"r2_author_sha256":R2P,"r2_probe_sha256":QAP}))
    out.close()
    quit(0)
