extends "res://yujiatou_north/guide.gd"
## In the west, show only the public loop. No residential numbering or interior guidance.
const WEST_FONT:=preload("res://yujiatou_west/Westwalk.otf")
const WEST_NOTES:=[
    ["体能训练中心","学校报道提到中远航海体能训练中心。","这里参考球场远景的浅墙和拱窗，","门前的圆孔、顶棚与进深是演绎。"],
    ["看台上的风","两届社团游园会的照片里，","浅蓝看台、红色跑道和条纹草坪同框。","台阶和跑道的尺寸按游戏步幅调整。"],
    ["树影里的回廊","地图记录这里为老年活动中心。","沿用原来的凹形庭院，木架和灯为","美术演绎。旧称未核实现时用途。"],
    ["大学生活动中心","活动中心的名字有学校活动记录。","地图里还有一块小绿地与楼体重叠。","游戏把它留作内院，不开放入内。"]]
var west:Dictionary

func note_title(index:int)->String:
    return ESSAYS[index][0] if index<4 else WEST_NOTES[index-4][0]

func say(loc:Vector2,s:String,sz:int,c:Color)->void:
    draw_string(WEST_FONT,loc,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw()->void:
    if reading>=0 and reading<4 or reading<0 and (anchor.x> -93. or anchor.z<5. or anchor.z>553.):
        super._draw()
        return
    var size0:=get_viewport_rect().size
    var h:=minf(548.,size0.y-127.)
    var w:=minf(361.,size0.x-42.)
    var top:=Vector2(size0.x-w-28.,61.)
    if h<325.:top.y=13.;h=size0.y-26.
    if reading>=4:
        var card:Array=WEST_NOTES[reading-4]
        draw_rect(Rect2(top,Vector2(w,193)),INK)
        draw_rect(Rect2(top,Vector2(3.,193)),AMBER)
        say(top+Vector2(21.,37.),card[0],22,AMBER)
        for j in range(1,4):say(top+Vector2(21.,53.+j*27),card[j],16,NOTE)
        say(top+Vector2(21.,171.),"E  收起",14,TEAL)
        return
    draw_rect(Rect2(top,Vector2(w,h)),INK)
    draw_rect(Rect2(top,Vector2(3.,h)),TEAL)
    say(top+Vector2(20.,32.),"余家头   /   运动场西线",19,NOTE)
    say(top+Vector2(20.,55.),"Tab  收起    ·    仅供游戏寻路",13,TEAL)
    zoom=minf((h-115.)/560.,(w-143.)/188.)
    base=top+Vector2(25.+268.*zoom,76.)
    var tr:=points(west.track_edge)
    draw_colored_polygon(tr,Color("91574d"))
    draw_colored_polygon(points(west.pitch),Color("60896d"))
    draw_colored_polygon(points(west.bleacher_plan),Color("8db7cc"))
    for road:Array in west.roads:draw_polyline(points(road),Color("7cb4b6"),2.2,true)
    for path:Array in west.paths:draw_polyline(points(path),Color("719092"),1.12,true)
    for list0:Array in west.halls.values():
        for i in list0.size():
            var pp:=points(list0[i])
            if pp.size()>=4:pp.resize(pp.size()-1)
            draw_colored_polygon(pp,Color("b8b3a8") if i==0 else Color("638f70"))
    var items:=[
        [-204.,76.,"体能训练中心",.134],
        [-113.,96.,"至主楼",.215],[-238.,217.,"浅蓝看台",.344],
        [-180.,235.,"运动场",.431],[-231.,389.,"回廊",.627],
        [-113.,477.,"至图书馆",.758],[-210.,516.,"大学生活动中心",.91]]
    for rec:Array in items:
        var p:=xy(rec[0],rec[1])
        var q:=top+Vector2(w-133.,74.+(h-118.)*float(rec[3]))
        draw_line(p,q+Vector2(-7.,-4.),Color(.98,.83,.61,.71),1.,true)
        draw_circle(p,3.01,AMBER)
        say(q,rec[2],14,NOTE)
    var me:=xy(anchor.x,anchor.z)
    draw_circle(me,6.4+sin(elapsed*3.)*1.36,INK)
    draw_circle(me,4.,TEAL)
    say(top+Vector2(19.,h-19.),"© OpenStreetMap contributors  ·  ODbL",12,DIM)
