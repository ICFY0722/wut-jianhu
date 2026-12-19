extends Control
## Same five districts. Each extension has a distinct, directly accessible landmark.
const FONT=preload("res://campus_hub/Hub-Sans.otf")
const MAP=preload("res://campus_hub/map.gd")
const INK=Color("152d39")
const WHITE=Color("fff2d8")
const GOLD=Color("f8cb81")
const FOG=Color("bad1d1")
var cards:Dictionary={}
var overview:Control
var note:Label
var section:Label
var sports_button:Button
var civil_button:Button
var yifu_button:Button
var north_button:Button
var qiushi_button:Button
var westwalk_button:Button
var labs_button:Button
var forum_button:Button
var arch_button:Button
var masthead:Label
var counter:Label
var stack:VBoxContainer
var rail:VBoxContainer
var trails:GridContainer
var chosen:="NN"
var scroller:ScrollContainer
var hover_id:=""
var grid:VBoxContainer
var frame:MarginContainer
var columns:HBoxContainer

func _ready()->void:
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    WutCampusHub.rejected.connect(_rejected)
    _layout()
    resized.connect(_reflow)
    _reflow()
    select(WutCampusHub.last_id)
    call_deferred("_reveal")

func _skins(bg:Color,stroke:Color,radius:int=7)->StyleBoxFlat:
    var style:=StyleBoxFlat.new()
    style.bg_color=bg
    style.set_border_width_all(1)
    style.border_color=stroke
    style.set_corner_radius_all(radius)
    return style

func _label(caption:String,sz:int,tint:Color)->Label:
    var tag:=Label.new()
    tag.text=caption
    tag.add_theme_font_override("font",FONT)
    tag.add_theme_font_size_override("font_size",sz)
    tag.add_theme_color_override("font_color",tint)
    tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return tag

func _quick(caption:String,tip:String,entry_id:String)->Button:
    var b:=Button.new()
    b.text=caption
    b.tooltip_text=tip
    # Keyboard users already have direct shortcuts. Keep Up/Down in the numbered rows.
    b.focus_mode=Control.FOCUS_NONE
    b.custom_minimum_size=Vector2(76 if entry_id in ["MWY","NN7","MEQ","YTW","MEL","ME06","ME07"] else 120,30)
    b.size_flags_horizontal=SIZE_EXPAND_FILL
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.add_theme_font_override("font",WutCampusHub.west_font if entry_id=="YTW" else FONT)
    if entry_id=="MEL":b.add_theme_font_override("font",WutCampusHub.labs_font)
    if entry_id=="ME07":b.add_theme_font_override("font",WutCampusHub.arch_font)
    if entry_id=="ME06":b.add_theme_font_override("font",WutCampusHub.forum_font)
    b.add_theme_font_size_override("font_size",15)
    b.add_theme_color_override("font_color",WHITE)
    b.add_theme_color_override("font_hover_color",GOLD)
    b.add_theme_color_override("font_pressed_color",GOLD)
    b.add_theme_stylebox_override("normal",_skins(Color("2b5057"),Color("86b3a099")))
    b.add_theme_stylebox_override("hover",_skins(Color("345f68"),Color("c2d7bf")))
    b.add_theme_stylebox_override("pressed",_skins(Color("4a6061"),GOLD))
    if entry_id in ["MWY","NN7","MEQ","YTW","MEL","ME06","ME07"]:
        b.disabled=not WutCampusHub.available(entry_id)
        b.mouse_entered.connect(func():
            if not b.disabled and overview:overview.selected=entry_id
        )
        b.mouse_exited.connect(func():
            if overview and overview.selected==entry_id:overview.selected=chosen
        )
    b.pressed.connect(func():
        if entry_id in ["MWY","NN7","MEQ","YTW","MEL","ME06","ME07"]:
            select(entry_id)
            WutCampusHub.visit(entry_id)
        else:
            select("NS")
            WutCampusHub.visit("NS",entry_id=="sports",entry_id=="civil")
    )
    return b

