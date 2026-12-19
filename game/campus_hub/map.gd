extends Control
## A local, grid-north crop per destination, derived from the same metric OSM
## inventory as the scene. Drawing a shape here does NOT assert mesh coverage.
const FONT=preload("res://campus_hub/Hub-Sans.otf")
const DATA="res://campus_hub/atlas.odbl.json"
const INK=Color("1d3942")
const PAPER=Color("e2e5d9")
const PALETTE={"footprint":Color("9facaa"),"feature":Color("b8633d"),"water":Color("86b7c2"),
    "green":Color("abc6a2"),"path":Color("faf3dd"),"road":Color("fff8e9"),
    "square":Color("f0e4c8"),"sports":Color("c2ceb1")}
var entries:Array=[]
var dataset:Dictionary={}
var shapes:Dictionary={}
var outline_fallback:=0
var selected:="NN":
    set(v):
        if v!=selected:
            selected=v
            queue_redraw()

func _ready()->void:
    clip_contents=true
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)
    var source=JSON.parse_string(FileAccess.get_file_as_string(DATA))
    if not source is Dictionary or not source.has("sites"):return
    dataset=source.sites
    for key in dataset:
        var rows:Array=[]
        for shape in dataset[key].ink:
            var line:bool=shape[0] in ["road","path"]
            var inner:=false
            for points in shape[2]:
                var v:=PackedVector2Array()
                for p in points:v.append(Vector2(p[0],p[1]))
                var fill:bool=not line and Geometry2D.triangulate_polygon(v).size()>0
                if not fill and not line:outline_fallback+=1
                var color:Color=PAPER if inner else PALETTE[shape[0]]
                rows.append([shape[0],v,color,line,fill])
                inner=true
        shapes[key]=rows

func _type(origin:Vector2,s:String,sz:int,color:Color)->void:
    draw_string(FONT,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1.,sz,color)

# Two out-and-back lanes, expressed relative to Hall 7 in the same metric
# frame as the backdrop. This line is a game hint, not a routing service.
func north_route(center:Vector2,scale_m:float)->Array:
    var roads:Array=[]
    for points:Array in dataset.NN7.outbound:
        var lane:=PackedVector2Array()
        for pair:Array in points:lane.append(center+Vector2(pair[0],pair[1])*scale_m)
        roads.append(lane)
    return roads

# Keep the existing OSM interior point on the long west wing. The physical
# walk is east of this marker; pan the *entire* map rather than moving the pin.
func qiushi_view(canvas:Rect2)->Dictionary:
    var scale_m:=minf((canvas.size.x-28.)/211.,(canvas.size.y-22.)/137.)
    return {"scale":scale_m,"pin":canvas.get_center()-Vector2(66.,24.)*scale_m}

func qiushi_route(pin:Vector2,scale_m:float)->PackedVector2Array:
    var path:=PackedVector2Array()
    for pair:Array in dataset.MEQ.walk:path.append(pin+Vector2(pair[0],pair[1])*scale_m)
    return path

