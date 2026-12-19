extends Node
## Reflection uses the player's actual view mirrored through the water plane.
## The half-resolution pass only runs when the pond can be seen.
const LEVEL := -0.48
const CENTRE := Vector3(-126.,LEVEL,130.)
const WATER_MASK := 2
# The two water bodies share a datum and one reflection viewport.
# A chain of centres tracks the crescent instead of rendering its empty middle.
const LONGYUN := [Vector3(-1207.,LEVEL,288.),Vector3(-1110.,LEVEL,255.),
    Vector3(-1015.,LEVEL,209.),Vector3(-960.,LEVEL,172.),Vector3(-906.,LEVEL,161.),
    Vector3(-810.,LEVEL,194.),Vector3(-710.,LEVEL,212.),Vector3(-692.,LEVEL,264.)]
func _near_water(eye:Vector3,f:Vector3)->bool:
    var vec:=CENTRE-eye
    if vec.length_squared()<11881. and vec.dot(f)>-44.:return true
    if eye.x> -572.:return false
    for centre:Vector3 in LONGYUN:
        vec=centre-eye
        if vec.length_squared()<10609. and vec.dot(f)>-50.:return true
    return false

var surface: ShaderMaterial
var reflection: SubViewport
var reflected := Camera3D.new()
var source: Camera3D
var quality := true
var latest_size := Vector2i.ZERO

func setup(viewer: Camera3D, water_material: ShaderMaterial) -> void:
    source=viewer
    surface=water_material
    reflection=SubViewport.new()
    reflection.name="LakeMirror"
    reflection.world_3d=source.get_world_3d()
    reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
    reflection.positional_shadow_atlas_size=0
    reflection.size=Vector2i(768,432)
    add_child(reflection)
    reflected.cull_mask=1
    reflected.near=.1
    reflected.far=420.
    reflected.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    reflection.add_child(reflected)
    reflected.current=true
    surface.set_shader_parameter("mirror",reflection.get_texture())
    process_priority=30

func _process(_delta: float) -> void:
    if not source or not source.is_inside_tree():return
    var eye:=source.global_position
    var f:= -source.global_basis.z
    var active:=quality and _near_water(eye,f)
    surface.set_shader_parameter("active",active)
    if not active:
        reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
        return
    var size:=get_window().size
    var half_width:=clampi(int(size.x*.56),400,1104)
    var new_size:=Vector2i(half_width,roundi(half_width*float(size.y)/maxf(1.,size.x)))
    if latest_size!=new_size:
        latest_size=new_size
        reflection.size=new_size
    reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    reflected.fov=source.fov
    eye.y=2.0*LEVEL-eye.y
    reflected.global_transform=Transform3D(Basis.looking_at(Vector3(f.x,-f.y,f.z),Vector3.UP),eye)
