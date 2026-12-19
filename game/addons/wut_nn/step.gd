extends "res://scripts/sound.gd"
var street:=PackedByteArray()
func setup(player:CharacterBody3D,layout:Dictionary)->void:
    if layout.modes.plans[1].z==-462.:
        street=FileAccess.get_file_as_bytes("res://addons/wut_nn/street_step.dat")
        assert(street.size()==544*576)
    super.setup(player,layout)
func terrain(pos:Vector3)->int:
    if not street.is_empty() and pos.z < -312.5 and pos.z>=-568. and pos.x> -7.4 and pos.x<=121.25:
        var i:=floori((pos.x+32.)*2.)
        var j:=floori((pos.z+568.)*2.)
        var sample:int=street[i+544*j]
        # Retain the original dorm steps and pavements, even where the road overlay ends.
        if sample<128 or pos.z< -330.:return sample
    return super.terrain(pos)
