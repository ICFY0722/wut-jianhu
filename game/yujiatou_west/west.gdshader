shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/sky_color.gdshaderinc"
uniform sampler2D crown_field: filter_linear_mipmap,repeat_disable;
// Vertices carry original linear colour. The horizon and window reflection use the same sky.
uniform sampler2D sky_image: source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D ambient_field: filter_linear_mipmap,repeat_disable;
uniform vec2 metric_offset;
uniform vec2 metric_size;
uniform vec3 sun_direction;
uniform vec3 anchor;
uniform vec3 foot_l;
uniform vec3 foot_r;
uniform vec2 foot_axis;
uniform float dusk=0.;
uniform float night=0.;
uniform bool warm_grade=true;
uniform int finish=0;
varying vec3 p;
varying vec3 norm;
float hash(vec2 uv){
    vec3 q=fract(uv.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float brush(vec2 uv){
    vec2 a=floor(uv);
    vec2 h=fract(uv);
    h=h*h*(3.-2.*h);
    return mix(mix(hash(a),hash(a+vec2(1.,0.)),h.x),
               mix(hash(a+vec2(0.,1.)),hash(a+1.),h.x),h.y);
}
float edge_strip(vec2 uv,float width){
    vec2 aa=max(fwidth(uv),vec2(.0004));
    vec2 s=abs(fract(uv+.5)-.5);
    vec2 gap=(1.-smoothstep(vec2(.002),vec2(width)+aa*.69,s))*(1.-smoothstep(vec2(.08),vec2(.54),aa));
    return max(gap.x,gap.y);
}
float sole(vec3 foot) {
    vec2 delta=p.xz-foot.xz;
    vec2 uv=vec2(dot(delta,foot_axis),dot(delta,vec2(foot_axis.y,-foot_axis.x)));
    float height=max(0.,foot.y-p.y-.048);
    return exp(-min(44.,(uv.x*uv.x*39.+uv.y*uv.y*112.)/(1.+height*3.)+height*10.));
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 base=COLOR.rgb;
    vec3 n=normalize(norm);
    vec3 eye=normalize(p-CAMERA_POSITION_WORLD);
    float near_detail=1.-smoothstep(7.,32.,length(VERTEX));
    vec2 wall=vec2(abs(n.z)>.64?p.x:p.z,p.y);
    vec2 st=abs(n.y)>.72?p.xz:wall;
    float stroke=brush((st+1.)*vec2(.724,2.67))-.5;
    float grain=(brush(st*43.)-.5)*near_detail;
    float sunset=dusk*(1.-night);
    float ao=texture(ambient_field,(p.xz-metric_offset)/metric_size).r;
    if(finish==0){
        // Lime-washed ochre with brush variation and gentle darkening under the cornice.
        base*=1.+.052*stroke+.06*grain+.027*(brush(st*4.8)-.5);
        float overhang=smoothstep(18.85,20.46,p.y)*(1.-smoothstep(20.46,20.5,p.y));
        base*=1.-.125*overhang;
    }else if(finish==1){
        vec2 coursing=st*vec2(1.14,1.86);
        coursing.x+=.5*mod(floor(coursing.y),2.);
        base*=.974+.089*(hash(floor(coursing))-.5)+.074*grain+.051*stroke;
        base*=1.-.26*edge_strip(coursing,.012);
        // Pale edge-catching mortar rather than uniformly wet stone.
        base+=vec3(.026,.021,.018)*edge_strip(coursing+vec2(0.,.019),.011);
    }else if(finish==2){
        float patches=brush(st*.267)*.566+brush(st*.67)*.308+brush(st*2.97)*.126;
        base*=mix(vec3(.57,.79,1.01),vec3(1.117,1.093,.788),smoothstep(.22,.83,patches));
        base*=.965+.145*grain+.07*stroke;
    }else if(finish==3){
        base*=.92+.14*grain+.066*stroke+.127*(brush(st*.17)-.5);
    }else if(finish==4 || finish==9){
        vec2 block=wall*(finish==4?vec2(.907,2.53):vec2(3.21,8.66));
        block.x+=.5*mod(floor(block.y),2.);
        vec2 offset=vec2(.0,.015);
        base*=.991+.071*(hash(floor(block))-.5)+grain*.135;
        base+=vec3(.023,.022,.018)*edge_strip(block+offset,.01);
        base*=1.-.253*edge_strip(block,.015);
        base*=.83+.17*smoothstep(.06,1.86,p.y);
    }else if(finish==5){
        vec3 r=reflect(eye,n);
        vec2 cell=floor(wall*vec2(.294,.271));
        float seed=hash(cell);
        r.y+=(seed-.5)*.019;
        vec3 sky=cinematic?summer_light(sky_image,r,sun_direction,dusk,night,1.07):late_sky(texture(sky_image,sky_uv(r),1.02).rgb,r,sun_direction,dusk);
        float canopy=brush(r.xz*31.+p.xz*.118);
        vec3 dark=mix(vec3(.04,.068,.101),vec3(.181,.295,.337),canopy);
        float horizon=smoothstep(-.033,.267,r.y);
        sky=mix(dark,sky,horizon);
        float edge=pow(1.-clamp(dot(-eye,n),0.,1.),3.2);
        float glint=pow(max(dot(sun_direction,r),.0),179.);
        float blind=step(UV.x,.119+.275*seed)+step(.907,UV.x);
        float rolled=smoothstep(.1,.84,fract(seed*11.231));
        float rail=.096+.37*rolled;
        float shade=1.-smoothstep(rail-.004,rail+.006,UV.y);
        float wrinkle=.91+.079*sin(UV.x*107.0+seed*5.02);
        vec3 curtain=vec3(.45,.407,.349)*wrinkle;
        vec3 curtains=mix(base,curtain,blind*.29);
        curtains=mix(curtains,vec3(.314,.287,.247)*wrinkle,shade*.51);
        curtains*=.727+smoothstep(.004,.19,UV.y)*.273;
        base=mix(curtains*(.742+.22*seed),sky,.208+.298*edge+.119*horizon);
        vec3 windows=vec3(1.29,.716,.333)*smoothstep(.78,.897,seed)*(1.-.39*blind);
        EMISSION=mix(base*.175+sky*(.082+.186*edge)+glint*vec3(.98,.597,.217)+windows*sunset,
                     vec3(.009,.024,.066)+windows*.882,night);
        base*=1.-.6*night;
    }else if(finish==6){
        base*=.942+.23*(brush(vec2((p.x+p.z)*8.54,p.y*1.012))-.5);
    }else if(finish==7){
        EMISSION=base*(.058+dusk*1.132+night*.641);
    }else if(finish==8){
        base*=.991+.035*stroke;
    }else if(finish==10){
        vec2 tile=p.xz*vec2(4.1,3.1);
        tile.x+=.5*mod(floor(tile.y),2.);
        base*=.973+.113*(hash(floor(tile))-.5)-.179*edge_strip(tile,.032);
    }else if(finish==11){
        base*=.996+.154*grain+.069*stroke;
        if(abs(n.y)>.87&&p.y>1.6){
            base*=1.-.116*edge_strip(st*1.021,.008);
        }
    }else if(finish==12){
        vec3 r=reflect(eye,n);
        float shine=pow(max(0.,dot(r,sun_direction)),66.);
        base*=.834+.17*smoothstep(-.3,.611,r.y)+.038*stroke;
        EMISSION=vec3(1.35,.849,.476)*shine*(1.-night)+base*.038;
    }else if(finish==13){
        // Resilient track, fine ochre granules and a broader laid-rubber tonal variation.
        base*=.957+.23*grain+.127*(brush(st*.371)-.5);
        base*=1.-.08*edge_strip(st*vec2(.31,.134),.003);
    }else if(finish==14){
        base*=.995+.157*grain+.055*stroke;
    }else if(finish==15){
        float nap=brush(st*vec2(.39,4.38));
        base*=.975+.12*(nap-.5)+.21*grain+.085*(brush(st*.36)-.5);
        EMISSION=base*.047*(1.-night);
    }else if(finish==16){
        vec3 r=reflect(eye,normalize(n+vec3(.012*grain,0.,.005*stroke)));
        vec3 heaven=cinematic?summer_light(sky_image,r,sun_direction,dusk,night,1.27):late_sky(texture(sky_image,sky_uv(r),1.34).rgb,r,sun_direction,dusk);
        float glint=pow(max(dot(r,sun_direction),0.),133.);
        float edge=pow(1.-clamp(dot(-eye,n),0.,1.),3.);
        base=mix(base*.62,heaven*.33,.42+.33*edge);
        EMISSION=((.066+.103*edge)*heaven+vec3(.93,.53,.19)*glint)*(1.-.83*night);
    }
    if((finish>=1 && finish<=3) || (finish>=13 && finish<=16)){
        // Sample the generated canopy map toward the actual sun. No dapple on facades or at midnight.
        vec2 travel=sun_direction.xz*min(13.,4.12/max(.20,sun_direction.y));
        vec2 cst=(p.xz+travel-metric_offset)/metric_size;
        float canopy=texture(crown_field,cst).r;
        float flecks=brush(.38*p.xz+vec2(.19,2.91))*.51+brush(p.xz*1.469)*.34+.15*brush(p.xz*4.257);
        float shape=smoothstep(.3,.627,flecks)*canopy*(1.-night)*(cinematic?.31:.105);
        base*=mix(vec3(1.),vec3(.384,.57,.864),shape);
        if(cinematic){EMISSION+=base*vec3(.083,.039,.009)*(1.-smoothstep(.29,.53,flecks))*canopy*sunset;}
    }
    if((finish>=1 && finish<=3) || (finish>=13 && finish<=16)){
        base*=mix(vec3(.427,.56,.729),vec3(1.),ao);
    }
    vec3 delta=p-anchor;
    if(dot(delta,delta)<4.1&&n.y>.4&&delta.y<.224){
        float spread=exp(-dot(delta.xz,delta.xz)*4.43-max(0.,-delta.y)*3.1);
        float weight=clamp(.431*spread+.59*(sole(foot_l)+sole(foot_r)),0.,.91);
        base*=mix(vec3(1.),vec3(.212,.205,.34),weight);
    }
    ALBEDO=base;
    ROUGHNESS=.87;
}
void light(){
    // Broad half-tones, a narrow cel transition and a little red bounce on the sunlit eaves.
    float lambert=max(0.,dot(NORMAL,LIGHT));
    float shaping=.16*smoothstep(.02,.097,lambert)+.71*lambert+.13*smoothstep(.53,.624,lambert);
    float d=warm_grade?mix(lambert,shaping,.604):lambert;
    vec3 tint=warm_grade?mix(vec3(.796,.879,1.039),vec3(1.069,1.017,.945),smoothstep(.0,.347,lambert)):vec3(1.);
    DIFFUSE_LIGHT+=LIGHT_COLOR*(ATTENUATION*d/PI)*tint;
}

