extends Control
## Game wayfinding only: a measured-distance route strip, not a substitute for campus navigation.
const FONT:=preload("res://campus_hub/Hub-Sans.otf")
const BG:=Color(.049,.095,.128,.91)
const PALE:=Color("e5e8dc")
const MINT:=Color("79cec5")
const AMBER:=Color("ffce88")
var anchor:=Vector3.ZERO
var marker_reading:=false
var ticks:=.0
var chart:= PackedVector2Array([Vector2(0,48),Vector2(-10,106),Vector2(-12,277),Vector2(-14,394),Vector2(-7,425),
    Vector2(10,458),Vector2(39,463),Vector2(36,510),Vector2(-6,532),Vector2(-24,556),Vector2(12,624),
    Vector2(14,634),Vector2(-21,651),Vector2(-9,674),Vector2(16,720),Vector2(13,752)])
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    visible=false

func coordinate(v:Vector2,corner:Vector2,f:float)->Vector2:
    return corner+Vector2((v.x+21.)*.52, (v.y-48.)*f)

func node_name(i:int)->String:
    return ["教学主楼","图书馆前广场","理工二桥","天象馆","航海楼"][i]

func _draw()->void:
    var bounds:=get_viewport_rect().size
    var top:=Vector2(bounds.x-314.,99.)
    var panel:=Rect2(top,Vector2(286.,minf(458.,bounds.y-146.)))
    if panel.size.y<260:panel.position.y=32
    if marker_reading:
        var cell:=Rect2(panel.position+Vector2(-34.,61.),Vector2(321.,176.))
        draw_rect(cell,BG)
        var xy:=cell.position+Vector2(21,31)
        draw_string(FONT,xy,"天象馆文化景观石",HORIZONTAL_ALIGNMENT_LEFT,-1,21,AMBER)
        draw_string(FONT,xy+Vector2(0,37),"2022年落成 · 三峡石",HORIZONTAL_ALIGNMENT_LEFT,-1,15,PALE)
        draw_string(FONT,xy+Vector2(0,63),"宽3米，厚0.8米，高1.8米。",HORIZONTAL_ALIGNMENT_LEFT,-1,15,PALE)
        draw_string(FONT,xy+Vector2(0,88),"落点为游戏推定，未复刻全文。",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PALE)
        draw_string(FONT,xy+Vector2(0,118),"E 收起",HORIZONTAL_ALIGNMENT_LEFT,-1,14,MINT)
        return
    draw_rect(panel,BG)
    draw_rect(Rect2(panel.position,Vector2(4.,panel.size.y)),MINT)
    var start:=panel.position+Vector2(35.,88.)
    var f:=(panel.size.y-140.)/704.
    draw_string(FONT,panel.position+Vector2(24.,31.),"余家头 · 海天漫步",HORIZONTAL_ALIGNMENT_LEFT,-1,19,PALE)
    draw_string(FONT,panel.position+Vector2(24.,55.),"步行路线   /   Tab 收起",HORIZONTAL_ALIGNMENT_LEFT,-1,13,MINT)
    var points:=PackedVector2Array()
    for p in chart:points.append(coordinate(p,start,f))
    draw_polyline(points,Color(.7,.82,.75,.66),1.8,true)
    var label_anchors:Array[Vector2]=[points[0],points[5],points[9],points[13],points[15]]
    for i in label_anchors.size():
        var p:=label_anchors[i]
        draw_circle(p,4.,MINT)
        draw_line(p+Vector2(7.,0.),Vector2(start.x+68.,p.y),Color(.53,.67,.66,.59),1.,true)
        draw_string(FONT,Vector2(start.x+78.,p.y+5),node_name(i),HORIZONTAL_ALIGNMENT_LEFT,-1,15,PALE)
    var avatar:=coordinate(Vector2(clampf(anchor.x,-33.,47.),clampf(anchor.z,48.,752.)),start,f)
    draw_circle(avatar,11.+sin(ticks*4.)*1.78,Color(.99,.74,.3,.18))
    draw_circle(avatar,4.9,AMBER)
    draw_string(FONT,panel.position+Vector2(23.,panel.size.y-15.),"示意路线 · 非测绘导航",HORIZONTAL_ALIGNMENT_LEFT,-1,12,PALE)

