extends RefCounted
## Scene-linear HDR is compressed by Environment's filmic curve first. This
## small LUT works in display colour and never processes the HUD or captions.
## The centre of each texel maps to its exact sRGB sampling coordinate.
const EDGE := 25

static func grade(c:Vector3) -> Vector3:
    var value:=c.dot(Vector3(.2126,.7152,.0722))
    var range_rgb:=maxf(c.x,maxf(c.y,c.z))-minf(c.x,minf(c.y,c.z))
    var colour_safe:=1.-.70*smoothstep(.16,.59,range_rgb)
    # Cool the dense mids, keep the toe faintly violet. Sunlight on yellow
    # stone rolls into cream; the brightest lamp cores can still reach white.
    var shade:=(1.-smoothstep(.23,.59,value))*colour_safe
    var warmth:=smoothstep(.46,.92,value)*(1.-smoothstep(.89,1.,value))*colour_safe
    var black:=1.-smoothstep(.03,.24,value)
    var result:=c+Vector3(.011,.008,.024)*black
    result+=Vector3(-.012,.004,.026)*shade*minf(value*6.,1.)
    result+=Vector3(.030,.008,-.019)*warmth
    var shoulder:=smoothstep(.70,1.,value)
    result=result.lerp(Vector3.ONE*value,.082*shoulder)
    return result.clamp(Vector3.ZERO,Vector3.ONE)

static func build() -> ImageTexture3D:
    var slices:Array[Image]=[]
    for b in EDGE:
        var layer:=Image.create_empty(EDGE,EDGE,false,Image.FORMAT_RGBAH)
        for g in EDGE:
            for r in EDGE:
                var v:=grade((Vector3(r,g,b)+Vector3.ONE*.5)/float(EDGE))
                layer.set_pixel(r,g,Color(v.x,v.y,v.z))
        slices.append(layer)
    var lut:=ImageTexture3D.new()
    if lut.create(Image.FORMAT_RGBAH,EDGE,EDGE,EDGE,false,slices)!=OK:
        push_warning("Could not create V5 film LUT; keeping filmic tonemapping.")
        return null
    return lut
