extends Node
## All sources are generated offline. Positions use the same metre grid as the guide.
const TRACKS := {
    "garden":preload("res://art/audio/garden.ogg"),
    "water":preload("res://art/audio/water.ogg"),
    "summer":preload("res://art/audio/summer.ogg"),
    "grass0":preload("res://art/audio/grass0.ogg"),
    "grass1":preload("res://art/audio/grass1.ogg"),
    "stone0":preload("res://art/audio/stone0.ogg"),
    "stone1":preload("res://art/audio/stone1.ogg"),
    "rubber":preload("res://art/audio/rubber.ogg"),
    "land":preload("res://art/audio/land.ogg"),
    "chime":preload("res://art/audio/chime.ogg")
}
var actor
var grid: PackedByteArray
var plan: Dictionary
var loops := {}
var voices: Array[AudioStreamPlayer]=[]
var voice := 0
var stride := 0
var enabled := true
var score := true
var quiet := false
var water_mix := 0.0
# Local indoor wetness, zero outside. The music and mute controls remain untouched.
var room_mix := 0.0
var step_count := 0
var land_count := 0
var rubber_count:=0
var ridges:Array=[]
var current_ridge:=-1
var park_grid:PackedByteArray
var park_plan:Dictionary
var sample_last := ""
var random := RandomNumberGenerator.new()

func setup(player: CharacterBody3D, layout: Dictionary) -> void:
    actor=player
    plan=layout.modes.plan
    ridges=layout.modes.ridges
    if layout.modes.has("park"):
        park_plan=layout.modes.park
        park_grid=FileAccess.get_file_as_bytes("res://world/park_ground.dat")
    grid=FileAccess.get_file_as_bytes("res://world/ground.dat")
    assert(grid.size()==int(plan.width*plan.height*4))
    actor.footstep.connect(_footstep)
    actor.landed.connect(_land)
    for key in ["garden","water","summer"]:
        var channel:=AudioStreamPlayer.new()
        var song:AudioStreamOggVorbis=TRACKS[key]
        song.loop=true
        channel.stream=song
        channel.name=key
        channel.volume_db=-80.
        add_child(channel)
        loops[key]=channel
        channel.play()
    for i in 5:
        var channel:=AudioStreamPlayer.new()
        add_child(channel)
        voices.append(channel)

func terrain(pos: Vector3) -> int:
    if actor!=null and (actor.position-pos).length_squared()<.032 and actor.in_link():return 127
    if (pos.x< -386. and pos.z>310.) or (pos.x< -650. and pos.z>110.):
        if park_grid.is_empty():return 127
        var pw:=int(park_plan.width*2)
        var u:=clampi(floori((pos.x-park_plan.x)*2.),0,pw-1)
        var v:=clampi(floori((pos.z-park_plan.z)*2.),0,int(park_plan.height*2)-1)
        return park_grid[u+v*pw]
    var w:=int(plan.width*2)
    var x:=clampi(floori((pos.x-plan.x)*2.),0,w-1)
    var y:=clampi(floori((pos.z-plan.z)*2.),0,int(plan.height*2)-1)
    return grid[x+y*w]

func _physics_process(_delta:float)->void:
    var next:=-1
    if actor.is_on_floor() and actor.position.y>.009 and actor.position.y<.096:
        var at:=Vector2(actor.position.x,actor.position.z)
        for i in ridges.size():
            var r:Array=ridges[i]
            var offset:Vector2=(at-Vector2(r[0],r[1])).rotated(r[2])
            if absf(offset.x)<r[3] and absf(offset.y)<r[4]:
                next=i
                break
    if next!=current_ridge:
        current_ridge=next
        if next>=0 and actor.moving_speed>1.:
            rubber_count+=1
            _sound("rubber",-13.6+smoothstep(2.5,6.,actor.moving_speed)*2.8,random.randf_range(.89,1.03))

func _process(delta: float) -> void:
    var d:=float(terrain(actor.position)&127)*.5
    var t:=1.0-exp(-3.6*delta)
    water_mix=lerpf(water_mix,1.0-smoothstep(1.0,20.,d),t)
    var bed:=.32 if quiet else 1.0
    var outdoors:=1.0-.67*room_mix
    _fade(loops.garden,.191*bed*(1.-water_mix*.33)*outdoors,t)
    _fade(loops.water,.18*bed*water_mix*outdoors,t)
    _fade(loops.summer,.139*bed if score else 0.0,t)

func _fade(node: AudioStreamPlayer, level: float, t: float) -> void:
    var v:=lerpf(node.volume_linear,level if enabled else 0.,t)
    node.volume_linear=maxf(.00001,v)

func _sound(key: String, gain_db: float, rate: float) -> void:
    if not enabled: return
    var player:=voices[voice]
    voice=(voice+1)%voices.size()
    player.stream=TRACKS[key]
    player.pitch_scale=rate
    player.volume_db=gain_db
    player.play()
    sample_last=key

func _footstep(speed: float) -> void:
    if speed<.12 or current_ridge>=0: return
    var soft:bool=room_mix<.06 and terrain(actor.position)>=128
    var key:=("grass" if soft else "stone")+str(stride)
    stride=1-stride
    step_count+=1
    var fast:=smoothstep(2.55,6.05,speed)
    _sound(key,-12.6+2.25*fast+1.26*room_mix,random.randf_range(.94,1.045)+fast*.033+.059*room_mix)

func _land() -> void:
    land_count+=1
    _sound("land",-10.0,random.randf_range(.88,1.0))

func chime() -> void:
    _sound("chime",-15.0,1.0)

func mute(value: bool) -> void:
    enabled=not value
    if value:
        for channel in voices: channel.stop()
        for channel in loops.values(): channel.volume_db=-100.0