func _qiushi_ink(pin:Vector2,scale_m:float)->void:
    var path:=qiushi_route(pin,scale_m)
    var w:=clampf(scale_m*1.35,2.0,3.8)
    draw_polyline(path,Color("fff9e7"),w+2.6,true)
    draw_polyline(path,Color("19676b"),w,true)
    # The west and east underpasses are separate. Arrow bearings come from
    # the measured walk and remain correct in the projected grid frame.
    for passage:Array in dataset.MEQ.passages:
        var i:=int(passage[1])
        var along:Vector2=(path[i+4]-path[i-4]).normalized()
        var side:=along.orthogonal()
        var pos:=path[i]
        var r:=clampf(scale_m*3.4,5.,8.5)
        draw_circle(pos,r+1.5,Color("fff9e7"),true,-1.,true)
        draw_circle(pos,r,Color("16454b"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([pos+along*r*.73,pos+side*r*.59-along*r*.43,pos-along*r*.18,pos-side*r*.59-along*r*.43]),Color("ffcb80"))
    draw_circle(path[0],6.5,Color("fff9e7"),true,-1.,true)
    draw_circle(path[0],4.6,Color("c15b32"),true,-1.,true)

# The X/Z plan, game camera and UTM grid each have different frames. Both
# the field and the 24-tick walking samples are already in grid east/south.
# Keep the gym anchor on its building and offset only its numbered caption.
func westwalk_view(canvas:Rect2)->Dictionary:
    var scale_m:=minf((canvas.size.x-92.)/168.,(canvas.size.y-48.)/266.)
    # Actual south edge is 135.968 m from the framed centre. Keep a 9 px
    # gutter on 4K+ viewports; lower-scale legacy layouts are unchanged.
    scale_m=minf(scale_m,(canvas.size.y-18.)/272.)
    var pin:=canvas.get_center()-Vector2(24.,124.)*scale_m
    return {"scale":scale_m,"pin":pin,"badge":pin+Vector2(-42.,-2.)}

func westwalk_path(pin:Vector2,scale_m:float,points:Array)->PackedVector2Array:
    var path:=PackedVector2Array()
    for v:Array in points:path.append(pin+scale_m*Vector2(v[0],v[1]))
    return path

func _westwalk_ink(pin:Vector2,scale_m:float,badge:Vector2)->void:
    var site:Dictionary=dataset.YTW
    var colors:={"track_edge":Color("cb8972"),"pitch":Color("82aa85"),"bleacher_plan":Color("74afcc")}
    for id in ["track_edge","pitch","bleacher_plan"]:
        var area:=westwalk_path(pin,scale_m,site.court[id])
        draw_colored_polygon(area,colors[id])
        area.append(area[0])
        draw_polyline(area,Color("fffae1c0"),1.35,true)
    var pts:=westwalk_path(pin,scale_m,site.walk)
    # Keep the raw samples in the atlas; skip repeated positions only in
    # the rendered polyline. A stop at a closed door is not a new waypoint.
    var pen:=PackedVector2Array()
    for v:Vector2 in pts:
        if pen.is_empty() or v.distance_squared_to(pen[-1])>.001:pen.append(v)
    var w:=clampf(scale_m*1.17,1.85,3.9)
    draw_polyline(pen,Color("fff9ea"),w+2.4,true)
    draw_polyline(pen,Color("145359"),w,true)
    # Two separate ascents. Derive directions on the upper walk from the
    # following measured samples, not just the two ends of the grandstand.
    for index in site.landing_samples:
        var i:=int(index)+9
        var dir:=(pts[i+4]-pts[i-4]).normalized()
        var side:=dir.orthogonal()
        var p:=pts[i]
        var r:=clampf(scale_m*4.,5.4,9.0)
        draw_circle(p,r+1.6,Color("fffae1"),true,-1.,true)
        draw_circle(p,r,Color("215672"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([p+dir*r*.79,p+side*r*.61-dir*r*.45,p-dir*r*.16,p-side*r*.61-dir*r*.45]),Color("ffdb96"))
    var start:=pin+scale_m*Vector2(site.spawn[0],site.spawn[1])
    draw_circle(start,6.2,Color("fff8dc"),true,-1.,true)
    draw_circle(start,4.4,Color("c4612d"),true,-1.,true)
    draw_circle(pts[-1],4.,Color("fff8dc"),true,-1.,true)
    draw_circle(pts[-1],2.65,Color("145359"),true,-1.,true)
    draw_line(badge,pin,Color("fff8dc"),4.0,true)
    draw_line(badge,pin,Color("844630"),1.8,true)
    draw_circle(pin,4.2,Color("fff8dc"),true,-1.,true)
    draw_circle(pin,2.8,Color("844630"),true,-1.,true)
    # Use the negative space beside the stand. Omit the annotation if it
    # cannot clear the viewport, for example on a very narrow portrait crop.
    var side_pt:=(pts[166]+pts[265])*.5
    var tag:=Rect2(side_pt-Vector2(100.,12.),Vector2(76.,24.))
    if tag.position.x>9.:
        draw_line(Vector2(tag.end.x,side_pt.y),side_pt-Vector2(6.,0.),Color("215672"),1.25,true)
        draw_rect(tag,Color("215672ed"))
        draw_string(WutCampusHub.west_font,tag.position+Vector2(10.,17.),"浅蓝看台",HORIZONTAL_ALIGNMENT_LEFT,-1.,14,Color("fff8dc"))

# The long building is 117 m wide; the tracked walk never crosses the
# centre pin. Fit the track at one scale in both axes and use the same
# transform for the old ODbL streetwork, ring, sight points and scale bar.
func labs_view(canvas:Rect2)->Dictionary:
    var site:Dictionary=dataset.MEL
    var middle:=Vector2(site.walk_center[0],site.walk_center[1])
    var scale_m:=minf((canvas.size.x-28.)/134.,(canvas.size.y-48.)/66.)
    return {"scale":scale_m,"pin":canvas.get_center()-middle*scale_m}

func labs_path(pin:Vector2,scale_m:float)->PackedVector2Array:
    return westwalk_path(pin,scale_m,dataset.MEL.walk)

func _labs_ink(pin:Vector2,scale_m:float,canvas:Rect2)->void:
    var path:=labs_path(pin,scale_m)
    var strip:=PackedVector2Array()
    for pt:Vector2 in path:
        if strip.is_empty() or pt.distance_squared_to(strip[-1])>.001:strip.append(pt)
    var w:=clampf(scale_m*1.1,2.,4.)
    draw_polyline(strip,Color("fff9ea"),w+2.6,true)
    draw_polyline(strip,Color("156064"),w,true)
    # A clockwise loop. The two chevrons are measured tangents on the
    # front and rear streets, not arbitrary compass directions.
    for index in dataset.MEL.direction_samples:
        var i:=int(index)
        var dir:=(path[i+4]-path[i-4]).normalized()
        var side:=dir.orthogonal()
        var at:=path[i]
        var r:=clampf(scale_m*2.65,5.9,9.)
        draw_circle(at,r+1.6,Color("fff8e3"),true,-1.,true)
        draw_circle(at,r,Color("16565d"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([at+dir*r*.82,at+side*r*.59-dir*r*.48,at-dir*r*.20,at-side*r*.59-dir*r*.48]),Color("ffda90"))
    var spawn:=pin+scale_m*Vector2(dataset.MEL.spawn[0],dataset.MEL.spawn[1])
    draw_circle(spawn,6.5,Color("fffae2"),true,-1.,true)
    draw_circle(spawn,4.6,Color("bf5e32"),true,-1.,true)
    # Keep names away from the path through every tested viewport.
    for pair in [[130,-1.,"后街"],[315,1.,"街前"]]:
        var start:=path[int(pair[0])]
        var sign_at:=start+Vector2(0.,float(pair[1])*34.)
        var card:=Rect2(sign_at-Vector2(23.,11.),Vector2(46.,22.))
        if not canvas.grow(-7.).encloses(card):continue
        var ok:=true
        for point:Vector2 in path:
            if card.grow(10.).has_point(point):
                ok=false
                break
        if not ok:continue
        draw_line(start+Vector2(0.,float(pair[1])*4.),sign_at,Color("245761"),1.25,true)
        draw_rect(card,Color("20545dea"))
        draw_string(WutCampusHub.labs_font,card.position+Vector2(9.,16.),pair[2],HORIZONTAL_ALIGNMENT_LEFT,-1.,14,Color("fffae4"))

# All coordinates use the same UTM frame as the street ink. Frame the walk
# rather than the feature anchor; the numbered disc is a floating index in a
# reserved corner, not an invented pin on an unnamed building.
var has_location:=false
var player_grid:=Vector2.ZERO
var facing_grid:=Vector2.UP
func locate_west(where:Vector3,heading:float)->void:
    var item:Dictionary=dataset.MW04
    var angle:float=-item.axis_radians
    player_grid=Vector2(item.slice_origin_grid[0],item.slice_origin_grid[1])+Vector2(where.x,where.z).rotated(angle)
    facing_grid=Vector2(-sin(heading),-cos(heading)).rotated(angle)
    has_location=true
    queue_redraw()

func trail_view(id:String,canvas:Rect2)->Dictionary:
    var site:Dictionary=dataset[id]
    var mid:=Vector2(site.walk_center[0],site.walk_center[1])
    var extent:=Vector2(site.extent[0],site.extent[1])
    if has_location and id=="MW04":
        var a:=(mid-extent*.5).min(player_grid)
        var b:=(mid+extent*.5).max(player_grid)
        mid=(a+b)*.5
        extent=b-a
    var sm:=minf((canvas.size.x-75.)/(extent.x*1.09),(canvas.size.y-40.)/(extent.y*1.13))
    var origin:=canvas.get_center()+Vector2(17.,0.)-mid*sm
    if id=="ME07":
        # Leave two quiet gutters for C (actual entry) and N (recorded loop).
        sm=minf((canvas.size.x-162.)/(extent.x*1.08),(canvas.size.y-53.)/(extent.y*1.10))
        origin=canvas.get_center()-mid*sm
    return {"scale":sm,"pin":origin,"badge":canvas.position+Vector2(27.,28.)}

func trail_scale(sm:float)->int:
    for units:int in [200,100,50,25,10,5,2,1]:
        if units*sm<=size.x*.26:return units
    return 1

func _trail_ink(id:String,pin:Vector2,sm:float)->void:
    var site:Dictionary=dataset[id]
    var points:=westwalk_path(pin,sm,site.walk)
    var route:=PackedVector2Array()
    for p:Vector2 in points:
        if route.is_empty() or p.distance_squared_to(route[-1])>.009:route.append(p)
    var tint:=Color(site.line_color)
    var weight:=clampf(sm*.91,1.9,4.)
    draw_polyline(route,Color("fff9e8"),weight+2.2,true)
    draw_polyline(route,tint,weight,true)
    # Keep the underground passage distinct from the surface walk that
    # crosses above it. Intervals come from player samples below -0.6 m.
    for run in site.get("below_grade",[]):
        var lane:=PackedVector2Array()
        for j in range(int(run[0]),int(run[1])+1):
            if lane.is_empty() or points[j].distance_squared_to(lane[-1])>.009:lane.append(points[j])
        if lane.size()<2:continue
        draw_polyline(lane,Color("fff8dd"),weight+2.2,true)
        draw_polyline(lane,Color("384877"),weight,true)
        var acc:=0.
        for j in range(1,lane.size()):
            acc+=lane[j-1].distance_to(lane[j])
            if acc>8.:
                draw_circle(lane[j],1.23,Color("ebf7ff"),true,-1.,true)
                acc=0.
    for sample in site.direction_samples:
        var i:=int(sample)
        var dir:=(points[i+4]-points[i-4]).normalized()
        var side:=dir.orthogonal()
        var at:=points[i]
        var r:=clampf(sm*1.9,5.9,9.)
        draw_circle(at,r+1.6,Color("fffbea"),true,-1.,true)
        draw_circle(at,r,tint,true,-1.,true)
        draw_colored_polygon(PackedVector2Array([at+dir*r*.83,at+side*r*.58-dir*r*.52,at-dir*r*.21,at-side*r*.58-dir*r*.52]),Color("ffdc9d"))
    if id=="ME07":return # draw both gates and their own markers in _arch_ink
    # Mark only distinct endpoints, not both halves of a round trip.
    if points[0].distance_to(points[-1])>14.:
        draw_circle(points[-1],5.1,Color("fff8dc"),true,-1.,true)
        draw_circle(points[-1],3.5,tint,true,-1.,true)
    draw_circle(points[0],7.,Color("fff8dc"),true,-1.,true)
    draw_circle(points[0],5.,Color("b5532b"),true,-1.,true)
    draw_circle(points[0],1.8,Color("ffe6a9"),true,-1.,true)

# Short labels point at actual M / N / T portals in this scene, not
# a real-world destination. Omit text rather than cover the route or index.
func forum_labels(pin:Vector2,sm:float,canvas:Rect2,badge:Vector2)->Array:
    var site:Dictionary=dataset.ME06
    var path:=westwalk_path(pin,sm,site.walk)
    var labels:Array=[]
    var margin:=canvas.grow(-5.)
    for mark:Dictionary in site.landmarks:
        var pt:=pin+Vector2(mark.xy[0],mark.xy[1])*sm
        var assigned:=false
        for up in [0.,-21.,21.,-43.,43.]:
            if assigned:break
            for side in ([1.,-1.] if mark.key=="N" else [-1.,1.]):
                var loc:=pt+Vector2(side*61.,up)
                var box:=Rect2(loc-Vector2(36.,11.),Vector2(72.,22.))
                if not margin.encloses(box) or box.grow(22.).has_point(badge):continue
                var hit:=false
                for other in labels:
                    if box.grow(6.).intersects(other.rect):hit=true;break
                if hit:continue
                var guard:=box.grow(9.)
                for p:Vector2 in path:
                    if guard.has_point(p):hit=true;break
                if hit:continue
                labels.append({"rect":box,"target":pt,"edge":loc-Vector2(side*36.,0.),"text":mark.text,"key":mark.key})
                assigned=true
                break
    return labels

func _forum_ink(pin:Vector2,sm:float,canvas:Rect2,badge:Vector2)->void:
    for mark in forum_labels(pin,sm,canvas,badge):
        var tint:=Color("914929") if mark.key=="M" else Color("184d4b")
        var pt:Vector2=mark.target
        var tip:Vector2=pt.direction_to(mark.edge)
        draw_line(pt+tip*6.,mark.edge,Color("fff8de"),3.,true)
        draw_line(pt+tip*6.,mark.edge,tint,1.4,true)
        if mark.key=="N":
            draw_circle(pt,5.,Color("fff8dc"),true,-1.,true)
            draw_circle(pt,3.5,tint,true,-1.,true)
        draw_rect(mark.rect,tint)
        draw_string(WutCampusHub.forum_font,mark.rect.position+Vector2(0,16.),mark.text,HORIZONTAL_ALIGNMENT_CENTER,72.,13,Color("fffae4"))

# The measured walk starts at N and loops back to N. The playable E entry
# is C, 1.27 game metres from the nearest sample, so never snap C to the line.
func arch_labels(pin:Vector2,sm:float,canvas:Rect2)->Array:
    var labels:Array=[]
    for mark in dataset.ME07.landmarks:
        var pt:=pin+Vector2(mark.xy[0],mark.xy[1])*sm
        var side:float=-1. if mark.key=="C" else 1.
        var loc:=Vector2(canvas.get_center().x+side*(canvas.size.x*.5-39.),pt.y)
        var box:=Rect2(loc-Vector2(31.,11.),Vector2(62.,22.))
        labels.append({"key":mark.key,"text":mark.text,"target":pt,"rect":box,"edge":loc-Vector2(side*31.,0.)})
    return labels

func _arch_ink(pin:Vector2,sm:float,canvas:Rect2)->void:
    for mark in arch_labels(pin,sm,canvas):
        var tint:=Color("8b4327") if mark.key=="C" else Color("155652")
        var pt:Vector2=mark.target
        draw_line(pt,mark.edge,Color("fff8de"),3.,true)
        draw_line(pt,mark.edge,tint,1.2,true)
        draw_circle(pt,7.,Color("fff8dc"),true,-1.,true)
        draw_circle(pt,5.,tint,true,-1.,true)
        if mark.key=="C":draw_circle(pt,1.8,Color("ffdc9d"),true,-1.,true)
        draw_rect(mark.rect,tint)
        draw_string(WutCampusHub.arch_font,mark.rect.position+Vector2(0.,16.),mark.text,HORIZONTAL_ALIGNMENT_CENTER,62.,13,Color("fffae4"))

func _draw()->void:
    if size.x<110.0 or size.y<160.0:return
    draw_rect(Rect2(Vector2.ZERO,size),PAPER)
    if not dataset.has(selected):
        _type(Vector2(18,34),"暂无底图",20,INK)
        return
    var site:Dictionary=dataset[selected]
    var h:=size.y
    var top:=74. if h>360. else 53.
    var foot:=50. if h>360. else 36.
    var canvas:=Rect2(0,top,size.x,h-top-foot)
    var center:=canvas.get_center()
    var scale_m:=maxf(canvas.size.x/1.68,canvas.size.y)/float(site.metres)
    if selected=="NN7":
        # Keep the dead ends and the Hall 7 spawn on screen in both wide and
        # tall windows. The larger source crop supplies the surrounding ink.
        scale_m=maxf(scale_m,minf(canvas.size.x/216.,canvas.size.y/250.))
    if selected=="MEQ":
        var plan:=qiushi_view(canvas)
        center=plan.pin
        scale_m=plan.scale
    if selected=="MEL":
        var lab_plan:=labs_view(canvas)
        center=lab_plan.pin
        scale_m=lab_plan.scale
    var is_trail:=WutCampusHub.ITINERARIES.has(selected)
    var badge:=center
    if is_trail:
        var trail_plan:=trail_view(selected,canvas)
        center=trail_plan.pin
        scale_m=trail_plan.scale
        badge=trail_plan.badge
    if selected=="YTW":
        var west_plan:=westwalk_view(canvas)
        center=west_plan.pin
        scale_m=west_plan.scale
        badge=west_plan.badge
    draw_set_transform(center,0.,Vector2.ONE*scale_m)
    for row in shapes[selected]:
        var line:PackedVector2Array=row[1]
        var tint:Color=row[2]
        if selected=="YTN" and row[0]=="feature":tint=Color("478ea1")
        if row[3]:
            var w:=maxf(1.25/scale_m,1.9 if row[0]=="path" else 4.7)
            draw_polyline(line,tint,w,true)
        elif row[4]:
            if row[0]=="footprint":
                draw_set_transform(center+Vector2(1.45,2.6),0.,Vector2.ONE*scale_m)
                draw_colored_polygon(line,Color("87999580"))
                draw_set_transform(center,0.,Vector2.ONE*scale_m)
            draw_colored_polygon(line,tint)
        else:
            draw_polyline(line,tint,1./scale_m,true)
    draw_set_transform(Vector2.ZERO)
    for index in range(-8,9):
        var dx:=float(index)*50.*scale_m
        draw_line(center+Vector2(dx,-h),center+Vector2(dx,h),Color("2f564910"),1.)
        draw_line(center+Vector2(-size.x,dx),center+Vector2(size.x,dx),Color("2f564910"),1.)
    if selected=="NN7" and site.has("outbound"):
        var roads:=north_route(center,scale_m)
        for lane:PackedVector2Array in roads:
            draw_polyline(lane,Color("fff5da"),6.,true)
        for lane:PackedVector2Array in roads:
            draw_polyline(lane,Color("1c706f"),3.,true)
            draw_circle(lane[-1],5.,Color("fff9e9"),true,-1.,true)
            draw_circle(lane[-1],3.,Color("166863"),true,-1.,true)
        draw_circle(roads[0][0],7.,Color("fff9e9"),true,-1.,true)
        draw_circle(roads[0][0],4.5,Color("e17436"),true,-1.,true)
    if selected=="MEQ":_qiushi_ink(center,scale_m)
    if selected=="YTW":
        _westwalk_ink(center,scale_m,badge)
        center=badge
    elif selected=="MEL":
        _labs_ink(center,scale_m,canvas)
    elif is_trail:
        _trail_ink(selected,center,scale_m)
        if selected=="ME07":_arch_ink(center,scale_m,canvas)
        if selected=="ME06":_forum_ink(center,scale_m,canvas,badge)
        if has_location:
            var live:=center+player_grid*scale_m
            var side:=facing_grid.orthogonal()
            draw_circle(live,12.,Color("fffbe8"),true,-1.,true)
            draw_circle(live,10.,Color("1c515c"),true,-1.,true)
            draw_colored_polygon(PackedVector2Array([live+facing_grid*8.,live+side*6.-facing_grid*5.,live-facing_grid*2.,live-side*6.-facing_grid*5.]),Color("ffda81"))
        center=badge
    elif selected!="MEQ" or scale_m>1.12:draw_circle(center,27,Color("a95d3738"),true,-1.,true)
    draw_circle(center,17,Color("fff8dc"),true,-1.,true)
    draw_circle(center,13,Color("a4462f"),true,-1.,true)
    var num:="?"
    for e in entries:
        if e.id==selected:
            num=str(e.number)
            break
    var num_size:=16 if num.length()==1 else 14
    var tw:=FONT.get_string_size(num,HORIZONTAL_ALIGNMENT_LEFT,-1.,num_size).x
    _type(center+Vector2(-tw*.5,num_size*.34),num,num_size,Color("fff0ce"))
    draw_rect(Rect2(0,0,size.x,top),Color("faf3e1"))
    draw_rect(Rect2(0,h-foot,size.x,foot),Color("faf3e1"))
    var head_text:String=site.title
    if h>360.:_type(Vector2(19,23),"WHUT   /   LOCAL ATLAS      "+num.pad_zeros(2),13,Color("5e746f"))
    var title_font:Font=WutCampusHub.west_font if selected=="YTW" else FONT
    if selected=="MEL":title_font=WutCampusHub.labs_font
    if is_trail:title_font=WutCampusHub.forum_font if selected=="ME06" else WutCampusHub.TRAIL_FONT
    if selected=="ME07":title_font=WutCampusHub.arch_font
    draw_string(title_font,Vector2(17,top-15),head_text,HORIZONTAL_ALIGNMENT_LEFT,-1.,24 if size.x>315. else 19,INK)
    var compass:=Vector2(size.x-34.,top*.51)
    _type(compass+Vector2(-4,-8),"N",12,INK)
    draw_colored_polygon(PackedVector2Array([compass+Vector2(-6,14),compass+Vector2(0,-5),compass+Vector2(6,14),compass+Vector2(0,10)]),INK)
    var m:=50 if scale_m*50.<size.x*.27 else 25
    if is_trail:m=trail_scale(scale_m)
    var x0:=size.x-19.-m*scale_m
    var y0:=h-foot*.43
    draw_line(Vector2(x0,y0+3),Vector2(size.x-19,y0+3),INK,2.)
    draw_line(Vector2(x0,y0),Vector2(x0,y0+6),INK,2.)
    draw_line(Vector2(size.x-19,y0),Vector2(size.x-19,y0+6),INK,2.)
    _type(Vector2(x0,y0-2),str(m)+" m",12,INK)
    if has_location:
        draw_string(WutCampusHub.TRAIL_FONT,Vector2(18,h-foot*.5+5),"当前位置   ／   M 或 Esc 返回",HORIZONTAL_ALIGNMENT_LEFT,-1.,15,Color("1c515c"))
    elif selected=="NG08":
        draw_string(WutCampusHub.TRAIL_FONT,Vector2(18,h-foot*.5+5),"蓝色虚线 · 地下通道",HORIZONTAL_ALIGNMENT_LEFT,-1.,13,Color("384877"))
    else:
        _type(Vector2(18,h-foot*.5+5),"步行示意 · 游戏内" if is_trail or selected in ["NN7","MEQ","YTW","MEL"] else "地图参考 · 非可走范围",13,Color("41595c"))
