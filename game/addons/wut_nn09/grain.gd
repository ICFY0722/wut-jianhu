extends "res://addons/wut_nn08/grain.gd"
var road_paths:Array[PackedVector2Array]=[]
func setup(player:CharacterBody3D,layout:Dictionary)->void:
    var world=get_parent().campus
    if world.fitted:
        for way in world.road.footways:
            road_paths.append(_coord_list(way.rim))
    super.setup(player,layout)

func terrain(pos:Vector3)->int:
    if pos.x> -36. and pos.x<42. and pos.z>173. and pos.z<181.:
        for outline in road_paths:
            if Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),outline):return 127
    return super.terrain(pos)
