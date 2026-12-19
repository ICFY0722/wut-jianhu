extends "res://yujiatou_west/guide.gd"
## Localized route map. Use Westwalk's embedded glyphs, never a platform fallback.
const CARD:=["树影里的远景","这里的外墙参考地图轮廓。","现用途未核实，灯与树为美术演绎。","仅供远观，按原路返回。"]
var lane:Dictionary

func note_title(index:int)->String:
    return CARD[0] if index==8 else super.note_title(index)

func _draw()->void:
    var here:=anchor.x< -244. and anchor.z>=284. and anchor.z<=376.
    if reading!=8 and (not here or reading>=0) or lane.is_empty():
        super._draw()
        return
    var screen:=get_viewport_rect().size
    var w:=minf(384.,screen.x-38.)
    var h:=194. if reading==8 else minf(324.,screen.y-84.)
    var top:=Vector2(screen.x-w-24.,minf(58.,(screen.y-h)*.5))
    draw_rect(Rect2(top,Vector2(w,h)),INK)
    draw_rect(Rect2(top,Vector2(3.,h)),AMBER if reading==8 else TEAL)
    if reading==8:
        say(top+Vector2(21.,37.),CARD[0],21,AMBER)
        for i in range(1,4):say(top+Vector2(21.,51.+i*27.),CARD[i],16,NOTE)
        say(top+Vector2(21.,172.),"E  收起",14,TEAL)
        return
    say(top+Vector2(20.,33.),"余家头   /   交通四路西侧",19,NOTE)
    say(top+Vector2(20.,55.),"Tab  收起    ·    仅供游戏寻路",13,TEAL)
    zoom=minf((w-62.)/153.,(h-122.)/99.)
    base=top+Vector2(26.+388.*zoom,75.-282.*zoom)
    var lane_polygon:=points(lane.floor_xz)
    lane_polygon.resize(lane_polygon.size()-1)
    draw_colored_polygon(lane_polygon,Color("2f686c"))
    var trunk:=points(lane.spine)
    draw_polyline(trunk,TEAL,2.9,true)
    var branch:=PackedVector2Array()
    for pt:Array in west.roads[2]:
        if pt[1]>281. and pt[1]<376.:branch.append(xy(pt[0],pt[1]))
    branch.insert(0,xy(-256.2,375.))
    draw_polyline(branch,Color("74919d"),2.,true)
    for p:Vector2 in trunk:draw_circle(p,3.1,AMBER)
    var edge:=trunk[trunk.size()-1]
    draw_line(edge,edge+Vector2(-20.,-10.),AMBER,1.2,true)
    say(edge+Vector2(-59.,-15.),"外墙远景",14,NOTE)
    say(trunk[1]+Vector2(17.,-14.),"林荫步道",14,NOTE)
    say(trunk[0]+Vector2(-44.,27.),"交通四路",14,NOTE)
    var me:=xy(anchor.x,anchor.z)
    draw_circle(me,7.2+sin(elapsed*2.7)*1.3,INK)
    draw_circle(me,4.5,Color("fbd598"))
    draw_circle(me,2.,Color("fdf0d5"))
    say(top+Vector2(20.,h-18.),"© OpenStreetMap contributors  ·  ODbL",12,DIM)
