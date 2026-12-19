extends Control
## A native, focusable dialogue sheet. Directional keys or number keys choose
## responses. The lower edge leaves space for WHUT's map attribution.
signal reply(index: int)
signal dismiss
signal approach
const FONT := preload("res://story_c01/Evening-SC.otf")
const Plate := preload("res://story_c01/plate.gd")
const Leaf := preload("res://story_c01/afterword_ink.gd")
const LEAF_FONT := preload("res://story_c01/Afterword-SC.otf")
const INK := Color("142d44")
const SEA := Color("195663")
const MINT := Color("aedbda")
const PAPER := Color("fffaeb")
const GOLD := Color("ffd68c")
var card: Dictionary = {}
var selected := 0
var panel := Panel.new()
var stamp := Plate.new()
var insert := Leaf.new()
var insert_kind := ""
var face: Font = FONT
var edition_font: FontVariation
var speaker := Label.new()
var line := Label.new()
var small := Label.new()
var closer := Button.new()
var cue := Button.new()
var actions: Array[Button] = []
var buttons_count := 0
var cue_active := false
var changed := false
var visible_story := false

func _box(color: Color, radius: int, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = color
    box.corner_detail = 8
    box.set_corner_radius_all(radius)
    box.border_color = edge
    box.set_border_width_all(width)
    for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: box.set_content_margin(side,0)
    return box

func _ink(label: Label, color: Color) -> void:
    label.add_theme_font_override("font",FONT)
    label.add_theme_color_override("font_color",color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.clip_text = true
    panel.add_child(label)

func _button(b: Button) -> void:
    b.add_theme_font_override("font",FONT)
    b.focus_mode = Control.FOCUS_ALL
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.clip_text = true
    b.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,12,GOLD,2))
    b.add_theme_stylebox_override("hover",_box(PAPER,12))
    b.add_theme_stylebox_override("pressed",_box(GOLD,12))
    b.add_theme_stylebox_override("normal",_box(SEA,12,Color(MINT,.38),1))
    b.add_theme_color_override("font_color",PAPER)
    b.add_theme_color_override("font_focus_color",PAPER)
    b.add_theme_color_override("font_hover_color",INK)
    b.add_theme_color_override("font_pressed_color",INK)
    b.add_theme_color_override("font_hover_pressed_color",INK)

func _ready() -> void:
    name = "EveningPage"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(panel)
    var sheet := _box(Color(INK,.974),19,Color(MINT,.56),1)
    sheet.shadow_color = Color("0a1a3260")
    sheet.shadow_size = 12
    sheet.shadow_offset = Vector2(0,5)
    panel.add_theme_stylebox_override("panel",sheet)
    panel.visible = false
    panel.add_child(stamp)
    stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(insert)
    insert.mouse_filter = Control.MOUSE_FILTER_IGNORE
    insert.hide()
    _ink(speaker,GOLD)
    _ink(line,PAPER)
    _ink(small,MINT)
    _button(closer)
    closer.text = "收起"
    closer.accessibility_name = "收起对话，不作新选择"
    closer.pressed.connect(func(): dismiss.emit())
    panel.add_child(closer)
    for i in 3:
        var b := Button.new()
        _button(b)
        b.pressed.connect(_select.bind(i))
        b.focus_entered.connect(_remember.bind(i))
        panel.add_child(b)
        actions.append(b)
    add_child(cue)
    _button(cue)
    cue.focus_mode = Control.FOCUS_NONE
    cue.add_theme_stylebox_override("normal",_box(Color(INK,.95),23,Color(GOLD,.75),1))
    cue.add_theme_stylebox_override("disabled",_box(Color(INK,.89),23,Color(MINT,.5),1))
    cue.add_theme_color_override("font_disabled_color",PAPER)
    cue.visible = false
    cue.pressed.connect(func(): approach.emit())
    resized.connect(_arrange)
    _arrange()

func _select(idx: int) -> void:
    if visible_story and idx >= 0 and idx < buttons_count: reply.emit(idx)

func _remember(idx: int) -> void:
    selected = idx

func _focus(idx: int) -> void:
    if visible_story and idx < buttons_count: actions[idx].grab_focus()

func move_selection(step: int) -> void:
    _focus(posmod(selected+step,buttons_count))

func _face_for(appendix: bool) -> void:
    var use: Font = FONT
    if appendix:
        if not edition_font:
            edition_font = FontVariation.new()
            edition_font.base_font = LEAF_FONT
            edition_font.fallbacks = [FONT]
        use = edition_font
    if face == use: return
    face = use
    for node in [speaker,line,small,closer,cue]+actions:
        node.add_theme_font_override("font",face)

func set_cue(value: String, active: bool, appendix := false) -> void:
    if not visible_story: _face_for(appendix)
    if cue.text == value and cue_active == active and cue.visible == (not value.is_empty() and not visible_story): return
    cue_active = active
    cue.text = value
    cue.accessibility_name = value
    cue.disabled = not active
    cue.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
    cue.visible = not value.is_empty() and not visible_story
    _cue_layout()

