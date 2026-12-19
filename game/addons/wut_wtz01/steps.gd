extends "res://scripts/sound.gd"
## Interpret the visible new pavers as stone without editing any byte grid.
var apron := PackedVector2Array()

func setup(player: CharacterBody3D, layout: Dictionary) -> void:
    super.setup(player,layout)
    for item in layout["modes"].get("wtz01",{}).get("visual_pavers",[]):
        apron.append(Vector2(item[0],item[1]))

func terrain(pos: Vector3) -> int:
    if apron.size() >= 3 and pos.x > -967. and pos.x < -938. and pos.z > 1286. and pos.z < 1303. and absf(pos.y) < .18:
        if Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),apron):
            return 127
    return super.terrain(pos)
