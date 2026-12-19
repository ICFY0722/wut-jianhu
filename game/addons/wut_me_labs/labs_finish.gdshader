shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
// Pigment and perspective, not a pasted skyline. "cinematic" belongs to
// the shared sky include. Direction and sky texture are bound at each blend.
uniform sampler2D sky_atlas : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 ink : source_color = vec4(.15,.22,.30,1.);
uniform vec3 sun_dir = vec3(-.63,.23,.725);
uniform float dusk = 0.;
uniform float night = 0.;
uniform int kind = 0;
varying vec3 world;
varying vec3 exterior;

float chalk(vec2 q) {
    vec3 x = fract(q.xyx*vec3(.1032,.1131,.1291));
    x += dot(x,x.yzx+29.61);
    return fract((x.x+x.y)*x.z);
}
float wash(vec2 p) {
    vec2 i=floor(p);
    vec2 t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(chalk(i),chalk(i+vec2(1.,0.)),t.x),
               mix(chalk(i+vec2(0.,1.)),chalk(i+vec2(1.)),t.x),t.y);
}
float cut_line(float a, float width, float aa) {
    return 1.-smoothstep(width-aa,width+aa+.001,abs(a));
}
void vertex() {
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    exterior=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 n=normalize(exterior);
    vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec2 axis=vec2(n.z,-n.x);
    axis=length(axis)>.05?normalize(axis):vec2(1.,0.);
    vec2 plane=vec2(dot(world.xz,axis),world.y);
    if(abs(n.y)>.78) {plane=world.xz;}
    vec2 pitch=max(fwidth(plane),vec2(.0001));
    vec3 pigment=ink.rgb*COLOR.rgb;
    vec3 bounce=vec3(.0);
    float rough=.82;
    float specular=.26;
    float metal=.015;
    if(kind==10){
        // Keyed low-contrast skyline beyond the playable fence. Vertex colors
        // define a limited painted palette. UV.y=0 wall, 2 window, 3 lamp.
        // No transparency or artificial depth; geometry supplies silhouettes.
        float mist=smoothstep(16.,282.,length(VERTEX));
        vec3 air=mix(vec3(.266,.381,.507),vec3(.579,.388,.307),dusk);
        air=mix(air,vec3(.043,.071,.151),night);
        float window=step(1.5,UV.y);
        float lit=step(2.9,UV.y)*(.121*dusk+.879*night);
        vec3 shade=mix(vec3(.76,.864,1.03),vec3(1.02,.984,.945),smoothstep(-.56,.31,dot(n,sun_dir)));
        vec3 drift=mix(pigment*shade,air,.13+.45*mist);
        pigment=mix(drift,vec3(.873,.498,.206),lit*.59);
        bounce=air*(.055+.207*mist)+lit*vec3(.376,.201,.074)*(1.-.53*mist);
        rough=.93-.24*window;
        specular=.17+.087*window;
    }else if(kind<4){
        // Window glass. One tight and one diffused reflection share a physically
        // consistent bearing. Warm rooms don't glow when the day setting is on.
        vec3 ray=normalize(reflect(-view,n));
        float edge=pow(1.-clamp(dot(n,view),0.,1.),3.);
        float lod=kind==2?3.36:(kind==1?1.35:1.89);
        vec3 visible;
        if(cinematic){visible=summer_light(sky_atlas,ray,sun_dir,dusk,night,lod);}
        else {visible=late_sky(summer_atlas(sky_atlas,sky_uv(ray),lod),ray,sun_dir,dusk);}
        float hedge=wash(ray.xz*13.1+plane*.017)*.084;
        vec3 orchard=mix(vec3(.027,.049,.058),vec3(.099,.169,.174),smoothstep(-.61,.10,ray.y-hedge));
        vec3 reflection=mix(orchard,visible,smoothstep(-.011,.11,ray.y-hedge));
        reflection=mix(reflection,vec3(.062,.107,.19),.792*night);
        float level=smoothstep(.43,15.34,world.y);
        float reflectivity=.19+.315*edge+.093*level+(kind==1?.084:0.);
        vec3 tint=mix(pigment*(.67+.405*level),reflection,reflectivity);
        vec2 aa=max(fwidth(UV),vec2(.0003));
        float detail=1.-smoothstep(.021,.136,max(aa.x,aa.y));
        vec2 dist=min(UV,1.-UV);
        float frame=max(cut_line(UV.x-.5,.007,aa.x),cut_line(UV.y-.246,.011,aa.y));
        frame=max(frame,max(cut_line(dist.x,.017,aa.x),cut_line(dist.y,.018,aa.y)));
        float shade=.739+.17*smoothstep(.0,.125,min(dist.x,dist.y))+.091*smoothstep(.01,.225,UV.y);
        float curtain=.949+.051*wash(plane*vec2(3.9,.142));
        shade*=curtain;
        if(kind==2){
            tint=mix(tint,vec3(.188,.278,.282),.364);
            float row=(1.-smoothstep(.028,.132,pitch.y))*cut_line(fract(world.y*3.437)-.5,.071,pitch.y*3.437);
            shade*=1.-row*.12;
        }
        if(kind==3){
            float glow=clamp(dusk*.319+night*.681,0.,1.);
            tint=mix(tint,vec3(.902,.513,.202)*curtain,.81*glow);
            bounce+=tint*glow*.608;
        }
        float pen=1.-detail*.51*frame;
        pigment=tint*mix(1.,shade,detail)*pen;
        bounce=(bounce+pigment*(.102+.083*dusk))*pen;
        rough=kind==2?.402:.214;
        specular=.433;
        metal=.164;
    }else if(kind==4){
        float light=.13*dusk+.87*night;
        pigment=mix(vec3(.317,.309,.293),vec3(1.,.678,.364),light)*COLOR.rgb;
        bounce=pigment*(.021+.237*dusk+night*1.088);
        rough=.437;
    }else{
        // Offset mortar bands and cool lower-edge patina. Fade details when the
        // projected joint width approaches the pixel footprint to avoid shimmer.
        vec2 scale=kind==6?vec2(3.49,12.26):kind==7?vec2(.908,1.89):kind==9?vec2(7.701,8.7):vec2(1.36,2.197);
        vec2 q=plane*scale;
        vec2 aa=max(fwidth(q),vec2(.0002));
        if(kind==6){q.x+=.5*mod(floor(q.y),2.);}
        vec2 dist=abs(fract(q+.5)-.5);
        float c=kind==6?.029:.012;
        vec2 joints=(1.-smoothstep(vec2(.002),vec2(c)+.65*aa,dist))*(1.-smoothstep(vec2(.072),vec2(.348),aa));
        float detail=1.-smoothstep(.132,.53,length(aa));
        float imperfection=(chalk(floor(q))-.5)*detail;
        float cloud=wash(plane*vec2(.42,.136))-.50;
        float drips=wash(plane*vec2(2.17,.094))-.5;
        float tooth=(wash(plane*32.4)-.5)*(1.-smoothstep(.008,.107,length(pitch)));
        float joint_weight=kind==6?.29:kind==7?.212:kind==9?.178:.085;
        float mark=1.-joint_weight*max(joints.x,joints.y);
        pigment*=mark*(1.+cloud*.067+drips*.049+tooth*.046+imperfection*(kind==6?.142:.057));
        float foot=smoothstep(.076,1.426,world.y);
        pigment*=mix(vec3(.759,.804,.837),vec3(1.),foot);
        if(cinematic){
            float grazing=1.-smoothstep(.0,.287,abs(dot(n,view)));
            float cool=smoothstep(-.4,.1,-dot(n,sun_dir));
            pigment*=mix(vec3(1.024,1.003,.965),vec3(.91,.947,1.039),cool*(1.-.35*night));
            pigment*=1.-.117*grazing;
            bounce=pigment*vec3(.012,.015,.026)*cool;
        }
        if(kind==8){rough=.607;metal=.094;}
        if(kind==9){rough=.712;specular=.327;}
    }
    ALBEDO=pigment;
    EMISSION=bounce;
    ROUGHNESS=rough;
    SPECULAR=specular;
    METALLIC=metal;
}
