shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/sky_color.gdshaderinc"
uniform vec4 color_tint : source_color = vec4(0.7,0.7,0.7,1.0);
uniform float rough = .82;
uniform float metal = .0;
uniform int surface_kind = 0; // 0 normal stone, 1 paving, 2 asphalt, 3 turf, 4 track, 5 roof, 6 bark, 7 glass
uniform sampler2D sky_atlas : source_color,filter_linear_mipmap,repeat_disable;
uniform vec3 east_sun = vec3(-.5,.23,.84);
uniform float dusk = .0;
uniform float night = .0;
varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 q) {
    vec3 p=fract(vec3(q.xyx)*vec3(.1031,.1033,.0973));
    p += dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float n21(vec2 p) {
    vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),u.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),u.x),u.y);
}
vec3 reflect_sky(vec3 w){
    if(cinematic && !wut_original_sky) return wut_atmosphere(sky_atlas,normalize(w),east_sun,dusk,night,2.6);
    vec2 p=sky_uv(w);
    vec3 s=textureLod(sky_atlas,p,2.6).rgb;
    vec3 warm=vec3(1.12,.61,.32);
    float gleam=max(0.,dot(w,east_sun));
    s=late_sky(s,w,east_sun,dusk);
    s+=warm*pow(gleam,72.)*(.18+.39*dusk);
    return mix(s,vec3(.085,.12,.238),night*.80);
}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 wn=normalize(world_normal);
    vec2 w=world_pos.xz;
    vec2 vertical=vec2(dot(w,vec2(.981,-.195)),world_pos.y);
    vec2 pp=mix(vertical,w,smoothstep(.50,.89,abs(wn.y)));
    float a=n21(pp*.91);
    float b=n21(pp*13.6);
    float c=n21(pp*47.2);
    c=mix(c,.50,smoothstep(.008,.052,length(fwidth(pp)))); // No crawling distant grain.
    vec3 base=color_tint.rgb*COLOR.rgb;
    float grain=(a-.50)*.085+(b-.5)*.037+(c-.5)*.036;
    if(surface_kind==1){
        vec2 uv = vec2(dot(w,vec2(.981,-.195)),dot(w,vec2(.195,.981)));
        vec2 t=vec2(uv.x/.91+mod(floor(uv.y/.45),2.)*.50,uv.y/.45);
        vec2 q=min(fract(t),1.-fract(t));
        vec2 aa=max(fwidth(t),vec2(.001));
        float grout=min(smoothstep(.013-aa.x,.021+aa.x,q.x),smoothstep(.014-aa.y,.022+aa.y,q.y));
        grout=mix(grout,1.,smoothstep(.083,.44,length(aa)));
        float tile=hash21(floor(t));
        base*= (.92+.12*tile)*mix(.73,1.,grout);
        base*=mix(vec3(.96,.99,1.03),vec3(1.06,1.019,.936),a);
    } else if(surface_kind==2) {
        grain+=(b-.5)*.145+(c-.5)*.073;
        float patch=smoothstep(.375,.566,n21(w*.008)+n21(w*.031)*.19);
        base=mix(base*.88,base*1.1,patch);
    } else if(surface_kind==3) {
        vec2 uv=vec2(dot(w,vec2(.981,-.195)),dot(w,vec2(.195,.981)));
        grain+=(a-.50)*.131+(b-.5)*.086+(c-.5)*.061;
        base*=mix(vec3(.81,.92,1.06),vec3(1.095,1.084,.777),n21(w*.058));
        grain+=.035*sin(uv.x*.55+uv.y*.20)*sin(uv.y*.30+uv.x*.13);
    } else if(surface_kind==4){
        grain+=(b-.5)*.113+(c-.5)*.268;
        base*=mix(vec3(.900,.85,.845),vec3(1.14,1.045,.9),n21(w*.039));
    } else if(surface_kind==5){
        grain+=(a-.5)*.084;
    } else if(surface_kind==6){
        grain+=(n21(vec2(vertical.x*19.,vertical.y*.75))-.5)*.26;
        base*=mix(vec3(.79,.77,.75),vec3(1.21,1.12,1.01),n21(world_pos.xz*3.21));
    } else if(surface_kind==7){
        vec3 view_w=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
        vec3 n=wn;
        if(dot(view_w,n)<0.)n=-n;
        vec3 ray=normalize(reflect(-view_w,n));
        float fres=pow(1.-max(.0,dot(n,view_w)),4.0);
        vec3 scenery=reflect_sky(ray);
        float dark= smoothstep(-1.3,8.5,world_pos.y);
        base=mix(base*vec3(.56,.66,.71),scenery,clamp(.21+.50*fres+.14*dark,.14,.78));
        base*=.91+.12*n21(vertical*vec2(2.1,.22));
        EMISSION=base*(.057+night*.081);
    }
    float foot=smoothstep(.02,.89,world_pos.y);
    if(surface_kind==0 && abs(wn.y)<.55)base*=mix(.87,1.,foot);
    ALBEDO=base*(1.+grain);
    ROUGHNESS=rough;
    METALLIC=metal;
    SPECULAR=surface_kind==7?.43:.25;
}
