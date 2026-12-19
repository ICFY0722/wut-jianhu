extends "res://scripts/guide.gd"
func _locate(pos:Vector3)->String:
    if pos.x>97. and pos.z< -321.:return "工大路"
    if pos.z< -326. and pos.x<41.:return "学海北侧"
    return super._locate(pos)
func _street_label(x:float,z:float,text:String)->void:
    var at:=_xy(x,z)
    var f:=preload("res://addons/wut_nn/Road-SC.otf")
    var w:=f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
    _box(Rect2(at-Vector2(w*.5+6,11),Vector2(w+12.,22.)),Color("33566ef0"),5)
    draw_string(f,at+Vector2(-w*.5,5.8),text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
func _map_page()->void:
    if tab!=1 or not main.campus.nn_active:
        super._map_page()
        return
    var pos:=(size-Vector2(1352,804))*.5
    _box(Rect2(pos+Vector2(0,7),Vector2(1352,805)),Color("081e3436"),24)
    _box(Rect2(pos,Vector2(1352,804)),PAPER,24)
    _title(pos+Vector2(39,52),"校园地图","WHUT OPEN WORLD")
    _button("resume",Rect2(pos+Vector2(1162,28),Vector2(155,47)),"返回","Esc")
    for i in PAGES.size():
        var r:=Rect2(pos+Vector2(261+i*99,28),Vector2(94,47))
        buttons["tab"+str(i)]=r
        var bg:=TEAL if tab==i else (PALE if hover=="tab"+str(i) else Color("eaf0f4"))
        _box(r,bg,10)
        _text(r.get_center(),PAGES[i].replace(" · ","·"),15,PAPER if tab==i else INK,1)
    visible_map=main.campus.manifest.modes.plans[tab]
    var content:=Rect2(pos+Vector2(34,102),Vector2(768,634))
    var extent:=Vector2(visible_map.width,visible_map.height)
    map_scale=minf(content.size.x/extent.x,content.size.y/extent.y)
    map_origin=content.get_center()-extent*map_scale*.5
    var area:=Rect2(map_origin,extent*map_scale)
    _box(content,Color("e3efeb"),11)
    draw_texture_rect(preload("res://addons/wut_nn/north.svg"),area,false)
    _street_label(89.,-410.5,"全季酒店")
    _street_label(133.,-358.,"工大路")
    _street_label(-81.,-331.5,"珞樱路")
    draw_rect(area,Color("92adae"),false,1.)
    var captions:Array
    var residences:Array=[]
    captions=[[-109,-227,"鉴湖足球场"],[-119,-128,"篮球场"],[-129,-76,"网球场"],[94,-69,"雅苑食堂"]]
    residences=[[-33,-72,"北一舍",0],[14,-53,"A1",4],[19,-87,"A2",5],[27,-121,"A3",6],[64,-117,"A4",7],
        [-35,-301,"一舍",8],[-39,-247,"二舍",9],[-35,-201,"三舍",10],[20,-302,"四舍",11],
        [20,-249,"五舍",12],[11,-205,"六舍",13],[67,-356,"七舍",14],[82,-270,"八舍",15]]
    for item in captions:
        _text(_xy(item[0],item[1]),item[2],18 if item[2]!="鉴   湖" else 24,PAPER,1,true)
    for item in residences:
        var spot:=_xy(item[0],item[1])
        var id:="hall"+str(item[3])
        var lit:=hover==id
        var width:=FONT.get_string_size(item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+13.
        var label:=Rect2(spot-Vector2(width*.5,13.),Vector2(width,26.))
        _box(label,TEAL if lit else Color("fff9edeb"),6,Color("b18a69"),1)
        _text(spot,item[2],18,PAPER if lit else Color("663c29"),1)
        buttons[id]=label.grow(4.)
    var north:=content.position+Vector2(37,38)
    draw_circle(north,25.,Color("fffffff1"),true,-1.,true)
    var v:=Vector2.UP.rotated(plan.north)
    var t:=v.orthogonal()
    draw_colored_polygon(PackedVector2Array([north+v*18.,north+t*7.-v*5.,north,north-t*7.-v*5.]),TEAL)
    _text(north+Vector2(0,12),"N",13,INK,1)
    var offsets:=[Vector2(-21,-32),Vector2(30,-31),Vector2(30,18),Vector2(31,26),
                  Vector2(-29,17),Vector2(-31,24),Vector2(31,-19),Vector2(31,26),
                  Vector2(33,24),Vector2(-34,13)]
    for i in STOPS.size():
        if LAYERS[i]!=tab:continue
        var target:Vector3=STOPS[i][2]
        var pin:=_xy(target.x,target.z)
        var head:Vector2=pin+offsets[i]
        var color:=TEAL if hover in ["jump"+str(i),"map"+str(i)] else INK
        draw_line(head,pin,color,3.,true)
        draw_circle(pin,4.,color,true,-1.,true)
        draw_circle(head,18.,PAPER,true,-1.,true)
        draw_circle(head,15.,color,true,-1.,true)
        _text(head,str((i+1)%10),17,PAPER,1)
        buttons["map"+str(i)]=Rect2(head-Vector2(21,21),Vector2(42,42))
    var p:=_xy(actor.position.x,actor.position.z)
    if area.has_point(p):
        var facing:=Vector2(-sin(actor.yaw),-cos(actor.yaw))
        var side:=facing.orthogonal()
        draw_circle(p,14.,PAPER,true,-1.,true)
        draw_circle(p,11.,Color("ed693f"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([p+facing*20.,p+facing*6.+side*7.,p+facing*6.-side*7.]),Color("ed693f"))
        draw_circle(p,4.,PAPER,true,-1.,true)
    if tab!=_active_tab():
        _button("tabhome"+str(_active_tab()),Rect2(content.end-Vector2(151,57),Vector2(141,44)),"回到当前位置")
    var x:=pos.x+839.
    var y:=pos.y+111.
    draw_circle(Vector2(x+7,y+9),7.,Color("ed693f"),true,-1.,true)
    _text(Vector2(x+27,y+9),"当前位置   ·   "+headline,21,INK)
    var help:="点击楼名或地点前往   ·   数字键直达   ·   Tab 换页" if tab!=2 else "点击地点或按数字键前往   ·   Tab 切换地图"
    if tab==3:help="点击入口可前往。沿金色步行道连接南北院。"
    if tab==6:help="点选慧园门牌或场地。网球、排球与羽毛球网需从两侧绕行。"
    if tab==7:help="从体育馆北坡上行，经两侧连廊到游泳馆南坡。室内未开放。"
    if tab==8:help="卓园东侧三处架空连廊可步行穿过。楼门与通道位置为游戏设计。"
    if hover.begins_with("east"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.southeast.landmarks[int(hover.substr(4))].label)
    if hover.begins_with("sport"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.sports.landmarks[int(hover.substr(5))].label)
    if tab==5:help="点击门牌或球场前往。宿舍为室外场景，门位按游戏设计。"
    if hover.begins_with("zy"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.zhiyuan.landmarks[int(hover.substr(2))].label)
    if tab==4:help="点击楼名直达门前。图书馆南北两侧均可登阶。"
    if hover.begins_with("boxue"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.boxue.landmarks[int(hover.substr(5))].label)
    if hover.begins_with("south"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.nanhu_facades[int(hover.substr(5))].label)
    if hover.begins_with("hall"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.houses[int(hover.substr(4))][0])
    _text(Vector2(x,y+51),help,17,TEAL if hover.begins_with("hall") else MUTED)
    for i in STOPS.size():
        var row:=Rect2(x,y+78+i*48.,478.,43.)
        buttons["jump"+str(i)]=row
        var lit:=hover in ["jump"+str(i),"map"+str(i)]
        _box(row,PALE if lit else Color("edf3f6"),9)
        var at:=row.position
        var point:=at+Vector2(28,21.5)
        draw_circle(point,15.,TEAL if lit or LAYERS[i]==tab else MUTED,true,-1.,true)
        _text(point,str((i+1)%10),17,PAPER,1)
        _text(at+Vector2(59,21),STOPS[i][0],19,INK)
        _text(at+Vector2(196,21),STOPS[i][1],17,MUTED)
        _text(at+Vector2(452,21),"→",22,TEAL,1)
    _text(Vector2(x,y+586),"白色虚线内开放探索。通道步行线为游戏艺术复原。",17,MUTED)
    _text(Vector2(x,y+617),"游戏场景含艺术化改编，请勿用于现实导航。",17,MUTED)
    _text(pos+Vector2(34,776),"© OpenStreetMap contributors   ·   ODbL 1.0   ·   openstreetmap.org/copyright",15,MUTED)
    _text(pos+Vector2(1316,776),"M 关闭地图",16,MUTED,2)

