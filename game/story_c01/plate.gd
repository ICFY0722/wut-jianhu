extends Control
## A student’s ink-and-wash page, drawn from primitives. This is an imagined
## sketch, not a survey of the facade. Only the story ending changes its marks.
const INK := Color("254963")
const INK_2 := Color("4e7381")
const PAPER := Color("fff8e6")
const GOLD := Color("ffc67c")
const COPPER := Color("c45a49")
var ending := ""
var subject := ""
var day := 1
var revision := ""

func show_sketch(card: Dictionary) -> void:
    ending = card.ending
    subject = card.choice
    day = card.day
    revision = card.phase
    queue_redraw()

func _line(a: Vector2, b: Vector2, c := INK, width := 1.5) -> void:
    draw_line(a, b, c, width, true)

func _figure(at: Vector2, side: float) -> void:
    _line(at, at + Vector2(12, 11), Color(INK_2,.5), 2.5)
    draw_circle(at + Vector2(0,-22), 3.2, INK, true, -1, true)
    _line(at + Vector2(0,-17), at + Vector2(-side,-7), INK, 5.)
    _line(at + Vector2(0,-15), at + Vector2(side*6,-13), INK, 2.)
    _line(at + Vector2(-side,-8), at + Vector2(side*4,0), INK, 2.5)
    _line(at + Vector2(-side,-8), at + Vector2(-side*6,-1), INK, 2.5)

func _chair(x: float) -> void:
    _line(Vector2(x,113), Vector2(x,138), INK, 2.5)
    _line(Vector2(x,128), Vector2(x+12,128), INK, 2.7)
    _line(Vector2(x+11,128), Vector2(x+11,138), INK, 2.)

func _draw() -> void:
    draw_set_transform(Vector2.ZERO,0.,size / Vector2(242,188))
    draw_rect(Rect2(0,0,242,188), PAPER)
    var light := GOLD if subject != "pass" else Color("f8b48d")
    var sky := Color("6ea2ba") if subject != "later" else Color("87aaa8")
    for i in 24:
        draw_rect(Rect2(9,9+i*3,224,3.2), sky.lerp(light, pow(i/23.,.79)))
    draw_circle(Vector2(183,45),22,Color("fff6c9"),true,-1,true)
    for i in 5:
        var p := Vector2(17+i*3, 23+i*3)
        _line(p, p+Vector2(49+i*6,-3),Color(PAPER,.45),1.6)
    _line(Vector2(133,33),Vector2(139,35),INK_2)
    _line(Vector2(139,35),Vector2(147,31),INK_2)
    _line(Vector2(164,49),Vector2(224,46),Color(PAPER,.7),2.)
    draw_rect(Rect2(9,80,224,74),Color("e9cba4"))
    var base := Vector2(15,66)
    draw_colored_polygon(PackedVector2Array([base, Vector2(220,53), Vector2(220,118), Vector2(15,118)]), Color("edd7b3"))
    for row in 3:
        for i in 18:
            var x := 17+i*11
            var y := 69.+row*13.-i*.65
            draw_rect(Rect2(x,y,8,9), INK_2.lerp(INK,float(i)/18.))
            if (i + row*5) % 9 == 0: _line(Vector2(x+1,y+6),Vector2(x+6,y+1),GOLD)
    _line(base, Vector2(225,53),INK,2.)
    _line(Vector2(11,63), Vector2(225,50),PAPER,2.)
    _line(Vector2(14,69), Vector2(222,56),INK_2,1.)
    draw_rect(Rect2(18,102,199,16),INK)
    draw_rect(Rect2(95,102,33,16),light)
    for i in 13:
        var x := 18.+i*16.
        _line(Vector2(x,101),Vector2(x,118),PAPER,2.7)
    _line(Vector2(10,102),Vector2(222,98),PAPER,6.)
    _line(Vector2(10,104),Vector2(224,100),INK,1.5)
    for i in 4:
        _line(Vector2(22-i*3,119+i*4),Vector2(220+i*3,119+i*4), Color(INK_2,.6),.85)
    draw_colored_polygon(PackedVector2Array([Vector2(96,118), Vector2(127,118), Vector2(188,154), Vector2(116,154)]), light)
    if revision == "meet" or revision == "walk":
        for i in 7: _line(Vector2(33+i*13,146), Vector2(42+i*13,144),INK_2,1.)
    elif subject == "help":
        _figure(Vector2(104,134),1)
        _figure(Vector2(116 if ending=="echo" else 133,134),-1)
        if ending=="lag": _line(Vector2(138,134),Vector2(177,149),INK,2.)
    elif ending == "inside":
        _chair(87)
        _chair(112)
    elif ending == "outside":
        for i in 6:
            var p := Vector2(99+i*8,118+i*5)
            _line(p,p+Vector2(4,3),INK,2.5)
            _line(p+Vector2(16,1+sin(i*1.7)*3),p+Vector2(20,4+sin(i*1.7)*3),INK_2,2.5)
    elif subject == "later":
        draw_rect(Rect2(98,102,24,16),PAPER)
        _line(Vector2(101,113),Vector2(119,104),Color(COPPER,.4),1.)
    elif subject == "pass":
        for i in 3:
            draw_arc(Vector2(87,113), 32.+i*6., .25,1.52,19,INK_2,1.35,true)
        if ending=="pause":
            _line(Vector2(138,133),Vector2(177,133),INK,4.)
            for x in [142,174]: _line(Vector2(x,133),Vector2(x,142),INK,2.)
    _line(Vector2(10,161), Vector2(178,161), INK_2, .85)
    _line(Vector2(10,168),Vector2(87,168),INK_2,1.)
    _line(Vector2(12,174),Vector2(66,174),Color(INK_2,.5), .85)
    draw_rect(Rect2(211,159,19,19),COPPER,false,1.8)
    for i in day: _line(Vector2(218+i*5,163),Vector2(218+i*5,174),COPPER,2.)
    draw_set_transform(Vector2.ZERO)

