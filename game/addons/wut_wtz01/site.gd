extends "res://scripts/campus.gd"
## Overlay only used by main.tscn. Ground triangles and gate geometry stay original.
const DATA := "res://addons/wut_wtz01/edge.json"
const CENTER := Vector3(-953., 0., 1295.)
var gate_delta: Dictionary = {}

func _ready() -> void:
    super._ready()
    if not gate_delta.is_empty():
        _finish_apron()

func _build_physics() -> void:
    _try_local_gate()
    super._build_physics()

func _close_vec(a: Array, b: Array) -> bool:
    if a.size() != b.size():
        return false
    for i in a.size():
        if absf(float(a[i]) - float(b[i])) > .0001:
            return false
    return true

func _same_wall(a: Array, b: Array) -> bool:
    return _close_vec(a[0], b[0]) and _close_vec(a[1], b[1]) and absf(float(a[2])-float(b[2])) < .00001 and int(a[3]) == int(b[3]) and a[4] == b[4]

func _try_local_gate() -> void:
    var input=JSON.parse_string(FileAccess.get_file_as_string(DATA))
    if not input is Dictionary or input.get("schema", "") != "whut.wtz01/1":
        return
    if FileAccess.get_sha256("res://world/layout.json") != input.pins["world/layout.json"] or \
            FileAccess.get_sha256("res://world/park_ground.dat") != input.pins["world/park_ground.dat"]:
        push_warning("WTZ01: base geometry not pinned; keeping original southern fence.")
        return
    var slot := -1
    var near_guard := false
    for i in manifest.boxes.size():
        var box: Array = manifest.boxes[i]
        if int(box[3]) != 2 or absf(float(box[0][2]) - 1294.) > .9:
            continue
        if _same_wall(box, input.old.box):
            if slot >= 0:
                return
            slot = i
        if _same_wall(box, input.old.protected_box_next_west):
            near_guard = true
    var old_plan: Array = manifest.modes.plan.limits
    var plan_index: int = input.old.plan_anchor_index
    var is_at_expected_edge: bool = _close_vec(old_plan[plan_index],input.old.plan_left) and _close_vec(old_plan[plan_index + 1],input.old.plan_right)
    if slot < 0 or not near_guard or not is_at_expected_edge:
        push_warning("WTZ01: original guard/edge not uniquely found; keeping fence.")
        return
    if input.edge.size() < 8 or input.collision_rows.size() != input.edge.size() + 1:
        return
    manifest.boxes.remove_at(slot)
    manifest.boxes.append_array(input.collision_rows)
    for i in input.edge.size():
        old_plan.insert(plan_index + 1 + i, input.edge[i])
    manifest.modes["wtz01"] = input
    gate_delta = input

func _finish_apron() -> void:
    var works := Node3D.new()
    works.name = "WenzhiGateForecourt"
    works.position = CENTER
    add_child(works)
    _paved(works, gate_delta.visual_pavers, .014, Color("b4b0a0"), "ApronPavers")
    # The thin line is a game curb/setback, not a new real-world crossing.
    var rim: Array = gate_delta.edge
    var bands := SurfaceTool.new()
    bands.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(3, rim.size() - 1):
        var a := Vector2(rim[i][0],rim[i][1])
        var b := Vector2(rim[i + 1][0],rim[i + 1][1])
        var d := (b - a).normalized().orthogonal() * .105
        _quad(bands, a + d, b + d, b - d, a - d, .035, Color("d5c9b0"))
    _instance(works,bands,style_cache["pavers"],"CurbBand")
    # Game staging only: visibly close the modelled edge to moving traffic.
    var post_items := [
        Vector2(-965.91,1300.56), Vector2(-963.14,1301.50),
        Vector2(-959.75,1301.65), Vector2(-956.10,1301.60),
        Vector2(-952.50,1301.00), Vector2(-949.0,1300.01)]
    for at in post_items:
        _post(works,at)
    var tag := Label3D.new()
    tag.name = "ProtectedEdgeLabel"
    tag.font = preload("res://addons/wut_wtz01/WenzhiApron-SC.otf")
    tag.text = "文治街｜步道止于路缘"
    tag.font_size = 52
    tag.pixel_size = .0037
    tag.modulate = Color("fff3d8")
    tag.outline_modulate = Color("302c25")
    tag.outline_size = 8
    tag.double_sided = true
    tag.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    tag.visibility_range_end = 25.
    tag.visibility_range_end_margin = 4.
    tag.position = Vector3(-960.8,.57,1301.50) - CENTER
    works.add_child(tag)

func _paved(works: Node3D, rows: Array, elevation: float, coloration: Color, label: String) -> void:
    var dots := PackedVector2Array()
    for row in rows:
        dots.append(Vector2(row[0],row[1]))
    var indices := Geometry2D.triangulate_polygon(dots)
    if indices.is_empty():
        push_error("WTZ01: invalid apron polygon.")
        return
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in indices:
        _vtx(st,dots[i],elevation,coloration)
    _instance(works,st,style_cache["pavers"],label)

func _vtx(to: SurfaceTool, p: Vector2, h: float, tint: Color) -> void:
    to.set_normal(Vector3.UP)
    to.set_color(tint)
    to.set_uv(p * .55)
    to.add_vertex(Vector3(p.x,h,p.y)-CENTER)

func _quad(to: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, h: float, tint: Color) -> void:
    # Godot's clockwise renderer: enforce consistent top winding for both strips.
    var ccw := (b - a).cross(c - a) > 0.
    for p: Vector2 in ([a,b,c,a,c,d] if ccw else [a,c,b,a,d,c]):
        _vtx(to,p,h,tint)

func _instance(works: Node3D, st: SurfaceTool, finish: Material, label: String) -> void:
    var item := MeshInstance3D.new()
    item.name = label
    item.mesh = st.commit()
    item.material_override = finish
    item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    works.add_child(item)

func _post(works: Node3D, p: Vector2) -> void:
    var post := MeshInstance3D.new()
    var stone := CylinderMesh.new()
    stone.top_radius = .083
    stone.bottom_radius = .115
    stone.height = .62
    stone.radial_segments = 10
    stone.rings = 1
    post.mesh = stone
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("b9b3a5")
    mat.roughness = .86
    post.material_override = mat
    post.position = Vector3(p.x,.31,p.y) - CENTER
    works.add_child(post)
