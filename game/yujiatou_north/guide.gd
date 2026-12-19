extends Control
## Local route drawing; it uses the same transformed water polygons as collisions.
const FONT:=preload("res://yujiatou_north/waterline.otf")
const TEAL:=Color("8ae5db")
const INK:=Color(.032,.067,.112,.944)
const NOTE:=Color("f2e4c8")
const AMBER:=Color("ffd687")
const DIM:=Color("a1b5c0")
var elapsed:=0.
var anchor:=Vector3.ZERO
var atlas:Dictionary
var zoom:=1.
var base:=Vector2.ZERO
var south:=false
var reading:=-1
const ESSAYS:=[
    ["水运湖", "校史把这里写作校园东北的旧池塘。", "夏荷取自校方记录，岸边的木台和", "步道是为本作演绎的景观。"],
    ["港迪路", "蓝牌上写的确实是 GUIDE ROAD。", "路名和牌面见二〇二四年揭牌照。", "牌杆位置按图上交叉路口推定。"],
    ["露天试验水池", "校方资料给出的尺度为 80 × 60 米。", "这里沿用地图轮廓，后排白楼和", "高树参考了试验场旧照。"],
    ["天象馆文化景观石", "二〇二二年落成，取材三峡石。", "宽三米，厚约零点八米，高一点八米。", "落点为游戏推定，未复刻全文。"]]
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    hide()

func xy(x:float,z:float)->Vector2:
    return base+Vector2(x,z)*zoom
func points(coords:Array)->PackedVector2Array:
    var ps:=PackedVector2Array()
    for p:Array in coords:ps.append(xy(p[0],p[1]))
    return ps
func label(pos:Vector2,s:String,sz:int,color:Color)->void:
    draw_string(FONT,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)
func mark(x:float,z:float,s:String,dx:float,dz:float)->void:
    var p:=xy(x,z)
    var text_width:=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
    var anchor_text:=p+Vector2(dx,dz)
    if dx<0:anchor_text.x-=text_width
    draw_circle(p,3.8,AMBER)
    draw_line(p,anchor_text+Vector2(text_width+4. if dx<0 else -4.,-4.),Color(1.,.87,.64,.62),1.,true)
    draw_rect(Rect2(anchor_text-Vector2(3,14),Vector2(text_width+6.,18.)),Color(.036,.083,.122,.89))
    label(anchor_text,s,14,NOTE)
func _draw()->void:
    var view:=get_viewport_rect().size
    var h:=minf(536.,view.y-136.)
    var w:=minf(364.,view.x-48.)
    var top:=Vector2(view.x-w-29.,62.)
    if h<270.:top.y=14.;h=view.y-34.
    var p:=top+Vector2(20,0)
    if reading>=0:
        var s:Array=ESSAYS[reading]
        draw_rect(Rect2(top,Vector2(w,192)),INK)
        draw_rect(Rect2(top,Vector2(3.,192)),TEAL)
        label(p+Vector2(0,35),s[0],22,AMBER)
        for i in range(1,4):label(p+Vector2(0,49+i*27),s[i],16,NOTE)
        label(p+Vector2(0,168),"E   收起",14,TEAL)
        return
    draw_rect(Rect2(top,Vector2(w,h)),INK)
    draw_rect(Rect2(top,Vector2(3.,h)),TEAL)
    label(p+Vector2(0,32),"余家头   /   "+("海天南线" if south else "湖岸与船池"),19,NOTE)
    label(p+Vector2(0,54),"Tab  收起     ·     仅供游戏寻路",13,TEAL)
    if not south:
        zoom=minf((h-128.)/692.,(w-91.)/472.)
        base=top+Vector2(56.,83.)+Vector2(112,287)*zoom
        var box:=Rect2(top+Vector2(9.,64.),Vector2(w-18.,h-113.))
        draw_set_transform(Vector2.ZERO)
        for poly:Array in atlas.water_rings.values():
            var hull:=points(poly)
            hull.resize(hull.size()-1)
            draw_colored_polygon(hull,Color(.19,.51,.61,.88))
        for trace:Array in atlas.traces:
            var line_points:=PackedVector2Array()
            for record:Array in trace:
                if record[0]< -115. or record[1]>407.:continue
                line_points.append(xy(record[0],record[1]))
            if line_points.size()>1:draw_polyline(line_points,Color(.73,.82,.82,.57),1.45,true)
        for trace:Array in atlas.artist_paths.values():
            draw_polyline(points(trace),Color(.52,.9,.79,.61),1.18,true)
        draw_rect(Rect2(xy(168.9,222.2),Vector2(155.7,19.9)*zoom),Color(.9,.748,.554,.47))
        mark(112.,-185.,"水运湖",-28.,-21.)
        mark(.0,0.,"教学主楼",12.,-1.)
        mark(85.,216.,"港迪路",-10.,-20.)
        mark(279.,279.,"船池",-20.,17.)
        mark(222.,334.,"海虹",15.,24.)
        label(Vector2(p.x,p.y+h-15.),"沿交通二路向南  ·  图书馆与天象馆",13,DIM)
    else:
        zoom=(h-145.)/504.
        base=top+Vector2(w*.4,74.-339.*zoom)
        draw_polyline(points([[-12,342],[-15,394],[-7,426],[10,458],[39,461],[36,510],[-6,532],[-24,556],[12,624],[14,634],[-21,651],[-9,674],[16,720],[13,753]]),TEAL,2.,true)
        mark(10.,458.,"图书馆前广场",27.,4.)
        mark(-5.,588.,"理工二桥",25.,0.)
        mark(9.,686.,"天象馆",20.,3.)
        mark(12.,753.,"航海楼",19.,7.)
        label(Vector2(p.x,p.y+h-15.),"沿交通二路向北  ·  主楼与水运湖",13,DIM)
    var pin:=xy(anchor.x,anchor.z)
    pin.x=clampf(pin.x,top.x+13.,top.x+w-13.)
    pin.y=clampf(pin.y,top.y+67.,top.y+h-46.)
    draw_circle(pin,9.4+1.3*sin(elapsed*4.),Color(.99,.74,.35,.25))
    draw_circle(pin,4.3,Color("fff8e4"))
    draw_circle(pin,2.7,Color("d28148"))