func _layout()->void:
    frame=MarginContainer.new()
    add_child(frame)
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    stack=VBoxContainer.new()
    stack.add_theme_constant_override("separation",14)
    frame.add_child(stack)
    var title:=HBoxContainer.new()
    title.alignment=BoxContainer.ALIGNMENT_BEGIN
    title.add_theme_constant_override("separation",10)
    stack.add_child(title)
    masthead=_label("武理漫游",46,WHITE)
    title.add_child(masthead)
    var space:=Control.new()
    space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    title.add_child(space)
    counter=_label("五片区 · 23 + 2",17,GOLD)
    title.add_child(counter)
    # Keep the four previous shortcuts on one line even at 875 px.
    qiushi_button=_quick("K   求实楼","东院 · 求实楼南庭与双廊","MEQ")
    qiushi_button.custom_minimum_size=Vector2(123,35)
    qiushi_button.size_flags_horizontal=Control.SIZE_SHRINK_END
    qiushi_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    qiushi_button.add_theme_stylebox_override("normal",_skins(Color("4c4740"),Color("c9986b")))
    qiushi_button.add_theme_stylebox_override("hover",_skins(Color("5a4a3c"),Color("f6c889")))
    qiushi_button.add_theme_color_override("font_color",GOLD)
    title.add_child(qiushi_button)
    westwalk_button=_quick("U   浅蓝看台","余家头 · 运动场西线与体能训练中心","YTW")
    westwalk_button.custom_minimum_size=Vector2(123,35)
    westwalk_button.size_flags_horizontal=Control.SIZE_SHRINK_END
    westwalk_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    westwalk_button.add_theme_stylebox_override("normal",_skins(Color("284b60"),Color("75aec5")))
    westwalk_button.add_theme_stylebox_override("hover",_skins(Color("355d73"),Color("bbe6f2")))
    westwalk_button.add_theme_color_override("font_color",Color("bdeaff"))
    title.add_child(westwalk_button)
    labs_button=_quick("T   实验楼","东院 · 综合实验楼、后街、前庭","MEL")
    labs_button.custom_minimum_size=Vector2(112,35)
    labs_button.size_flags_horizontal=Control.SIZE_SHRINK_END
    labs_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    labs_button.add_theme_stylebox_override("normal",_skins(Color("1e5054"),Color("62adae")))
    labs_button.add_theme_stylebox_override("hover",_skins(Color("28696b"),Color("b2ede6")))
    labs_button.add_theme_color_override("font_color",Color("baf5e8"))
    title.add_child(labs_button)
    # V gets the fourth independent header spot, leaving both route rows
    # and their minimum hit targets intact on small windows.
    var forum:Dictionary=WutCampusHub.entry("ME06")
    forum_button=_quick("V   机电楼",forum.title+" / "+forum.subtitle,"ME06")
    forum_button.name="ME06"
    forum_button.custom_minimum_size=Vector2(112,35)
    forum_button.size_flags_horizontal=Control.SIZE_SHRINK_END
    forum_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    forum_button.focus_mode=Control.FOCUS_NONE if forum_button.disabled else Control.FOCUS_ALL
    forum_button.focus_entered.connect(func():select("ME06",false))
    forum_button.add_theme_stylebox_override("normal",_skins(Color("304e47"),Color("83c9af")))
    forum_button.add_theme_stylebox_override("hover",_skins(Color("3b6756"),Color("beefc9")))
    forum_button.add_theme_stylebox_override("focus",_skins(Color("426959"),GOLD))
    forum_button.add_theme_color_override("font_color",Color("d0f6cd"))
    title.add_child(forum_button)
    # E opens the new eastern entrance. C remains a North shortcut on this page.
    var arch:Dictionary=WutCampusHub.entry("ME07")
    arch_button=_quick("E   水泥楼",arch.title+" / "+arch.subtitle,"ME07")
    arch_button.name="ME07"
    arch_button.custom_minimum_size=Vector2(112,35)
    arch_button.size_flags_horizontal=Control.SIZE_SHRINK_END
    arch_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    arch_button.focus_mode=Control.FOCUS_NONE if arch_button.disabled else Control.FOCUS_ALL
    arch_button.focus_entered.connect(func():select("ME07",false))
    arch_button.add_theme_stylebox_override("normal",_skins(Color("534135"),Color("d5a76b")))
    arch_button.add_theme_stylebox_override("hover",_skins(Color("6d4d35"),Color("ffe4b1")))
    arch_button.add_theme_stylebox_override("focus",_skins(Color("705642"),GOLD))
    arch_button.add_theme_color_override("font_color",Color("ffdfa7"))
    title.add_child(arch_button)
    columns=HBoxContainer.new()
    columns.size_flags_vertical=SIZE_EXPAND_FILL
    stack.add_child(columns)
    rail=VBoxContainer.new()
    rail.size_flags_horizontal=SIZE_EXPAND_FILL
    rail.size_flags_stretch_ratio=1.13
    rail.add_theme_constant_override("separation",10)
    columns.add_child(rail)
    var fast:=HBoxContainer.new()
    fast.add_theme_constant_override("separation",6)
    rail.add_child(fast)
    section=_label("1–9、0",15,FOG)
    fast.add_child(section)
    sports_button=_quick("Shift+2  体育馆","南湖南院 · 体育馆北门","sports")
    civil_button=_quick("Ctrl+2  土木中心","南湖南院 · 土木工程教学实验中心","civil")
    fast.add_child(sports_button)
    fast.add_child(civil_button)
    yifu_button=_quick("Y  逸夫楼","西院 · 珞樱路与逸夫楼","MWY")
    fast.add_child(yifu_button)
    north_button=_quick("N  七舍","鉴湖 · 学海七舍与工大路","NN7")
    fast.add_child(north_button)
    scroller=ScrollContainer.new()
    scroller.size_flags_vertical=SIZE_EXPAND_FILL
    scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroller.follow_focus=true
    rail.add_child(scroller)
    grid=VBoxContainer.new()
    grid.size_flags_horizontal=SIZE_EXPAND_FILL
    grid.size_flags_vertical=SIZE_EXPAND_FILL
    grid.add_theme_constant_override("separation",7)
    scroller.add_child(grid)
    trails=GridContainer.new()
    trails.columns=3
    trails.add_theme_constant_override("h_separation",7)
    trails.add_theme_constant_override("v_separation",5)
    rail.add_child(trails)
    for e:Dictionary in WutCampusHub.entries:
        if e.id=="ME06":cards[e.id]=forum_button
        elif e.id=="ME07":cards[e.id]=arch_button
        elif WutCampusHub.ITINERARIES.has(e.id):trails.add_child(_trail_card(e))
        else:grid.add_child(_card(e))
    overview=MAP.new()
    overview.entries=WutCampusHub.entries
    overview.size_flags_horizontal=SIZE_EXPAND_FILL
    overview.size_flags_stretch_ratio=.87
    overview.custom_minimum_size=Vector2(290,205)
    columns.add_child(overview)
    var bottom:=HBoxContainer.new()
    stack.add_child(bottom)
    note=_label("F2 返回 · 南湖两院可步行，其余从菜单切换",14,FOG)
    note.size_flags_horizontal=SIZE_EXPAND_FILL
    bottom.add_child(note)
    bottom.add_child(_label("© OpenStreetMap contributors · ODbL 1.0",13,Color("afc2c6")))

