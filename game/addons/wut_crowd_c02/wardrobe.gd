extends RefCounted
## C02: authored by route index, not randomised at load or on return from interiors.
## (-1 keeps Hub21). The original six outfits share existing dye, light and pose code.
const ROUTES_SHA := "445da37704d65736ab62b0d39a508ff6fdadf99fd52445481e6f952cbf5ae46e"
const SLOT := [
    0, -1, -1, 1, -1, 3, 5, 1, -1, 0, 4, 5, 2, 4, 2, -1,
    -1, -1, -1, 3, 2, 1, -1, 4, 1, -1, 5, 0, 1, 4, 0, -1,
    -1, 3, 5, 1, 5, 0, 2, 5, 0, 2, 4, 1, 2, 4, 1, -1,
    3, -1, -1, 5, 0, -1, 3, -1, 2, 1, 3, 0, 1, -1, 4, 5,
    0, -1, -1, 2, 5, 4, -1, 0, 5, -1, -1, -1, 1, 3, 2, 4,
    -1, 5, -1, 0, 1, 3, -1, 2, 4, -1, -1, -1, 4, -1, 3, -1,
    0, 1, 3, -1, -1, -1, 2, -1, 3, 5, 1, -1, 0, 4, 0, 4,
    2, -1, 5, 4, 3, -1, -1, 3, -1, 3, -1, 2, -1, 2, -1, 5,
]
# id, spine pitch, arm swing, elbow flexion, signed prop response, hair inertia.
const FIT := [
    ["press",  .014, .206, .245,  .047, .29],
    ["ball",   .038, .307, .283, -.043, .08],
    ["lit",    .008, .184, .174,  .066, .59],
    ["radio",  .044, .237, .263,  .036, .074],
    ["track",  .052, .354, .427, -.031, 1.16],
    ["studio", .021, .214, .224, -.022, .14],
]
var stock: Array[PackedScene] = []

static func for_hub(count: int, routes_sha: String) -> RefCounted:
    if count!=SLOT.size() or routes_sha!=ROUTES_SHA:
        return null
    var rack=new()
    for item in FIT:
        var path:="res://addons/wut_crowd_c02/%s.glb"%item[0]
        if not ResourceLoader.exists(path):
            return null
        var template:=load(path) as PackedScene
        if template==null or not template.can_instantiate():
            return null
        rack.stock.append(template)
    return rack

func fit(index: int, walker) -> void:
    if index<0 or index>=SLOT.size() or index==1 or index==2:
        return
    var id:int=SLOT[index]
    if id<0 or id>=stock.size():
        return
    var body:=stock[id].instantiate() as Node3D
    if body==null:
        return
    var row:Array=FIT[id]
    walker.root=body
    walker.torso_bias=row[1]
    walker.arm_arc=row[2]
    walker.elbow_rest=row[3]
    walker.follow=row[4]
    walker.hair_response=row[5]
