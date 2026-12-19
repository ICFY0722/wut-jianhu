shader_type spatial;
render_mode unshaded,cull_back,fog_disabled;
#include "res://shaders/sky_color.gdshaderinc"
uniform sampler2D mirror:filter_linear,repeat_disable;
uniform sampler2D sky_image:source_color,filter_linear_mipmap,repeat_disable;
uniform bool active=false;
uniform bool test_pond=false;
uniform float dusk=0.;
uniform float night=0.;
uniform vec3 sun_direction=vec3(-.818,.292,.5);
varying vec3 world_pos;
float grain(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1376,.1312,.1174));
    v+=dot(v,v.zxy+25.91);
    return fract((v.x+v.y)*v.z);
}
float ribbon(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p); f=f*f*(3.-2.*f);
    return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),
               mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec3 eye=CAMERA_POSITION_WORLD-world_pos;
    float dist=max(.01,length(eye));eye/=dist;
    vec2 p=world_pos.xz;
    // Two crossed wave trains. Fade high frequencies before they shimmer at the horizon.
    float aa=1.-smoothstep(.061,.713,max(length(dFdx(p)),length(dFdy(p))));
    float a=ribbon(vec2(p.x*.51+p.y*.23,p.y*1.89)+vec2(.08,-.24)*TIME);
    float b=ribbon(vec2(p.y*.62-p.x*.26,p.x*2.01)+vec2(.063,.274)*TIME);
    float stroke=ribbon(p*vec2(1.13,6.39)+vec2(a*2.12,b-TIME*.45));
    stroke=mix(.5,stroke,aa);
    float reach=clamp(1.-eye.y,0.,1.);
    float fresnel=.24+.65*pow(reach,2.26);
    vec2 n=(vec2(a,b)-.5)*mix(.138,.047,smoothstep(10.,100.,dist));
    n+=vec2(.07,.04)*(stroke-.5);
    vec3 dir=reflect(-eye,normalize(vec3(n.x,1.,n.y)));
    vec3 dye=summer_light(sky_image,dir,sun_direction,dusk,night,1.44);
    if(!cinematic)dye=late_sky(textureLod(sky_image,sky_uv(dir),1.44).rgb,dir,sun_direction,dusk);
    vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
    vec2 warp=(n*vec2(.109,.179)+vec2(.0008,.0042)*(stroke-.5))*mix(1.,.45,smoothstep(24.,96.,dist));
    vec2 coord=clamp(uv+warp,vec2(.002),vec2(.998));
    vec3 image=active?texture(mirror,coord).rgb:dye;
    vec3 deep=test_pond?vec3(.072,.163,.135):vec3(.025,.224,.262);
    vec3 shallows=test_pond?vec3(.159,.289,.207):vec3(.047,.334,.326);
    vec3 pool=mix(deep,shallows,.19+.42*a+.33*(1.-reach));
    pool=mix(pool,pool*vec3(.639,.482,.811)+vec3(.031,.027,.055),dusk);
    vec3 surface=mix(pool,image*vec3(.945,.977,1.),fresnel);
    // Warm threads follow the sun and the local normal, not the screen.
    float stripe=pow(max(0.,dot(normalize(dir.xz+vec2(.0001)),normalize(sun_direction.xz))),54.);
    float hotspot=pow(max(0.,dot(dir,sun_direction)),143.);
    float lines=(1.-smoothstep(.027,.107,abs(sin(p.y*8.1+p.x*1.35+TIME*.87+a*4.8+b*2.09))))*aa;
    float sparkle=smoothstep(.598,.798,.58*stroke+.42*a);
    float line_light=lines*step(.461,stroke)*.37;
    vec3 light_hue=mix(vec3(.871,1.,1.188),vec3(1.855,.931,.414),dusk);
    surface+=light_hue*(hotspot*(.184+1.127*sparkle)+stripe*(.084+line_light+.41*sparkle));
    surface+=vec3(.051,.092,.108)*lines*smoothstep(.37,.72,b);
    vec3 moon=mix(vec3(.004,.023,.069),image*vec3(.44,.671,1.),.44+.37*fresnel);
    moon+=vec3(.34,.57,.931)*stripe*(.1+sparkle*.29+line_light);
    ALBEDO=mix(surface,moon,night);
}