func _reflow()->void:
    var pad:=roundi(clampf(size.x*.042,20.,80.))
    for side in ["left","right"]:frame.add_theme_constant_override("margin_"+side,pad)
    for side in ["top","bottom"]:frame.add_theme_constant_override("margin_"+side,roundi(clampf(size.y*.044,15.,52.)))
    columns.add_theme_constant_override("separation",clampi(pad/2,12,32))
    overview.visible=size.x>=875.
    # Two rows of measured trails stay fixed and accessible above the
    # fold. The original fifteen rows remain inside their scroll container.
    var compact:=size.y>=899. and size.y<1160.
    var narrow:=size.x<1170.
    var slim:=size.x<890.
    arch_button.custom_minimum_size.x=93. if narrow else 112.
    qiushi_button.custom_minimum_size.x=93. if narrow else 123.
    westwalk_button.custom_minimum_size.x=104. if narrow else 123.
    labs_button.custom_minimum_size.x=93. if narrow else 112.
    forum_button.custom_minimum_size.x=93. if narrow else 112.
    if slim:
        for hot:Button in [qiushi_button,westwalk_button,labs_button,forum_button,arch_button]:
            hot.custom_minimum_size.x=104. if hot==westwalk_button else 78.
    counter.add_theme_font_size_override("font_size",15 if slim else 17)
    var prefix:="" if narrow else "WHUT   /   "
    counter.text=prefix+"五片区 · "+str(cards.size())+" + 2"
    masthead.add_theme_font_size_override("font_size",27 if slim else (31 if compact else (38 if narrow else 46)))
    stack.add_theme_constant_override("separation",6 if compact else 14)
    rail.add_theme_constant_override("separation",5 if compact else 10)
    for side in ["top","bottom"]:
        if compact:frame.add_theme_constant_override("margin_"+side,clampi(roundi(8.+(size.y-900.)*.18),7,37))
    grid.add_theme_constant_override("separation",1 if compact else (4 if size.y<1120. else 6))
    for b:Button in grid.get_children():
        var min_row:=41. if compact and size.y<992. else 46.
        b.custom_minimum_size.y=clampf((size.y*.912-(254. if compact else 450.))/float(grid.get_child_count()),min_row,86.)
    queue_redraw()
    call_deferred("_reveal")

