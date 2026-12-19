extends SceneTree
## Audit Control geometry, text coverage, paths and keyboard focus. No rendered pixels.
var errors:=0
var passes:=0
func _initialize()->void:call_deferred("run")
func check(flag:bool,note:String)->void:
    if flag:passes+=1
    else:errors+=1
    print(("PASS " if flag else "FAIL ")+note)
func ticks(n:int=4)->void:
    for i in n:await process_frame
func run()->void:
    for size in [Vector2i(1600,900),Vector2i(1280,720),Vector2i(1100,620),Vector2i(900,540),Vector2i(800,460),Vector2i(2560,1440),Vector2i(875,480),Vector2i(1024,576),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(3440,1440),Vector2i(1080,1920),Vector2i(1440,900),Vector2i(876,970),Vector2i(927,960),Vector2i(1920,540),Vector2i(980,990),Vector2i(1280,969),Vector2i(1280,989),Vector2i(1140,1000),Vector2i(990,899),Vector2i(989,900),Vector2i(800,900),Vector2i(875,900),Vector2i(1024,1039),Vector2i(1024,1040),Vector2i(3840,2160),Vector2i(875,540),Vector2i(1600,899),Vector2i(1600,1079),Vector2i(875,1080),Vector2i(875,650),Vector2i(1280,1080),Vector2i(800,1080),Vector2i(1024,900),Vector2i(1600,1200),Vector2i(1920,1081),Vector2i(1920,1090),Vector2i(1920,1119),Vector2i(1920,1120),Vector2i(1600,935),Vector2i(875,951),Vector2i(900,991),Vector2i(900,992),Vector2i(900,1159),Vector2i(900,1160),Vector2i(2560,1180),Vector2i(1920,1200)]:
        var view:=SubViewport.new()
        view.size=size
        root.add_child(view)
        var menu=load("res://campus_hub/hub.tscn").instantiate()
        view.add_child(menu)
        await ticks(7)
        var map:Rect2=menu.overview.get_global_rect()
        var b:Rect2=menu.cards.NN.get_global_rect()
        var extent:Rect2=menu.scroller.get_global_rect()
        var label:=str(size)
        var constrained:bool=size.x<875
        var layout_ok:bool=not menu.overview.visible if constrained else (menu.overview.visible and map.size.x>279. and map.size.y>198. and b.end.x+9.<map.position.x and map.end.x<float(size.x)-10.)
        check(layout_ok and b.size.x>=390.,label+" layout "+str(b)+" map="+str(map))
        check(menu.frame.size.x<=size.x+1 and menu.frame.size.y<=size.y+1 and extent.position.y>0. and extent.end.y<size.y,label+" no window overflow")
        check(menu.overview.outline_fallback==0 and menu.overview.shapes.size()==23,label+" all local area polygons triangulate")
        var prior:=0.
        var stable:=true
        var glyphs:=true
        var readable:=true
        for k in menu.cards:
            if k in ["NN08","NN09","ML07","MW04","NG08","YT05","ME06","ME07"]:continue
            var card:Button=menu.cards[k]
            var grid_rect:=card.get_rect()
            stable=stable and prior<=grid_rect.position.y and grid_rect.size.y>=(41. if size.y>=899 and size.y<992 else 45.)
            prior=grid_rect.end.y
            menu.select(k)
            await ticks(4)
            var r:=card.get_global_rect()
            check(r.position.y>=extent.position.y-1 and r.end.y<=extent.end.y+1 and menu.overview.selected==k and card.has_focus(),label+" fully revealed on focus: "+k)
            var row=card.get_child(0).get_child(0)
            for item:Label in row.get_children():
                var item_font:=item.get_theme_font("font")
                for ch in item.text:
                    glyphs=glyphs and item_font.has_char(ch.unicode_at(0))
                var min_size:Vector2=item_font.get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.get_theme_font_size("font_size"))
                readable=readable and item.size.y<=r.size.y and (item.size.x+2.>=min_size.x or (size.x<1100 and item.clip_text))
            var atlas_text:String=menu.overview.dataset[k].title
            var head_font:Font=root.get_node("WutCampusHub").west_font if k=="YTW" else menu.FONT
            if k=="MEL":head_font=root.get_node("WutCampusHub").labs_font
            var title_w:float=head_font.get_string_size(atlas_text,HORIZONTAL_ALIGNMENT_LEFT,-1,24 if map.size.x>315. else 19).x
            readable=readable and (constrained or title_w<map.size.x-70.)
            for ch in atlas_text:glyphs=glyphs and head_font.has_char(ch.unicode_at(0))
        check(stable and menu.grid.get_child_count()==15 and menu.cards.size()==23,label+" fifteen nonoverlapping rows")
        if size.y>=899:
            check(prior<=extent.size.y+1.,label+" all fifteen rows fit without scrolling")
        var section:Label=menu.section
        var section_w:float=menu.FONT.get_string_size(section.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,section.get_theme_font_size("font_size")).x
        var header_width:float=section.size.x
        for ch in section.text:glyphs=glyphs and menu.FONT.has_char(ch.unicode_at(0))
        check(header_width+1.>=section_w,label+" shortcut text fits: "+str(section_w))
        var fast_ok:bool=section.get_global_rect().end.x+3.<menu.sports_button.get_global_rect().position.x and menu.sports_button.get_global_rect().end.x+3.<menu.civil_button.get_global_rect().position.x
        fast_ok=fast_ok and menu.civil_button.get_global_rect().end.x+3.<menu.yifu_button.get_global_rect().position.x
        fast_ok=fast_ok and menu.yifu_button.get_global_rect().end.x+3.<menu.north_button.get_global_rect().position.x
        for shortcut:Button in [menu.sports_button,menu.civil_button,menu.yifu_button,menu.north_button]:
            var bar:=shortcut.get_global_rect()
            var text_w:float=menu.FONT.get_string_size(shortcut.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,shortcut.get_theme_font_size("font_size")).x
            fast_ok=fast_ok and bar.size.x>text_w+6. and bar.size.y>=30. and bar.end.x<=extent.end.x+1. and bar.end.y+4.<extent.position.y
            for ch in (shortcut.text+shortcut.tooltip_text):glyphs=glyphs and menu.FONT.has_char(ch.unicode_at(0))
        check(fast_ok,label+" four direct buttons fit without obscuring district list")
        var disc_w:float=maxf(menu.FONT.get_string_size("10",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x,menu.FONT.get_string_size("11",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x)
        disc_w=maxf(disc_w,menu.FONT.get_string_size("12",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x)
        var measured_ok:=true
        if not constrained:
            var top:=74. if map.size.y>360. else 53.
            var foot:=50. if map.size.y>360. else 36.
            var canvas:=Rect2(0,top,map.size.x,map.size.y-top-foot)
            var center:=canvas.get_center()
            var scale_m:=maxf(canvas.size.x/1.68,canvas.size.y)/float(menu.overview.dataset.NN7.metres)
            scale_m=maxf(scale_m,minf(canvas.size.x/216.,canvas.size.y/250.))
            var tracks:Array=menu.overview.north_route(center,scale_m)
            measured_ok=tracks.size()==2 and tracks[0].size()==10 and tracks[1].size()==7 and tracks[0][0]==tracks[1][0] and tracks[0][-1].distance_to(tracks[1][-1])>30.
            var inset:=canvas.grow(-8.)
            for lane:PackedVector2Array in tracks:
                for i in lane.size():
                    measured_ok=measured_ok and inset.has_point(lane[i]) and lane[i].distance_to(center)>24.
            var m:=50 if scale_m*50.<map.size.x*.27 else 25
            var legend_w:float=menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
            measured_ok=measured_ok and map.size.x-19.-m*scale_m>26.+legend_w
        check(measured_ok and not menu.north_button.disabled,label+" North shortcut active; when shown the two mapped routes and legend fit")
        disc_w=maxf(disc_w,menu.FONT.get_string_size("13",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x)
        var q:Button=menu.qiushi_button
        var qr:=q.get_global_rect()
        var badge:=q.get_parent().get_child(q.get_index()-1) as Label
        var q_text:float=menu.FONT.get_string_size(q.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,q.get_theme_font_size("font_size")).x
        check(q.visible and not q.disabled and qr.position.x>badge.get_global_rect().end.x+6. and qr.end.x<size.x-4. and qr.position.y>=5. and qr.end.y<section.get_global_rect().position.y and qr.size.x>=q_text+10. and qr.size.y>=32.,label+" Qiushi shortcut visible without scrolling")
        for ch in (q.text+q.tooltip_text+badge.text):glyphs=glyphs and menu.FONT.has_char(ch.unicode_at(0))
        var route_ok:=true
        if not constrained:
            var top:=74. if map.size.y>360. else 53.
            var foot:=50. if map.size.y>360. else 36.
            var canvas:=Rect2(0,top,map.size.x,map.size.y-top-foot)
            var plan:Dictionary=menu.overview.qiushi_view(canvas)
            var pin:Vector2=plan.pin
            var sm:float=plan.scale
            var route:PackedVector2Array=menu.overview.qiushi_route(pin,sm)
            var inner:=canvas.grow(-8.)
            route_ok=route.size()==429 and canvas.grow(-18.).has_point(pin)
            for i in route.size():
                route_ok=route_ok and inner.has_point(route[i]) and pin.distance_to(route[i])>19.
                if i>0:route_ok=route_ok and route[i].distance_to(route[i-1])<=1.08*sm
            route_ok=route_ok and route[101].x<route[323].x and route[100].y>route[102].y and route[322].y<route[324].y
            var m:=50 if sm*50.<map.size.x*.27 else 25
            var legend_w:float=menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
            route_ok=route_ok and map.size.x-19.-m*sm>26.+legend_w
        check(route_ok,label+" 429 projected game samples clear the pin; passage directions and scale fit")
        var u:Button=menu.westwalk_button
        var ur:=u.get_global_rect()
        var wfont:=u.get_theme_font("font")
        var u_text:float=wfont.get_string_size(u.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,u.get_theme_font_size("font_size")).x
        check(u.visible and not u.disabled and ur.position.x>qr.end.x+6. and ur.end.x<size.x-4. and ur.position.y>=5. and ur.end.y<section.get_global_rect().position.y and ur.size.x>=u_text+10. and ur.size.y>=32.,label+" Westwalk shortcut to the right of K without overlap")
        for ch in (u.text+u.tooltip_text+"进入  余家头 · 浅蓝看台"):glyphs=glyphs and wfont.has_char(ch.unicode_at(0))
        var west_ok:=true
        if not constrained:
            var top:=74. if map.size.y>360. else 53.
            var foot:=50. if map.size.y>360. else 36.
            var canvas:=Rect2(0,top,map.size.x,map.size.y-top-foot)
            var plan:Dictionary=menu.overview.westwalk_view(canvas)
            var pin:Vector2=plan.pin
            var sm:float=plan.scale
            var bubble:Vector2=plan.badge
            var data:Dictionary=menu.overview.dataset.YTW
            var pts:PackedVector2Array=menu.overview.westwalk_path(pin,sm,data.walk)
            var inner:=canvas.grow(-8.)
            west_ok=pts.size()==321 and canvas.grow(-18.).has_point(bubble) and inner.has_point(pin)
            for i in pts.size():
                west_ok=west_ok and inner.has_point(pts[i]) and bubble.distance_to(pts[i])>19. and pin.distance_to(pts[i])>9.
                if i>0:west_ok=west_ok and pts[i].distance_to(pts[i-1])<2.45*sm
            for f in ["track_edge","pitch","bleacher_plan"]:
                var shape:PackedVector2Array=menu.overview.westwalk_path(pin,sm,data.court[f])
                west_ok=west_ok and Geometry2D.triangulate_polygon(shape).size()>0
                for pos:Vector2 in shape:west_ok=west_ok and inner.has_point(pos)
            var spawn:=pin+Vector2(data.spawn[0],data.spawn[1])*sm
            west_ok=west_ok and inner.has_point(spawn) and spawn.distance_to(pts[0])<sm and spawn.distance_to(pts[-1])>40.
            west_ok=west_ok and pts[166].y>pts[170].y and pts[265].y<pts[269].y and pts[166].distance_to(pts[265])>19.
            var m:=50 if sm*50.<map.size.x*.27 else 25
            var legend:float=menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
            west_ok=west_ok and map.size.x-19.-m*sm>26.+legend
        check(west_ok,label+" 321 west samples, gym callout, two ascents, three triangulated plans, scale clear")
        disc_w=maxf(disc_w,menu.FONT.get_string_size("14",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x)
        var t:Button=menu.labs_button
        var tr:=t.get_global_rect()
        var tfont:=t.get_theme_font("font")
        var t_text:float=tfont.get_string_size(t.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,t.get_theme_font_size("font_size")).x
        var room:bool=menu.masthead.get_global_rect().end.x+6.<badge.get_global_rect().position.x and badge.text.contains("23 + 2")
        check(room and t.visible and not t.disabled and tr.position.x>ur.end.x+6. and tr.end.x<size.x-4. and tr.position.y>=5. and tr.end.y<section.get_global_rect().position.y and tr.size.x>=t_text+10. and tr.size.y>=32.,label+" Labs shortcut and current tally fit right of U without overlap")
        for ch in (t.text+t.tooltip_text+"前往  东院 · 实验楼街区 …后街街前"):glyphs=glyphs and tfont.has_char(ch.unicode_at(0))
        var labs_ok:=true
        if not constrained:
            var top:=74. if map.size.y>360. else 53.
            var foot:=50. if map.size.y>360. else 36.
            var canvas:=Rect2(0,top,map.size.x,map.size.y-top-foot)
            var plan:Dictionary=menu.overview.labs_view(canvas)
            var pin:Vector2=plan.pin
            var sm:float=plan.scale
            var data:Dictionary=menu.overview.dataset.MEL
            var pts:PackedVector2Array=menu.overview.labs_path(pin,sm)
            var inner:=canvas.grow(-8.)
            labs_ok=pts.size()==345 and canvas.grow(-18.).has_point(pin)
            for i in pts.size():
                labs_ok=labs_ok and inner.has_point(pts[i]) and pin.distance_to(pts[i])>19.
                if i>0:labs_ok=labs_ok and pts[i].distance_to(pts[i-1])<1.011*sm
            var spawn:=pin+Vector2(data.spawn[0],data.spawn[1])*sm
            labs_ok=labs_ok and inner.has_point(spawn) and spawn.distance_to(pts[0])<.003*sm and spawn.distance_to(pts[-1])<.4*sm
            labs_ok=labs_ok and pts[101].x<pts[109].x and pts[266].x>pts[274].x and pts[105].y<pin.y and pts[270].y>pin.y
            var m:=50 if sm*50.<map.size.x*.27 else 25
            var legend:float=menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
            labs_ok=labs_ok and map.size.x-19.-m*sm>26.+legend
        check(labs_ok,label+" 345 lab samples, street directions, portal, symbol and scale clear")
        disc_w=maxf(disc_w,menu.FONT.get_string_size("15",HORIZONTAL_ALIGNMENT_LEFT,-1.,14).x)
        check(disc_w<20. and menu.overview.dataset.YTN.anchor=="w55211814" and menu.overview.dataset.MEA.anchor=="w264580791" and menu.overview.dataset.MWY.anchor=="w265390614" and menu.overview.dataset.NN7.anchor=="w1491801082" and menu.overview.dataset.MEQ.anchor=="w265392953" and menu.overview.dataset.YTW.anchor=="w158671326" and menu.overview.dataset.MEL.anchor=="w265392089",label+" two-digit symbol and OSM anchors")
        for ch in "步行示意 · 游戏内":glyphs=glyphs and menu.FONT.has_char(ch.unicode_at(0))
        var tours:Rect2=menu.trails.get_global_rect()
        var last_x:=tours.position.x-6.
        var bar_fit:bool=tours.position.y>extent.end.y+3. and tours.end.y<menu.note.get_global_rect().position.y-3. and menu.trails.get_child_count()==6
        for trail_id in ["NN08","NN09","ML07","MW04","NG08","YT05"]:
            menu.select(trail_id)
            await ticks(4)
            var handler=root.get_node("WutCampusHub")
            var data=menu.overview.dataset[trail_id]
            var rec:Dictionary=handler.entry(trail_id)
            var target:Button=menu.cards[trail_id]
            var area:Rect2=target.get_global_rect()
            if trail_id=="MW04":
                last_x=tours.position.x-6.
                bar_fit=bar_fit and area.position.y>=menu.cards.ML07.get_global_rect().end.y+4.
            bar_fit=bar_fit and target.has_focus() and not target.disabled and menu.chosen==trail_id and menu.overview.selected==trail_id
            bar_fit=bar_fit and area.position.x>=last_x+5. and area.size.y>=50. and area.size.x>=130. and tours.grow(1).encloses(area)
            last_x=area.end.x
            var lines=target.get_child(0)
            var prior_bottom:=area.position.y
            for text:Label in lines.get_children():
                var trr:=text.get_global_rect()
                bar_fit=bar_fit and area.grow(.5).encloses(trr) and trr.position.y>=prior_bottom-.5
                prior_bottom=trr.end.y
                var tf:=text.get_theme_font("font")
                var box:=tf.get_string_size(text.text,HORIZONTAL_ALIGNMENT_LEFT,-1,text.get_theme_font_size("font_size"))
                bar_fit=bar_fit and trr.size.x>=box.x+8. and trr.size.y>=box.y-1.
                for ch in text.text:glyphs=glyphs and tf.has_char(ch.unicode_at(0))
            for ch in target.tooltip_text+data.title+"前往  "+rec.title+" …":
                glyphs=glyphs and handler.TRAIL_FONT.has_char(ch.unicode_at(0))
            var wide:float=handler.TRAIL_FONT.get_string_size(data.title,HORIZONTAL_ALIGNMENT_LEFT,-1.,24 if map.size.x>315. else 19).x
            readable=readable and (constrained or wide<map.size.x-70.)
            var path_fits:bool=data.anchor==rec.anchor and data.trace_key==trail_id and data.walk.size()=={"NN08":661,"NN09":295,"ML07":3145,"MW04":741,"NG08":2458,"YT05":305}[trail_id]
            if not constrained:
                var top:=74. if map.size.y>360. else 53.
                var foot:=50. if map.size.y>360. else 36.
                var canvas:=Rect2(0,top,map.size.x,map.size.y-top-foot)
                var plan:Dictionary=menu.overview.trail_view(trail_id,canvas)
                var sm:float=plan.scale
                var origin:Vector2=plan.pin
                var badge_at:Vector2=plan.badge
                var pts:PackedVector2Array=menu.overview.westwalk_path(origin,sm,data.walk)
                var inner:=canvas.grow(-10.)
                var spawn:=origin+Vector2(data.spawn[0],data.spawn[1])*sm
                path_fits=path_fits and canvas.grow(-18.).has_point(badge_at) and pts[0].distance_to(spawn)<.008
                for j in pts.size():
                    path_fits=path_fits and inner.has_point(pts[j]) and badge_at.distance_to(pts[j])>24.
                    if j>0:path_fits=path_fits and pts[j].distance_to(pts[j-1])<(1.215 if trail_id=="YT05" else .93)*sm
                for value in data.direction_samples:
                    var j:=int(value)
                    path_fits=path_fits and pts[j-4].distance_to(pts[j+4])>3.9*sm and pts[j].distance_to(pts[0])>15. and pts[j].distance_to(pts[-1])>15.
                var bar:float=menu.overview.trail_scale(sm)*sm
                var legend:float=menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
                path_fits=path_fits and bar>24. and map.size.x-19.-bar>26.+legend
                if trail_id=="NG08":
                    path_fits=path_fits and data.below_grade==[[1460.,2028.]] and pts[1460].distance_to(pts[1630])>4.
                    for ch in "蓝色虚线 · 地下通道":glyphs=glyphs and handler.TRAIL_FONT.has_char(ch.unicode_at(0))
            check(path_fits,label+" "+trail_id+" measured samples, direction, marker and scale clear")
        check(bar_fit,label+" independent C/J/M and B/G/P strips always visible at full hit size, two-line labels fit")
        var forum:Button=menu.forum_button
        var vbox:=forum.get_global_rect()
        var ff:Font=forum.get_theme_font("font")
        var f_w:float=ff.get_string_size(forum.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,forum.get_theme_font_size("font_size")).x
        var v_data:Dictionary=menu.overview.dataset.ME06
        var v_rec:Dictionary=root.get_node("WutCampusHub").entry("ME06")
        for ch in forum.text+forum.tooltip_text+v_data.title+"前往  "+v_rec.title+" …":glyphs=glyphs and ff.has_char(ch.unicode_at(0))
        for m in v_data.landmarks:
            for ch in m.text:glyphs=glyphs and ff.has_char(ch.unicode_at(0))
            readable=readable and ff.get_string_size(m.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x<68.
        menu.select("ME06")
        await ticks(4)
        check(forum==menu.cards.ME06 and not forum.disabled and forum.has_focus() and menu.overview.selected=="ME06" and vbox.position.x>tr.end.x+6. and vbox.end.x<size.x-4. and vbox.position.y>=5. and vbox.end.y<section.get_global_rect().position.y and vbox.size.x>=f_w+10. and vbox.size.y>=32.,label+" V and T visible, focusable and disjoint")
        var good:bool=v_data.trace_key==v_rec.trace_key and v_data.anchor==v_rec.anchor and v_data.walk.size()==1651
        var label_count:=0
        if not constrained:
            var ft:=74. if map.size.y>360. else 53.
            var fb:=50. if map.size.y>360. else 36.
            var face:=Rect2(0,ft,map.size.x,map.size.y-ft-fb)
            var plan:Dictionary=menu.overview.trail_view("ME06",face)
            var sm:float=plan.scale
            var pin:Vector2=plan.pin
            var disc:Vector2=plan.badge
            var pts:PackedVector2Array=menu.overview.westwalk_path(pin,sm,v_data.walk)
            var inner:=face.grow(-10.)
            var labels:Array=menu.overview.forum_labels(pin,sm,face,disc)
            label_count=labels.size()
            good=good and face.grow(-18.).has_point(disc) and label_count==3
            readable=readable and ff.get_string_size(v_data.title,HORIZONTAL_ALIGNMENT_LEFT,-1.,24 if map.size.x>315. else 19).x<map.size.x-70.
            for i in pts.size():
                good=good and inner.has_point(pts[i]) and pts[i].distance_to(disc)>24.
                if i>0:good=good and pts[i-1].distance_to(pts[i])<1.215*sm
            for m in labels:
                good=good and face.grow(-4.).encloses(m.rect) and not m.rect.grow(20.).has_point(disc)
                var guard:Rect2=m.rect.grow(8.)
                for pos:Vector2 in pts:good=good and not guard.has_point(pos)
            for mark in v_data.landmarks:
                var pos:=pin+Vector2(mark.xy[0],mark.xy[1])*sm
                good=good and pos.distance_to(pts[int(mark.sample)])<.258*sm
            for i in v_data.direction_samples:
                good=good and pts[int(i)-4].distance_to(pts[int(i)+4])>4.*sm
            var bar:float=menu.overview.trail_scale(sm)*sm
            good=good and bar>24. and map.size.x-19.-bar>26.+menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
        check(good,label+" V measured 1651-step chart and three non-overlapping landmark tags when visible; tags="+str(label_count))
        var e_button:Button=menu.arch_button
        var eb:=e_button.get_global_rect()
        var ef:Font=e_button.get_theme_font("font")
        var e_data:Dictionary=menu.overview.dataset.ME07
        var e_rec:Dictionary=root.get_node("WutCampusHub").entry("ME07")
        var e_width:float=ef.get_string_size(e_button.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,e_button.get_theme_font_size("font_size")).x
        for ch in e_button.text+e_button.tooltip_text+e_data.title+"前往  "+e_rec.title+" …":glyphs=glyphs and ef.has_char(ch.unicode_at(0))
        for mark in e_data.landmarks:
            for ch in mark.text:glyphs=glyphs and ef.has_char(ch.unicode_at(0))
            readable=readable and ef.get_string_size(mark.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x<58.
        menu.select("ME07")
        await ticks(4)
        check(e_button==menu.cards.ME07 and e_button.has_focus() and not e_button.disabled and menu.overview.selected=="ME07" and eb.position.x>vbox.end.x+6. and eb.end.x<size.x-4. and eb.position.y>=5. and eb.end.y<section.get_global_rect().position.y and eb.size.x>=e_width+10. and eb.size.y>=32.,label+" E and V independent and reachable")
        var e_good:bool=e_data.trace_key==e_rec.trace_key and e_data.anchor==e_rec.anchor and e_data.walk.size()==607 and e_data.spawn_gate=="C" and e_data.walk_start=="N"
        if not constrained:
            var ht:=74. if map.size.y>360. else 53.
            var ft:=50. if map.size.y>360. else 36.
            var rect:=Rect2(0,ht,map.size.x,map.size.y-ht-ft)
            var plan:Dictionary=menu.overview.trail_view("ME07",rect)
            var sm:float=plan.scale
            var pin:Vector2=plan.pin
            var pts:PackedVector2Array=menu.overview.westwalk_path(pin,sm,e_data.walk)
            var labels:Array=menu.overview.arch_labels(pin,sm,rect)
            readable=readable and ef.get_string_size(e_data.title,HORIZONTAL_ALIGNMENT_LEFT,-1.,24 if map.size.x>315. else 19).x<map.size.x-70.
            e_good=e_good and labels.size()==2 and rect.grow(-18.).has_point(plan.badge) and not labels[0].rect.intersects(labels[1].rect)
            for i in pts.size():
                e_good=e_good and rect.grow(-10.).has_point(pts[i]) and pts[i].distance_to(plan.badge)>24.
                if i>0:e_good=e_good and pts[i].distance_to(pts[i-1])<1.215*sm
            for mark in labels:
                e_good=e_good and rect.grow(-4.).encloses(mark.rect) and not mark.rect.grow(20.).has_point(plan.badge)
                for pt in pts:e_good=e_good and not mark.rect.grow(8.).has_point(pt)
            e_good=e_good and pts[0].distance_to(labels[1].target)<.01 and absf(pts[111].distance_to(labels[0].target)/sm-1.27)<.01
            for i in e_data.direction_samples:
                e_good=e_good and pts[int(i)-4].distance_to(pts[int(i)+4])>4.*sm
            var bar:float=menu.overview.trail_scale(sm)*sm
            e_good=e_good and bar>24. and map.size.x-19.-bar>26.+menu.FONT.get_string_size("步行示意 · 游戏内",HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x
        check(e_good,label+" E projected 607 samples, correct N and C portals and clear type")
        check(glyphs,label+" atlas and card glyph coverage")
        check(readable,label+" readable type; narrow mode can ellipsize subtitles")
        view.queue_free()
        await ticks(2)
    print("END LAYOUT failures=",errors," checks=",passes+errors)
    quit(0 if errors==0 else 1)
