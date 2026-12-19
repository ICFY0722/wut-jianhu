extends Node3D
## Developer-only proxy when the original cast module is absent. Do not clone
## the hero. A physical sketch easel indicates the spot, not a finished NPC.
var pad := Node3D.new()
var nod := 0.
var target := -.2

func _piece(parent: Node3D, at: Vector3, size: Vector3, paint: String) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var box := BoxMesh.new()
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(paint)
    material.roughness = .83
    box.size = size
    part.mesh = box
    part.material_override = material
    part.position = at
    parent.add_child(part)
    return part

func _ready() -> void:
    name = "SketchEaselProxy"
    for s in [-1.,1.]:
        _piece(self,Vector3(s*.135,.581,0),Vector3(.03,1.18,.035),"8a664c").rotation.z = s*.1
    _piece(self,Vector3(0,.53,.14),Vector3(.034,1.12,.035),"8a664c").rotation.x = -.24
    add_child(pad)
    pad.position.y = 1.087
    _piece(pad,Vector3.ZERO,Vector3(.56,.426,.036),"d29762")
    _piece(pad,Vector3(0,0,-.021),Vector3(.51,.394,.008),"fff2d4")
    _piece(pad,Vector3(0,.183,-.031),Vector3(.101,.034,.018),"236e75")
    _piece(pad,Vector3(0,.025,-.027),Vector3(.421,.151,.003),"74a5b2")
    for i in 8:
        _piece(pad,Vector3(-.179+i*.05,.024,-.029),Vector3(.009,.162,.003),"f8e4c6")
    for i in 3:
        _piece(pad,Vector3(0,-.054+i*.067,-.031),Vector3(.448,.013,.003),"fdecc9")
    _piece(pad,Vector3(0,-.11,-.032),Vector3(.418,.018,.004),"d98763")

func set_state(action: String) -> void:
    target = -.34 if action == "sketch" else -.1
    if action == "nod": nod = .55

func _process(dt: float) -> void:
    nod = maxf(0.,nod-dt)
    pad.rotation.x = lerpf(pad.rotation.x,target+sin(nod*PI/.55)*.1,1.-exp(-8.*dt))

