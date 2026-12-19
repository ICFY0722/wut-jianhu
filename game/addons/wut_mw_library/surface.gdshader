shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_mw_library/sky_palette.gdshaderinc"
uniform int finish = 0;
uniform bool cinematic = true;
uniform float phase = 1.;
uniform float dark = 0.;
uniform vec3 sun_direction = vec3(-.82,.25,.5);
uniform vec3 anchor = vec3(0.,-20.,0.);
uniform vec3 foot_l = vec3(0.,-20.,0.);
uniform vec3 foot_r = vec3(0.,-20.,0.);
uniform vec2 foot_axis = vec2(0.,1.);
uniform sampler2D sky_image : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 p;
varying vec3 n;
float random2(vec2 s){
    vec3 q=fract(vec3(s.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float cloud(vec2 q){
    vec2 c=floor(q),u=fract(q);
    u=u*u*(3.-2.*u);
    return mix(mix(random2(c),random2(c+vec2(1.,0.)),u.x),mix(random2(c+vec2(0.,1.)),random2(c+vec2(1.,1.)),u.x),u.y);
}
float joints(vec2 grid,float w){
    vec2 aa=max(fwidth(grid),vec2(.0001));
    vec2 d=abs(fract(grid+.5)-.5);
    vec2 e=(1.-smoothstep(vec2(w*.55),vec2(w)+aa*.58,d))*(1.-smoothstep(vec2(.07),vec2(.30),aa));
    return max(e.x,e.y);
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 c=COLOR.rgb;
    float aw=length(fwidth(p));
    float far_fade=1.-smoothstep(.023,.165,aw);
    float grain=(cloud(p.xz*11.8+p.y/1.3)-.5)*far_fade;
    float wide=(cloud(p.xz*.25)-.5);
    ROUGHNESS=.81;
    SPECULAR=.35;
    if(finish==1){
        vec2 tiled=mat2(vec2(.972,-.235),vec2(.235,.972))*p.xz*1.72;
        tiled.x+=mod(floor(tiled.y),2.)*.5;
        float coarse=random2(floor(tiled));
        c*=.92+.075*(coarse-.5)+.24*wide+.09*grain;
        c*=1.-.22*joints(tiled,.011);
    } else if(finish==2) {
        c*=.92+.28*wide+grain*.14;
    } else if(finish==3){
        float moss=cloud(p.xz*1.03);
        c=mix(c*vec3(.52,.80,.80),c*vec3(1.10,1.04,.69),smoothstep(.16,.87,moss));
        c*=.92+grain*.29+wide*.24;
    } else if(finish==4){
        vec2 dir=vec2(n.z,-n.x);
        dir=length(dir)>.1?normalize(dir):vec2(1.,0.);
        vec2 w=vec2(dot(p.xz,dir),p.y);
        float paint=cloud(w*4.4);
        float weather=cloud(w*vec2(2.1,.31));
        c*=.93+.13*(paint-.5)*far_fade+.10*(weather-.5)+.05*wide;
        c*=mix(.73,1.,smoothstep(.08,1.9,p.y));
    } else if(finish==5){
        float streak=sin(dot(p.xz,vec2(.77,1.09))*4.+53.*p.y);
        c*=.85+grain*.13+.033*streak*far_fade;
        ROUGHNESS=.78;
    } else if(finish==6){
        vec3 eye=normalize(p-CAMERA_POSITION_WORLD);
        vec3 ray=reflect(eye,normalize(n));
        vec2 uv=vec2(fract(atan(ray.z,ray.x)/TAU+.7),clamp(.97-max(0.,asin(clamp(ray.y,-1.,1.)))*1.2,.0,1.));
        vec3 sky=cinematic ? west_palette(sky_image,normalize(ray),sun_direction,phase,dark,1.1) : texture(sky_image,uv,1.1).rgb;
        vec3 low=mix(vec3(.24,.32,.36),vec3(.22,.27,.30),cloud(ray.xz*12.+p.y*.10));
        float horizon=smoothstep(.015,.31,ray.y);
        vec3 reflected=mix(low,mix(sky,sky*vec3(1.02,.89,.81),phase*.38*(1.-dark)),horizon);
        float incidence=pow(1.-clamp(abs(dot(eye,n)),.0,1.),2.82);
        float trim=.61+.22*cloud(vec2(p.y*.6,p.x*.28+p.z*.31));
        vec3 pane=mix(c*trim,reflected,.19+.48*incidence);
        float sunbeam=pow(max(dot(ray,sun_direction),0.),210.);
        vec3 inner=c*vec3(.93,.70,.44);
        EMISSION=(pane*.22+sunbeam*vec3(.78,.46,.17))*(1.-dark*.47)+inner*dark*.20;
        c=pane*.89;
        ROUGHNESS=.30;
    } else if(finish==7){
        METALLIC=.56;
        ROUGHNESS=.31+.16*cloud(p.xz*3.1+p.y*.32);
        c*=.89+grain*.21;
        EMISSION=c*.085;
    } else if(finish==8){
        vec2 flow=p.xz*vec2(1.9,2.5);
        float waves=sin(flow.x+TIME*1.4+1.8*cloud(flow*.33))+sin(flow.y-TIME*1.2);
        NORMAL=normalize(NORMAL+vec3(.030*cos(waves*.93),.0,.034*sin(waves)));
        vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
        float rim=pow(1.-clamp(eye.y,0.,1.),2.5);
        c=mix(c*vec3(.48,.69,.79),vec3(.16,.29,.37),.42*rim);
        EMISSION=c*(.09+.035*waves);
        ROUGHNESS=.20;
    } else if(finish==9){
        c*=.83;
        EMISSION=c*(.17+.88*phase);
    }
    if(finish==1 || finish==2 || finish==3){
        vec3 d=p-anchor;
        float a=exp(-dot(d.xz,d.xz)*4.7-abs(d.y)*2.9);
        vec3 dl=p-foot_l, dr=p-foot_r;
        vec2 fx=foot_axis;
        vec2 fy=vec2(fx.y,-fx.x);
        float left = exp(-pow(dot(dl.xz,fx),2.)*38.-pow(dot(dl.xz,fy),2.)*100.-abs(dl.y)*9.);
        float right = exp(-pow(dot(dr.xz,fx),2.)*38.-pow(dot(dr.xz,fy),2.)*100.-abs(dr.y)*9.);
        c*=1.-clamp(.29*a+.34*max(left,right),.0,.63);
    }
    ALBEDO=c;
}
