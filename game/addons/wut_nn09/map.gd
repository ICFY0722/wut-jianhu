extends "res://addons/wut_nn08/map.gd"
## Name only the street. The two masses have no verified identity or appearance.
func _locate(pos:Vector3)->String:
    if main.campus.fitted and pos.z>=169.5 and pos.z<184.:
        if (pos.x>=-34. and pos.x< -12.5) or (pos.x>=22. and pos.x<42.):
            return "鉴湖路 · 外形未验"
        if pos.x>=-12.5 and pos.x<22.:return "鉴湖路"
    return super._locate(pos)
