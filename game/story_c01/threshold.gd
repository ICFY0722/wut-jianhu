extends RefCounted
## Consume a genuine, uninterrupted walk through the physical sliding door.
## Both crossings must use the open aperture and a grounded player. A map
## jump, frame gap, leaving the scene or losing the player cancels only the
## partial lap. No teleport, collision change, input synthesis or rewards here.
var leg := 0
var previous := Vector3.ZERO
var tracking := false

func reset() -> void:
    leg = 0
    tracking = false

func sample(p: Vector3, grounded: bool, open: float, lip: float, deck: float) -> bool:
    if not grounded or absf(p.y - deck) > .23 or absf(p.x) > 9. or absf(p.z-lip) > 12.:
        reset()
        return false
    if not tracking or p.distance_squared_to(previous) > .32*.32:
        leg = 0
        previous = p
        tracking = true
        return false
    var z0 := previous.z - lip
    var z := p.z - lip
    var in_gap := open > .72 and absf(p.x) < 1.28 and absf(previous.x) < 1.28
    previous = p
    if z0 <= 0. and z > 0.:
        leg = 1 if in_gap else 0
    elif z0 >= 0. and z < 0.:
        leg = 3 if in_gap and leg == 2 else 0
    if leg == 1 and z >= .52: leg = 2
    if leg == 3 and z <= -.75:
        reset()
        return true
    return false

