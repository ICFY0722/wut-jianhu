extends "res://scripts/lighting.gd"
## East 0.3.2 standalone has the generic light rig. SceneTree's tween samples
## are applied later than Node._process, so synchronise on each actual sample
## (including a possible duplicate final endpoint), not in the next game frame.
## Hub 0.7 already supplies its own bridge; it is retained verbatim there.
const QS_SKY=preload("res://addons/wut_me_qiushi/qiushi_sky.gdshader")

func build(parent:Node3D)->void:
    super.build(parent)
    # This class is installed only on the original 0.3.2 generic rig.
    # The Hub uses its own matching sky plus the shared profile.
    sky_material.shader=QS_SKY
    sky_material.set_shader_parameter("clouds",sky_texture)

func _blend(weights:Vector2)->void:
    super._blend(weights)
    var stage:=get_parent()
    if is_instance_valid(stage) and stage.is_node_ready() and stage.has_method("_update_style"):
        stage.call("_update_style",true)
