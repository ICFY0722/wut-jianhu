shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/sky_color.gdshaderinc"
uniform sampler2D sky_image : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun_direction=vec3(.65,.65,.39);
uniform float dusk=0.;
uniform float night=0.;
uniform bool crystal=false;
varying vec3 wp;
varying vec3 outward;

float pick(vec2 p) {
    vec3 r=fract(p.xyx*vec3(.111,.081,.131));
    r+=dot(r,r.yzx+32.11);
    return fract((r.x+r.y)*r.z);
}
float seam(float x, float width){
    float dx=max(fwidth(x),.0001);
    float d=abs(fract(x+.5)-.5);
    return (1.-smoothstep(width*.6,width+dx*.65,d))*(1.-smoothstep(.29,.97,dx));
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 normal=normalize(outward);
    vec3 incident=normalize(wp-CAMERA_POSITION_WORLD);
    vec3 ray=reflect(incident,normal);
    float dist=length(wp-CAMERA_POSITION_WORLD);
    vec3 sky;
    if (cinematic) sky=summer_light(sky_image,ray,sun_direction,dusk,night,1.2);
    else sky=late_sky(textureLod(sky_image,sky_uv(ray),.82).rgb,ray,sun_direction,dusk);
    float light=max(dot(normal,sun_direction),.0);
    float sun=pow(max(0.,dot(normalize(ray),sun_direction)),163.);
    float fresnel=pow(clamp(1.+dot(incident,normal),.0,1.),3.);
    float lift=smoothstep(16.,212.,wp.y);
    vec3 color;
    vec3 lamps=vec3(0.);
    if(crystal){
        vec3 tr=vec3(UV,1.-UV.x-UV.y);
        float edge=min(min(tr.x,tr.y),tr.z);
        float silver=1.-smoothstep(0.,fwidth(edge)+.003,edge);
        color=COLOR.rgb*(.65+.54*light)+sky*(.112+.21*fresnel);
        color=mix(color,vec3(.92,.75,.86)*COLOR.rgb+.239*sky,dusk*.43);
        color+=vec3(.157,.18,.21)*silver+vec3(.97,.81,.62)*sun*2.;
        float hot=pow(max(.0,dot(normal,normalize(vec3(-.64,-.48,.39)))),20.);
        lamps=COLOR.rgb*(.16+.19*silver)+vec3(1.,.84,.59)*(.67*silver+.96*hot);
    }else{
        float layer=(wp.y-11.1)/4.1;
        float u=UV.x;
        vec2 pane=floor(vec2(u,layer));
        float shade=pick(pane);
        float room=pick(vec2(floor((u+floor(layer)*3.)/2.63),floor(layer)));
        float wall=seam(u,.037);
        float band=seam(layer,.047);
        float sky_mask=.066+.19*lift+.144*fresnel;
        float section=step(40.,mod(u,80.));
        color=COLOR.rgb*(.45+.216*light+.27*lift+.074*shade);
        color=mix(color,sky,sky_mask);
        color*=1.-band*.39;
        color+=vec3(.062,.09,.12)*wall+vec3(.86,.64,.51)*sun;
        color=mix(color,color*vec3(.77,.74,.96)+sky*vec3(.11,.03,.03),dusk*.72);
        vec3 warmth=mix(vec3(1.22,.73,.34),vec3(.68,1.,1.12),smoothstep(.34,.72,shade));
        lamps=warmth*smoothstep(.929,.978,room)*(1.-wall*.66)*(1.-band*.83);
        lamps+=vec3(.058,.119,.17)*wall*section;
        lamps+=vec3(.032,.041,.064)*section;
    }
    vec3 air=mix(vec3(.50,.69,.97),vec3(.91,.49,.42),dusk);
    color=mix(color,color*vec3(.148,.173,.239),night);
    air=mix(air,vec3(.058,.089,.174),night);
    float haze=(1.-exp(-dist*.00094))*(.91-.35*lift);
    color=mix(color,air,haze);
    ALBEDO=color+lamps*(.33*dusk+.82*night);
}
