extends "res://addons/wut_nn/guide.gd"
## The two new playable outlines are intentionally not given building names.
func _locate(pos:Vector3)->String:
    if main.campus.applied:
        if -167.<pos.x and pos.x< -141. and -43.<pos.z and pos.z< -20.:
            return "鉴湖 · 教学区"
        if 44.<pos.x and pos.x<110. and -164.<pos.z and pos.z< -131.:
            return "鉴湖 · 学海"
    return super._locate(pos)
func _map_page()->void:
    super._map_page()
    if not main.campus.applied or tab>1:return
    var area_nn:=Rect2(map_origin,Vector2(visible_map.width,visible_map.height)*map_scale)
    var actor_position:=_xy(actor.position.x,actor.position.z)
    var repaint:=false
    for row in main.campus.study.shells.values():
        if row.group!="campus":continue
        var screen:=PackedVector2Array()
        var inside:=true
        for pt in row.footprint:
            var here:=_xy(pt[0],pt[1])
            if not area_nn.has_point(here):inside=false
            screen.append(here)
        if not inside:continue
        draw_colored_polygon(screen.slice(0,screen.size()-1),Color("c09076"))
        draw_polyline(screen,Color("816960"),1.1,true)
        for i in range(screen.size()-1):
            if Geometry2D.get_closest_point_to_segment(actor_position,screen[i],screen[i+1]).distance_to(actor_position)<22.:
                repaint=true
    if repaint and area_nn.has_point(actor_position):
        var facing:=Vector2(-sin(actor.yaw),-cos(actor.yaw))
        var side:=facing.orthogonal()
        draw_circle(actor_position,14.,PAPER,true,-1.,true)
        draw_circle(actor_position,11.,Color("ed693f"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([actor_position+facing*20.,actor_position+facing*6.+side*7.,actor_position+facing*6.-side*7.]),Color("ed693f"))
        draw_circle(actor_position,4.,PAPER,true,-1.,true)
