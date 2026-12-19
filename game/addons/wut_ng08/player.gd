extends "res://addons/wut_ml07/player.gd"
## Horizontal location alone is insufficient on the shared tunnel roof.
var north_area:=PackedVector2Array()
func at_gate(pos:Vector3)->bool:
    if north_area.is_empty() or pos.y<-.42:return false
    return Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),north_area)
func in_link()->bool:
    return not at_gate(position) and super.in_link()
func in_park()->bool:
    return at_gate(position) or super.in_park()
