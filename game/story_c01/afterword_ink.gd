extends Control
## New artwork for the optional exhibit: folded correspondence, a spare seat,
## and ink left open for another person. Original vectors, not external art.
const INK := Color("28465a")
const BLUE := Color("47808d")
const PAPER := Color("fff1d0")
const OCHRE := Color("cd8267")
const PAGE := Color("ecce9e")
var variant := "open"

func present(value: String) -> void:
    variant = value
    queue_redraw()

func _line(a: Vector2,b: Vector2,col: Color,width := 1.5) -> void:
    draw_line(a,b,col,width,true)

func _shape(points: Array, paint: Color) -> void:
    draw_colored_polygon(PackedVector2Array(points),paint)

func _draw() -> void:
    draw_set_transform(Vector2.ZERO,0.,size/Vector2(242,188))
    draw_rect(Rect2(0,0,242,188),Color("f4d3a4"))
    draw_rect(Rect2(6,6,230,176),PAPER,false,1.3)
    for i in 19:
        var b := 15.+float(i)*9.53
        _line(Vector2(11,b),Vector2(231,b-2.),Color(INK,.091),.8)
    _shape([Vector2(33,34),Vector2(204,22),Vector2(214,150),Vector2(44,167)],Color(INK,.16))
    _shape([Vector2(27,26),Vector2(194,16),Vector2(204,144),Vector2(36,153)],Color("ffffef"))
    _shape([Vector2(167,20),Vector2(194,16),Vector2(196,38)],Color("e5b585"))
    for i in 10:
        var x := 46.+i*13.3
        _line(Vector2(x,75),Vector2(x+5,117),Color(BLUE,.26),.85)
    _line(Vector2(42,112),Vector2(187,102),BLUE,1.8)
    _line(Vector2(45,124),Vector2(187,114),Color(INK,.52),.85)
    var corner := Rect2(42,32,30,2)
    for i in 3:
        draw_rect(corner,Color(BLUE,.8-.22*i))
        corner.position+=Vector2(0.,5.)
    if variant.begins_with("caption"):
        _line(Vector2(95,67),Vector2(100,103),INK,3.7)
        _line(Vector2(100,95),Vector2(129,93),INK,4.7)
        _line(Vector2(103,95),Vector2(102,110),INK,2.4)
        _line(Vector2(125,94),Vector2(129,106),INK,2.1)
        _shape([Vector2(77,121),Vector2(182,113),Vector2(183,136),Vector2(79,145)], OCHRE if variant=="caption" else PAGE)
        if variant=="caption":
            for i in 8:
                _line(Vector2(91.+i*10,130.-i*.73),Vector2(96.+i*10,129.-i*.73),PAPER,2.1)
    elif variant.begins_with("margin"):
        var train := PackedVector2Array()
        for i in 21:
            var t := i/20.
            train.append(Vector2(50.+t*96.,89.-14.*sin(t*PI)+t*12.))
        draw_polyline(train,BLUE,2.1,true)
        if variant=="margin":
            draw_arc(Vector2(172,94),13.,2.58,4.77,21,OCHRE,2.3,true)
            draw_circle(Vector2(183,81),1.5,Color(OCHRE,.66),true,-1.,true)
        else:
            _line(Vector2(169,95),Vector2(183,82),Color(OCHRE,.34),1.)
    else:
        _line(Vector2(93,55),Vector2(155,49),BLUE,2.2)
        _line(Vector2(93,62),Vector2(143,56),Color(BLUE,.73),1.4)
        _line(Vector2(93,69),Vector2(128,65),Color(BLUE,.48),1.3)
    draw_rect(Rect2(198,138,30,27),OCHRE,false,1.5)
    _line(Vector2(204,143),Vector2(211,143),OCHRE,1.25)
    _line(Vector2(210,143),Vector2(210,160),OCHRE,1.25)
    _line(Vector2(219,144),Vector2(219,160),OCHRE,1.25)
    draw_set_transform(Vector2.ZERO)