func _reveal()->void:
    if cards.has(chosen) and is_instance_valid(scroller) and scroller.is_ancestor_of(cards[chosen]):scroller.ensure_control_visible(cards[chosen])

# Keep the six measured walks accessible at every window height.
# The keyboard is scoped to this menu: M in play still opens the map.
func _trail_card(e:Dictionary)->Button:
    var k:=str(e.id)
    var b:=Button.new()
    b.name=k
    b.custom_minimum_size=Vector2(130,51)
    b.size_flags_horizontal=SIZE_EXPAND_FILL
    b.disabled=not WutCampusHub.available(k)
    b.focus_mode=Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
    b.mouse_default_cursor_shape=Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
    b.tooltip_text=e.title+" / "+e.subtitle
    var accent:=Color(e.accent)
    b.add_theme_font_override("font",WutCampusHub.TRAIL_FONT)
    b.add_theme_stylebox_override("normal",_skins(Color("233d48").lerp(accent,.055),Color(accent,.63)))
    b.add_theme_stylebox_override("hover",_skins(Color("234452").lerp(accent,.23),accent))
    b.add_theme_stylebox_override("pressed",_skins(Color("465159"),GOLD))
    b.add_theme_stylebox_override("focus",_skins(Color(accent,.10),accent))
    b.add_theme_stylebox_override("disabled",_skins(Color("2c3d45"),Color("566668")))
    var col:=VBoxContainer.new()
    b.add_child(col)
    col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    col.alignment=BoxContainer.ALIGNMENT_CENTER
    col.mouse_filter=Control.MOUSE_FILTER_IGNORE
    col.add_theme_constant_override("separation",0)
    var meter:String=e.get("meter",{"NN08":"522 m","NN09":"196 m","ML07":"2.40 km"}.get(k,""))
    var code:=_label("%02d   /   %s    ·    %s"%[int(e.number),e.trigger,meter],13,accent)
    var caption:=_label(e.stamp,17,WHITE if not b.disabled else FOG)
    for line:Label in [code,caption]:
        line.add_theme_font_override("font",WutCampusHub.TRAIL_FONT)
        line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        col.add_child(line)
    b.pressed.connect(func():
        select(k)
        WutCampusHub.visit(k)
    )
    b.focus_entered.connect(func():select(k,false))
    b.mouse_entered.connect(func():
        if not b.disabled and overview:overview.selected=k
    )
    b.mouse_exited.connect(func():
        if overview and overview.selected==k:overview.selected=chosen
    )
    cards[k]=b
    return b

func _card(e:Dictionary)->Button:
    var b:=Button.new()
    var k:=str(e.id)
    b.name=k
    b.custom_minimum_size=Vector2(390,51)
    b.size_flags_vertical=SIZE_EXPAND_FILL
    var enabled:=WutCampusHub.available(k)
    b.disabled=not enabled
    b.focus_mode=Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
    b.tooltip_text=e.title+" / "+e.subtitle
    b.add_theme_stylebox_override("normal",_skins(Color("223f4be5"),Color("61808680")))
    b.add_theme_stylebox_override("hover",_skins(Color("345563"),Color("adc5ba")))
    b.add_theme_stylebox_override("pressed",_skins(Color("4a6061"),GOLD))
    b.add_theme_stylebox_override("focus",_skins(Color("d6963513"),GOLD))
    b.add_theme_stylebox_override("disabled",_skins(Color("2c3d45"),Color("566668")))
    var margin:=MarginContainer.new()
    b.add_child(margin)
    margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left","right"]:margin.add_theme_constant_override("margin_"+side,14)
    var row:=HBoxContainer.new()
    row.mouse_filter=Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation",13)
    margin.add_child(row)
    var number:=_label("%02d"%e.number,17,Color(e.accent))
    number.custom_minimum_size.x=25.
    row.add_child(number)
    var label:=_label(e.title,20,WHITE if enabled else FOG)
    row.add_child(label)
    var desc:=_label(e.subtitle,15,FOG)
    if k=="YTW":
        label.add_theme_font_override("font",WutCampusHub.west_font)
        desc.add_theme_font_override("font",WutCampusHub.west_font)
    if k=="MEL":
        label.add_theme_font_override("font",WutCampusHub.labs_font)
        desc.add_theme_font_override("font",WutCampusHub.labs_font)
    desc.size_flags_horizontal=SIZE_EXPAND_FILL
    desc.clip_text=true
    desc.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(desc)
    row.add_child(_label("→" if enabled else "×",19,GOLD))
    b.pressed.connect(func():
        select(k)
        WutCampusHub.visit(k,k=="NS" and Input.is_key_pressed(KEY_SHIFT))
    )
    b.focus_entered.connect(func():select(k,false))
    b.mouse_entered.connect(func():
        hover_id=k
        if enabled and overview:overview.selected=k
    )
    b.mouse_exited.connect(func():
        if hover_id==k:
            hover_id=""
            if overview:overview.selected=chosen
    )
    cards[k]=b
    return b

