extends "res://scripts/lighting.gd"
## Godot applies a scene Tween after node _process(). The shared rig computes the
## base sun first. Apply the already-authored East bearing/materials on the SAME
## blend sample, not on the next frame, including the final duplicate endpoint.
## During _ready the existing East setup already performs its own first sync.
func _blend(weights:Vector2)->void:
    super._blend(weights)
    var district:=get_parent()
    if is_instance_valid(district) and district.is_node_ready() and district.has_method("_update_style"):
        district.call("_update_style",true)
