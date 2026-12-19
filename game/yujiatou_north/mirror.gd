extends Node
## One plane for all three water bodies. Surface-only layer 2 prevents input/output feedback.
## The original courtyard contains a below-ground backing slab: it must not obscure the mirror.
const LEVEL:=.009
const PATCHES:=[
    Vector3(27.,LEVEL,-138.),Vector3(51.,LEVEL,-124.),Vector3(72.,LEVEL,-174.),
    Vector3(100.,LEVEL,-202.),Vector3(137.,LEVEL,-225.),Vector3(164.,LEVEL,-194.),
    Vector3(278.,LEVEL,280.)]
var water_materials:Array[ShaderMaterial]=[]
var reflected:Camera3D
var buffer:SubViewport
var viewer:Camera3D
var cached_size:=Vector2i.ZERO
var mirror_active:=false

func setup(mats:Array[ShaderMaterial])->void:
    water_materials=mats
    process_priority=35
    if DisplayServer.get_name()=="headless":
        set_process(false)
        return
    buffer=SubViewport.new()
    buffer.name="WaterlineReflection"
    buffer.world_3d=get_viewport().world_3d
    buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
    buffer.size=Vector2i(864,486)
    buffer.positional_shadow_atlas_size=0
    add_child(buffer)
    reflected=Camera3D.new()
    reflected.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    reflected.cull_mask=1
    reflected.near=.08
    reflected.far=438.
    buffer.add_child(reflected)
    reflected.current=true
    for mat in water_materials:mat.set_shader_parameter("mirror",buffer.get_texture())

func want_mirror(eye:Vector3,look:Vector3)->bool:
    if eye.y<=LEVEL:return false
    for point:Vector3 in PATCHES:
        var d:=point-eye
        if d.length_squared()<17956. and d.dot(look)>-52.:return true
    return false

func reflected_view(cam:Transform3D)->Transform3D:
    var eye:=cam.origin
    eye.y=2.*LEVEL-eye.y
    var f:=-cam.basis.z
    var up:=cam.basis.y
    var reflected_forward:=Vector3(f.x,-f.y,f.z)
    var reflected_up:=Vector3(-up.x,up.y,-up.z)
    return Transform3D(Basis.looking_at(reflected_forward,reflected_up),eye)

func _process(_delta:float)->void:
    viewer=get_viewport().get_camera_3d()
    if not viewer:return
    var cam:=viewer.get_global_transform_interpolated()
    var active:=want_mirror(cam.origin,-cam.basis.z)
    if mirror_active!=active:
        mirror_active=active
        for mat in water_materials:mat.set_shader_parameter("active",active)
        buffer.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
    if not active:return
    var size:=get_viewport().get_visible_rect().size
    var w:=clampi(roundi(size.x*.67),480,1440)
    var scaled:=Vector2i(w,maxi(1,roundi(w*size.y/maxf(1.,size.x))))
    if cached_size!=scaled:
        cached_size=scaled
        buffer.size=scaled
    reflected.fov=viewer.fov
    reflected.keep_aspect=viewer.keep_aspect
    reflected.global_transform=reflected_view(cam)