func select(id:String,focus:=true)->void:
    if not cards.has(id):return
    chosen=id
    if overview:overview.selected=id
    if focus and not cards[id].disabled:cards[id].grab_focus()
    _reveal.call_deferred()

func _rejected(_id:String,reason:String)->void:
    if is_instance_valid(note):note.text=reason

func _input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo:return
    var k:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if WutCampusHub.busy:return
    if event.meta_pressed or event.alt_pressed:return
    if event.ctrl_pressed:
        if not event.shift_pressed and k in [KEY_2,KEY_KP_2]:
            select("NS")
            WutCampusHub.visit("NS",false,true)
            get_viewport().set_input_as_handled()
        return
    var digit:=-1
    if k>=KEY_0 and k<=KEY_9:digit=k-KEY_0
    elif k>=KEY_KP_0 and k<=KEY_KP_9:digit=k-KEY_KP_0
    var index:=(digit+9)%10
    if k==KEY_Y and not event.shift_pressed:
        select("MWY")
        WutCampusHub.visit("MWY")
    elif k==KEY_N and not event.shift_pressed:
        select("NN7")
        WutCampusHub.visit("NN7")
    elif k==KEY_K and not event.shift_pressed:
        select("MEQ")
        WutCampusHub.visit("MEQ")
    elif k==KEY_U and not event.shift_pressed:
        select("YTW")
        WutCampusHub.visit("YTW")
    elif k==KEY_T and not event.shift_pressed:
        select("MEL")
        WutCampusHub.visit("MEL")
    elif WutCampusHub.ROUTE_KEYS.has(k) and not event.shift_pressed:
        var route_id:String=WutCampusHub.ROUTE_KEYS[k]
        select(route_id)
        WutCampusHub.visit(route_id)
    elif digit>=0 and index<WutCampusHub.entries.size():
        var e:Dictionary=WutCampusHub.entries[index]
        select(e.id)
        WutCampusHub.visit(e.id,e.id=="NS" and event.shift_pressed)
    elif k in [KEY_DOWN,KEY_UP,KEY_LEFT,KEY_RIGHT]:
        var d:=1 if k in [KEY_DOWN,KEY_RIGHT] else -1
        var i:=int(WutCampusHub.entry(chosen).number)-1
        var n:=WutCampusHub.entries.size()
        for attempt in n:
            i=posmod(i+d,n)
            var key:String=WutCampusHub.entries[i].id
            if WutCampusHub.available(key):
                select(key)
                break
    elif k in [KEY_ENTER,KEY_KP_ENTER]:
        WutCampusHub.visit(chosen,chosen=="NS" and event.shift_pressed)
    else:return
    get_viewport().set_input_as_handled()

func _draw()->void:
    draw_rect(Rect2(Vector2.ZERO,size),INK)
    for i in 3:
        var contour:=PackedVector2Array()
        for x in 65:
            var t:=float(x)/64.
            contour.append(Vector2(t*size.x,size.y*(.42+i*.17+.16*sin(4.3*t+i*1.4)+.06*cos(9.*t))))
        contour.append(size)
        contour.append(Vector2(0,size.y))
        draw_colored_polygon(contour,[Color("193847"),Color("1d3b46"),Color("1a3440")][i])