func _cue_layout() -> void:
    var font_size := 20 if size.x > 720 else 16
    while font_size > 12 and _text_w(cue.text,font_size) > size.x - 40.: font_size -= 1
    cue.add_theme_font_size_override("font_size",font_size)
    var w := minf(size.x - 12.,_text_w(cue.text,font_size)+54.)
    cue.position = Vector2(roundf((size.x-w)*.5),roundf(size.y-(176. if size.y >= 570. else 110.)))
    cue.size = Vector2(w,48.)

func open(value: Dictionary) -> void:
    visible_story = true
    card = value
    panel.show()
    cue.hide()
    insert_kind = str(card.get("appendix_stamp",""))
    _face_for(not insert_kind.is_empty())
    if not insert_kind.is_empty(): insert.present(insert_kind)
    stamp.show_sketch(card)
    selected = 0
    speaker.text = card.title
    line.accessibility_name = card.body
    buttons_count = card.buttons.size()
    for i in actions.size():
        actions[i].visible = i < buttons_count
        if i < buttons_count:
            actions[i].text = str(i+1)+"   "+str(card.buttons[i])
            actions[i].accessibility_name = card.buttons[i]
    _arrange()
    _focus(0)

func close() -> void:
    visible_story = false
    panel.hide()
    set_cue("",false)

func _text_w(t: String, px: int) -> float:
    return face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func _wrap(t: String, px: int, width: float) -> String:
    var rows := PackedStringArray()
    var row := ""
    for i in t.length():
        var token := t[i]
        if i+1 < t.length() and "，。？、！…）】」》：".contains(t[i+1]): token += t[i+1]
        if not row.is_empty() and _text_w(row+token,px) > width:
            # Prefer an existing sentence end over splitting a two-character word.
            var cut := row.length()
            for j in range(row.length()-1,roundi(row.length()*.58),-1):
                if "。！？".contains(row[j]):
                    cut = j+1
                    break
            rows.append(row.left(cut))
            row = row.substr(cut)
        row += t[i]
    rows.append(row)
    return "\n".join(rows)

func _place(node: Control, x: float, y: float, w: float, h: float, px: int) -> void:
    node.add_theme_font_size_override("font_size",px)
    node.position = Vector2(roundf(x),roundf(y))
    node.size = Vector2(floorf(w),floorf(h))

func _arrange() -> void:
    if not is_node_ready() or size.x < 1.: return
    _cue_layout()
    if not visible_story: return
    var rich := size.x >= 940. and size.y >= 510.
    var vertical := size.x < 604. and size.y >= 456.
    var gap := 11 if rich else 6
    var margin := 24 if rich else 13
    var w := minf(1040.,size.x-(52. if rich else 14.))
    var off := 278 if rich else margin
    var inner := w - off - margin
    var btn_h := 53 if rich else 45
    var btn_area := buttons_count*(btn_h+gap)-gap if vertical else btn_h
    var btn_w := inner if vertical else (inner-(buttons_count-1)*gap)/buttons_count
    var line_px := 24 if rich else (19 if inner > 430. else 16)
    var max_body := 106. if rich else minf(136.,size.y-btn_area-114.)
    var wrapped := ""
    var line_h := 0.
    while line_px >= 12:
        wrapped = _wrap(card.body,line_px,inner-3.)
        line_h = face.get_multiline_string_size(wrapped,HORIZONTAL_ALIGNMENT_LEFT,-1,line_px).y + 8.
        if line_h <= max_body or line_px == 12: break
        line_px -= 1
    var top := 64 if rich else 55
    var h := maxf(238. if rich else 160.,top + line_h + gap + btn_area + margin)
    panel.position = Vector2(roundf((size.x-w)*.5),roundf(size.y-h-(50. if rich else 34.)))
    panel.size = Vector2(w,h)
    stamp.visible = rich and insert_kind.is_empty()
    insert.visible = rich and not insert_kind.is_empty()
    if rich:
        var art: Control = stamp if insert_kind.is_empty() else insert
        art.position = Vector2(23.,roundf((h-182.)*.5))
        art.size = Vector2(230.,182.)
    _place(speaker,off,9,78 if rich else 48,41,26 if rich else 20)
    var info := "第"+str(card.day)+"天 · 夕照   /   "+str(card.feeling)
    var close_w := 93 if rich else 59
    var sw := 84 if rich else 49
    var space := inner - sw - close_w - gap
    var size_px := 18 if rich else 14
    if _text_w(info+"   /   "+str(card.label),size_px) <= space: info += "   /   "+str(card.label)
    elif not insert_kind.is_empty(): info = "第"+str(card.day)+"天 · "+str(card.feeling)
    elif not str(card.ending).is_empty(): info = "第2天 · "+str(card.label)
    if _text_w(info,size_px) > space: size_px = 12
    small.text = info
    _place(small,off+sw,9,space,41,size_px)
    closer.text = "Esc  收起" if rich else "收起"
    _place(closer,w-close_w-margin,7,close_w,42,16)
    line.text = wrapped
    _place(line,off,top-2,inner,line_h,line_px)
    for i in buttons_count:
        var ax := off + (0. if vertical else i*(btn_w+gap))
        var ay: float = h-margin-btn_area+(i*(btn_h+gap) if vertical else 0.)
        var px := 20 if rich else 16
        while px>11 and _text_w(actions[i].text,px)>btn_w-8.: px -= 1
        _place(actions[i],ax,ay,btn_w,btn_h,px)

