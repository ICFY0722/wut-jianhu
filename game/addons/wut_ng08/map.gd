extends "res://addons/wut_ml07/map.gd"
const NORTH:=10
var north_info:Dictionary={}
var frame:=Vector2.ZERO

func setup(scene:Node)->void:
    super.setup(scene)
    if main.campus.gate_applied:north_info=main.campus.district

func _active_tab()->int:
    return NORTH if actor.at_gate(actor.position) else super._active_tab()
func _locate(pos:Vector3)->String:
    if not actor.at_gate(pos):return super._locate(pos)
    var h:=Vector2(pos.x,pos.z)
    if h.distance_to(Vector2(-566.4,244.6))<36.:return "南湖 · 花园"
    if h.x< -604.:return "南湖 · 梅岭路"
    if h.y>208.:return "南湖 · 北门南侧"
    return "南湖校区北门"
func activate(action:String)->void:
    if action=="home" and actor.at_gate(actor.position) and not capturing:
        travel(main.campus._v(north_info.entry),north_info.direction[0],north_info.direction[1])
        return
    super.activate(action)
func _tile(p:Vector2)->Vector2:
    return frame+(p+Vector2(683.,55.))*2.36
func _series(pts:Array)->PackedVector2Array:
    var v:=PackedVector2Array()
    for p in pts:v.append(_tile(Vector2(p[0],p[1])))
    return v
func _map_page()->void:
    if tab!=NORTH or north_info.is_empty():
        super._map_page()
        return
    var origin:=(size-Vector2(1352,804))*.5
    _box(Rect2(origin+Vector2(0,7),Vector2(1352,804)),Color("081e3436"),24)
    _box(Rect2(origin,Vector2(1352,804)),PAPER,24)
    _title(origin+Vector2(41,52),"南湖南院","WHUT   /   NORTH GATE")
    _button("tab4",Rect2(origin+Vector2(793,28),Vector2(158,47)),"南湖 · 博学")
    _button("tab3",Rect2(origin+Vector2(963,28),Vector2(158,47)),"南北通道")
    _button("resume",Rect2(origin+Vector2(1140,28),Vector2(171,47)),"返回","Esc")
    frame=origin+Vector2(38,95)
    _box(Rect2(frame,Vector2(780,685)),Color("ebefe3"),17)
    var rim:=_series(north_info.sector)
    rim.resize(rim.size()-1)
    draw_colored_polygon(rim,Color("d1e1ca"))
    for k in north_info.chart:
        var road:bool=int(k) in [240079268,240617301,240617303,240617304,240617305,240617306,850367642]
        for chain in north_info.chart[k]:
            var path:=_series(chain)
            if path.size()<2:continue
            draw_polyline(path,Color("b6afa1") if road else Color("a8b89d"),11.5 if road else 5.7,true)
            draw_polyline(path,PAPER,8.3 if road else 3.2,true)
    for chain in north_info.spurs:draw_polyline(_series(chain),Color("fff6d8"),4.6,true)
    var drop:=_series(north_info.open_ramp)
    drop.resize(drop.size()-1)
    draw_colored_polygon(drop,Color("8493a4"))
    var wall:=_tile(Vector2(north_info.gate_centre[0],north_info.gate_centre[1]))
    var stride:=Vector2(.716,.698)*22.2
    draw_line(wall-stride,wall+stride,Color("914637"),7.,true)
    _text(wall+Vector2(24,-32),"南湖北门",21,INK,1,true)
    _text(_tile(Vector2(-568.,246.)),"花园",17,INK,1,true)
    _text(_tile(Vector2(-617.,160.)),"梅岭路",18,DEEP,1)
    _text(_tile(Vector2(-477.,297.)),"地下通道",17,DEEP,1)
    var mark:=_tile(Vector2(actor.position.x,actor.position.z))
    var ahead:=Vector2.UP.rotated(-actor.yaw)
    draw_circle(mark,13.,PAPER)
    draw_circle(mark,10.,Color("ba4738"))
    draw_colored_polygon(PackedVector2Array([mark+ahead*25.,mark+ahead*7.+ahead.orthogonal()*6.,mark+ahead*7.-ahead.orthogonal()*6.]),Color("ba4738"))
    var n:=Vector2.UP.rotated(float(main.campus.manifest.modes.park.north))
    var compass:=frame+Vector2(48,66)
    draw_line(compass,compass+n*26.,DEEP,2.8,true)
    _text(compass+n*43.,"N",16,DEEP,1)
    var right:=origin+Vector2(852,122)
    _text(right,"08    /    NANHU   SOUTH",17,TEAL)
    _text(right+Vector2(0,63),"北门   →   花园",34,DEEP)
    _text(right+Vector2(0,125),"绕过校门，沿大道向南漫步。",21,INK)
    _text(right+Vector2(0,168),"地面与地下通道双线通行。",21,INK)
    var items:=[["L","晴日   /   夕照   /   夜景"],["F7","V5 光影"],["V","近景"],["R","返回北门"]]
    for i in items.size():
        _key(right+Vector2(21,258.+59.*i),items[i][0],43)
        _text(right+Vector2(69,258.+59.*i),items[i][1],20,INK)
    _text(right+Vector2(0,560),"游戏地图  ·  为游戏设计",17,MUTED)
    _text(right+Vector2(0,596),"© OpenStreetMap contributors  /  ODbL 1.0",16,MUTED)
