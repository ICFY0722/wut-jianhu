extends Node
## Sample the skinned soles and render the real movement from the side.
var p
var cam:=Camera3D.new()
var folder:String
var failures:=0
var foot_points:=[]

func setup_feet():
    var sk:Skeleton3D=p.visual.skeleton
    # Capture the actual sole vertices in the foot's local rest coordinates.
    for key in ["FootL","FootR"]:
        var bone:int=p.visual.bones[key]
        var local:=sk.get_bone_global_rest(bone).affine_inverse()
        var vertices:=PackedVector3Array()
        for m:MeshInstance3D in p.visual.find_children("*","MeshInstance3D",true,false):
            for i in m.mesh.get_surface_count():
                var points:PackedVector3Array=m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
                for pt in points:
                    if pt.y<.037 and ((pt.x>0.)==(key=="FootL")):
                        vertices.append(local*pt)
        print(key," vertices: ",vertices.size())
        assert(vertices.size()>6)
        foot_points.append([bone,vertices])

func sample() -> float:
    var sk:Skeleton3D=p.visual.skeleton
    var bottom:=5.
    for pair in foot_points:
        var xform:=sk.get_bone_global_pose(pair[0])
        for pt in pair[1]:
            var pos:Vector3=xform*pt
            bottom=minf(bottom,pos.y+p.visual.position.y)
    return bottom

func snap(tag: String, angle:=1.57):
    var t:Vector3=p.position+Vector3.UP*.94
    cam.global_position=t+Vector3(sin(angle),.08,cos(angle))*2.68
    cam.look_at(t)
    cam.current=true
    await RenderingServer.frame_post_draw
    var image:=get_viewport().get_texture().get_image()
    if image.save_png(folder.path_join(tag+".png"))!=OK: failures+=1
    p.camera.current=true

func run(scene:Node):
    p=scene.player
    folder=OS.get_environment("WHUT_QA_DIR")
    if folder=="":folder="user://qa"
    DirAccess.make_dir_recursive_absolute(folder)
    cam.fov=46.
    cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(cam)
    setup_feet()
    for i in 36:await get_tree().physics_frame
    print("Rest sole ",sample())
    Input.action_press("go_up")
    for label in ["walk","run"]:
        if label=="run":Input.action_press("sprint")
        for i in 33:await get_tree().physics_frame
        var worst:=0.
        var best:=1.
        var floating:=0
        var below:=0
        for i in 93:
            await get_tree().physics_frame
            var sole:=sample()
            worst=maxf(worst,sole)
            best=minf(best,sole)
            if sole>.028: floating+=1
            if sole<-.02: below+=1
            if i in [3,9,14,20,26,32]:
                await snap(label+str(i),1.572 if i<21 else 2.86)
        print(label," min=%.4f max=%.4f m float_frames=%d below_frames=%d"%[best,worst,floating,below])
        if below>1 or (label=="walk" and floating>5):
            failures+=1
    Input.action_press("hop")
    await get_tree().physics_frame
    Input.action_release("hop")
    for i in 46:
        await get_tree().physics_frame
        if i in [5,16,22,32,42]:
            await snap("leap"+str(i),1.57 if i<22 else -2.37)
    Input.action_release("go_up")
    Input.action_release("sprint")
    await check_pleats()
    print("END GAIT failures=",failures)
    get_tree().quit(failures)

func check_pleats():
    # Make only the knee and upper stocking bright green in a separate diagnostic pass.
    # Look for exposed pixels through the dress from the front and both obliques.
    var marker:=ShaderMaterial.new()
    marker.shader=Shader.new()
    marker.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
void fragment(){ ALBEDO=UV.y<.514 ? vec3(.0,1.,.0) : vec3(.4,.4,.4); }"""
    var found:=false
    for m:MeshInstance3D in p.visual.find_children("*","MeshInstance3D",true,false):
        for i in m.mesh.get_surface_count():
            if m.mesh.surface_get_material(i).resource_name=="hosiery":
                m.set_surface_override_material(i,marker)
                found=true
    if not found:
        failures+=1
        print("FAIL missing knee material")
        return
    p.respawn()
    for i in 18:await get_tree().physics_frame
    cam.current=true
    cam.fov=37.
    Input.action_press("go_up")
    var worst:=0
    var hits:=0
    var result:Image
    var worst_tick:=-1
    for i in 190:
        if i==48: Input.action_press("sprint")
        if i==140:Input.action_press("hop")
        if i==143:Input.action_release("hop")
        await get_tree().physics_frame
        var a:=PI+.92*sin(float(i)*.083)
        var t:Vector3=p.position+Vector3.UP*.729
        cam.global_position=t+Vector3(sin(a),.084,cos(a))*2.46
        cam.look_at(t)
        await RenderingServer.frame_post_draw
        var img:=get_viewport().get_texture().get_image()
        img.resize(384,216,Image.INTERPOLATE_NEAREST)
        var n:=0
        for y in range(32,169):
            for x in range(115,270):
                var c:=img.get_pixel(x,y)
                if c.g>.84 and c.r<.12 and c.b<.12: n+=1
        if n>2:hits+=1
        if n>worst:
            worst=n
            worst_tick=i
            result=get_viewport().get_texture().get_image()
    Input.action_release("go_up")
    Input.action_release("sprint")
    if hits>0:
        failures+=1
        result.save_png(folder.path_join("cloth_failure.png"))
    print("CLOTH 190 samples, exposed frames=",hits," worst region=",worst," px at tick=",worst_tick)

