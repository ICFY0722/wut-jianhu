extends "res://scripts/guide.gd"
const RIDGE:=9
var shape_xz:=PackedVector2Array()
var crest_xz:=PackedVector2Array()
var water_xz:=PackedVector2Array()
var streets_xz:Dictionary={}
var meiling:Dictionary={}
var chart_origin:=Vector2.ZERO
const PLAN_SCALE:=1.93

func _ring(pts:Array)->PackedVector2Array:
    var result:=PackedVector2Array()
    for pt in pts:result.append(Vector2(pt[0],pt[1]))
    if result.size()>1 and result[0]==result[-1]:result.resize(result.size()-1)
    return result

func setup(scene:Node)->void:
    super.setup(scene)
    if not main.campus.applied:return
    meiling=main.campus.study
    shape_xz=_ring(meiling.extension)
    crest_xz=_ring(meiling.ridge_ring)
    water_xz=_ring(meiling.shore)
    for k in meiling.chart:streets_xz[k]=_ring(meiling.chart[k])

func _new_zone(pos:Vector3)->bool:
    return not meiling.is_empty() and ((pos.x> -975. and pos.x< -648. and pos.z<143. and pos.z> -102.) or (pos.x> -926. and pos.x< -897. and pos.z>=135. and pos.z<197.))

func _active_tab()->int:
    if _new_zone(actor.position):return RIDGE
    return super._active_tab()

func _locate(pos:Vector3)->String:
    if _new_zone(pos):
        if pos.z>133. and pos.x< -898.:return "龙韵湖"
        if Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),crest_xz):return "梅岭"
        if pos.z>120.:return "梅岭路"
        return "梅岭北侧" if pos.z<0. else "梅岭"
    return super._locate(pos)

func activate(action:String)->void:
    if action=="home" and _new_zone(actor.position) and not capturing:
        travel(main.campus._v(meiling.entry),-.14,-.032)
        return
    super.activate(action)

func _spot(at:Vector2)->Vector2:
    return chart_origin+(at+Vector2(1016.,108.))*PLAN_SCALE

func _path(pts:PackedVector2Array)->PackedVector2Array:
    var out:=PackedVector2Array()
    for q in pts:out.append(_spot(q))
    return out

func _map_page()->void:
    if tab!=RIDGE or meiling.is_empty():
        super._map_page()
        return
    var pos:=(size-Vector2(1352,804))*.5
    _box(Rect2(pos+Vector2(0,7),Vector2(1352,805)),Color("081e3436"),24)
    _box(Rect2(pos,Vector2(1352,804)),PAPER,24)
    _title(pos+Vector2(41,52),"南湖南院","WHUT   /   MEILING")
    _button("tab4",Rect2(pos+Vector2(793,28),Vector2(158,47)),"南湖 · 博学")
    _button("tab2",Rect2(pos+Vector2(963,28),Vector2(158,47)),"南湖 · 大创园")
    _button("resume",Rect2(pos+Vector2(1140,28),Vector2(171,47)),"返回","Esc")
    chart_origin=pos+Vector2(38,95)
    _box(Rect2(chart_origin,Vector2(780,685)),Color("ebefe3"),17)
    draw_colored_polygon(_path(shape_xz),Color("d7e5cd"))
    if water_xz.size()>2:draw_colored_polygon(_path(water_xz),Color("9ed4e2"))
    draw_colored_polygon(_path(crest_xz),Color("b4cda9"))
    for key in streets_xz:
        var way:=_path(streets_xz[key])
        var trail:bool=key.begins_with("240452")
        draw_polyline(way,Color("8e9c87") if trail else Color("b4afa1"),5.8 if trail else 12.,true)
        draw_polyline(way,PAPER if trail else Color("fff6d8"),3.9 if trail else 9.6,true)
    _text(_spot(Vector2(-829.,44.)),"梅岭",24,INK,1,true)
    _text(_spot(Vector2(-816.,169.)),"龙韵湖",24,INK,1,true)
    _text(_spot(Vector2(-946.,127.)),"梅岭路",17,DEEP,1)
    var mark:=_spot(Vector2(actor.position.x,actor.position.z))
    var ahead:=Vector2.UP.rotated(-actor.yaw)
    draw_circle(mark,13.,PAPER)
    draw_circle(mark,10.,Color("c95741"))
    draw_colored_polygon(PackedVector2Array([mark+ahead*25.,mark+ahead*7.+ahead.orthogonal()*6.,mark+ahead*7.-ahead.orthogonal()*6.]),Color("c95741"))
    var n:=Vector2.UP.rotated(float(main.campus.manifest.modes.park.north))
    var compass:=chart_origin+Vector2(48,66)
    draw_line(compass,compass+n*26.,DEEP,2.8,true)
    _text(compass+n*43.,"N",16,DEEP,1)
    var right:=pos+Vector2(852,122)
    _text(right,"01    /    NANHU   SOUTH",17,TEAL)
    _text(right+Vector2(0,63),"龙韵湖   →   梅岭",34,DEEP)
    _text(right+Vector2(0,125),"沿梅岭路向北，步行至林间花道。",21,INK)
    _text(right+Vector2(0,168),"沿山路与湖畔看日落。",21,INK)
    var items:=[["L","晴日   /   日落   /   夜景"],["F7","V5 光影"],["V","近景"],["R","返回湖畔"]]
    for i in items.size():
        var left:=right+Vector2(0,258.+59.*i)
        _key(left+Vector2(21,0),items[i][0],43)
        _text(left+Vector2(69,0),items[i][1],20,INK)
    _text(right+Vector2(0,560),"游戏地图  ·  为游戏设计",17,MUTED)
    _text(right+Vector2(0,596),"© OpenStreetMap contributors  /  ODbL 1.0",16,MUTED)
