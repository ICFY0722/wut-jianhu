extends RefCounted
## Exact stock horizontal floor cut for C07-foot visual calibration only.
const SOURCE:="res://addons/wut_me/mafangshan_east.glb"
const RAW_SHA:="e6cd8f907180fc20f95a9fc454a5e66c2ef73598a98b5d08166bfdc168312ac8"
const STRUCTURE:=[
    [Vector2(13.998686790,94.090103149),Vector2(53.753314972,316.192901611),Vector2(60.018684387,314.887084961),0.014000000], # ME_Road_w134840341_0/asphalt
    [Vector2(14.762279510,93.930961609),Vector2(13.998686790,94.090103149),Vector2(60.018684387,314.887084961),0.018999999], # ME_Road_w134840341_0/gutter
    [Vector2(14.762279510,93.930961609),Vector2(60.018684387,314.887084961),Vector2(60.782276154,314.727935791),0.018999999], # ME_Road_w134840341_0/gutter
    [Vector2(16.563573837,93.555549622),Vector2(14.703541756,93.943206787),Vector2(60.723537445,314.740173340),0.025000000], # ME_Road_w134840341_0/pavers
    [Vector2(16.563573837,93.555549622),Vector2(60.723537445,314.740173340),Vector2(62.583568573,314.352508545),0.025000000], # ME_Road_w134840341_0/pavers
    [Vector2(21.383626938,98.552261353),Vector2(21.216373444,101.647743225),Vector2(62.556343079,103.881408691),0.031500001], # ME_DesigndWalks_1/pavers
    [Vector2(21.383626938,98.552261353),Vector2(62.556343079,103.881408691),Vector2(63.542900085,100.830192566),0.031500001], # ME_DesigndWalks_1/pavers
    [Vector2(63.542900085,100.830192566),Vector2(62.556343079,103.881408691),Vector2(63.916786194,114.672988892),0.031500001], # ME_DesigndWalks_1/pavers
    [Vector2(63.542900085,100.830192566),Vector2(63.916786194,114.672988892),Vector2(66.957344055,114.068817139),0.031500001], # ME_DesigndWalks_1/pavers
    [Vector2(68.327003479,111.022003174),Vector2(52.924999237,117.211997986),Vector2(33.452999115,153.145004272),0.020000000], # ME_Track/track_fade
    [Vector2(82.846000671,110.011001587),Vector2(68.327003479,111.022003174),Vector2(33.452999115,153.145004272),0.020000000], # ME_Track/track_fade
    [Vector2(98.413002014,114.185997009),Vector2(82.846000671,110.011001587),Vector2(33.452999115,153.145004272),0.020000000], # ME_Track/track_fade
    [Vector2(112.264999390,121.412002563),Vector2(98.413002014,114.185997009),Vector2(33.452999115,153.145004272),0.020000000], # ME_Track/track_fade
    [Vector2(63.656352997,125.166336060),Vector2(65.087249756,124.413871765),Vector2(60.595432281,115.300735474),0.029999999], # ME_Track/track
    [Vector2(63.656352997,125.166336060),Vector2(60.595432281,115.300735474),Vector2(58.693740845,116.300773621),0.029999999], # ME_Track/track
    [Vector2(65.087249756,124.413871765),Vector2(66.555572510,123.737319946),Vector2(62.546852112,114.401596069),0.029999999], # ME_Track/track
    [Vector2(65.087249756,124.413871765),Vector2(62.546852112,114.401596069),Vector2(60.595432281,115.300735474),0.029999999], # ME_Track/track
    [Vector2(66.555572510,123.737319946),Vector2(68.057289124,123.138549805),Vector2(64.542655945,113.605819702),0.029999999], # ME_Track/track
    [Vector2(66.555572510,123.737319946),Vector2(64.542655945,113.605819702),Vector2(62.546852112,114.401596069),0.029999999], # ME_Track/track
    [Vector2(68.057289124,123.138549805),Vector2(69.588287354,122.619186401),Vector2(66.577369690,112.915580750),0.029999999], # ME_Track/track
    [Vector2(68.057289124,123.138549805),Vector2(66.577369690,112.915580750),Vector2(64.542655945,113.605819702),0.029999999], # ME_Track/track
    [Vector2(69.588287354,122.619186401),Vector2(68.645423889,112.332778931),Vector2(66.577369690,112.915580750),0.029999999], # ME_Track/track
]

static func _turn(a:Vector2,b:Vector2)->float:return a.cross(b)
static func _inside(p:Vector2,a:Vector2,b:Vector2,c:Vector2)->bool:
    var x:float=(b-a).cross(p-a)
    var y:float=(c-b).cross(p-b)
    var z:float=(a-c).cross(p-c)
    return (x>=-.000001 and y>=-.000001 and z>=-.000001) or (x<=.000001 and y<=.000001 and z<=.000001)

static func point_level(p:Vector2)->float:
    if p.x<57. or p.x>67. or p.y<102. or p.y>116.:return 0.
    var height:=0.
    for q:Array in STRUCTURE:
        if q[3]<=height:continue
        if _inside(p,q[0],q[1],q[2]):height=q[3]
    return height

static func shoe_level(center:Vector2,right:Vector2,w:float,depth:float)->float:
    # A conservative elliptical projection of both of the actual meshes.
    # Even if the sole straddles a narrow boundary, use the higher structural
    # surface so vertices across that edge cannot appear buried in pavers.
    if center.x<57.22 or center.x>66.98 or center.y<102.22 or center.y>115.79:return point_level(center)
    var f:=Vector2(-right.y,right.x)
    var high:=0.
    for q:Array in STRUCTURE:
        var h:float=q[3]
        if h<=high:continue
        var aa:Vector2=q[0]-center
        var bb:Vector2=q[1]-center
        var cc:Vector2=q[2]-center
        var aa1:=Vector2(aa.dot(right)/w,aa.dot(f)/depth)
        var bb1:=Vector2(bb.dot(right)/w,bb.dot(f)/depth)
        var cc1:=Vector2(cc.dot(right)/w,cc.dot(f)/depth)
        if aa1.length_squared()<1. or bb1.length_squared()<1. or cc1.length_squared()<1. \
            or _inside(Vector2.ZERO,aa1,bb1,cc1) \
            or Geometry2D.get_closest_point_to_segment(Vector2.ZERO,aa1,bb1).length_squared()<1. \
            or Geometry2D.get_closest_point_to_segment(Vector2.ZERO,bb1,cc1).length_squared()<1. \
            or Geometry2D.get_closest_point_to_segment(Vector2.ZERO,cc1,aa1).length_squared()<1.:
            high=h
    return high

