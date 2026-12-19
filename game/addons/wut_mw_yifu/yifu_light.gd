extends "res://scripts/lighting.gd"
## A Tween advances AFTER _process, so merely polling once per frame can show
## the Jianhu sun and the West sky together. Finish the local look on the same
## sample, including repeated blend endpoints, F7 and the quality toggle.
var bound_to_yifu:=false
func _apply(amount:float)->void:
    super._apply(amount)
    var district:=get_parent()
    if bound_to_yifu and is_instance_valid(district) and district.is_node_ready():
        district.last_light=Vector3(-1.,-1.,-1.)
        district.call("_sync_lighting")
