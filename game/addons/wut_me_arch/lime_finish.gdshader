shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
// The close photo shows a square grid, not East06's running brick bond.
// Fade joints and microvariegation before they become moving screen-space lines.
uniform sampler2D sky_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 pigment : source_color = vec4(.65,.61,.52,1.);
uniform vec3 sun_dir = vec3(-.63,.23,.725);
uniform float dusk=0.;
uniform float night=0.;
uniform int kind=0;
varying vec3 site_pos;
varying vec3 outward;
void vertex(){
    site_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float tile_noise(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1093,.1327,.1099));
    v+=dot(v,v.yzx+31.537);
    return fract(v.z*(v.x+v.y));
}
void fragment(){
    vec3 n=normalize(outward);
    vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 coat=pigment.rgb*COLOR.rgb;
    vec3 glow=vec3(0.);
    float warm=smoothstep(-.29,.63,dot(n,sun_dir));
    float rough=.73;
    float metal=.021;
    float sheen=.24;
    if(kind==0){
        vec2 tangent=vec2(n.z,-n.x);
        tangent=length(tangent)<.01?vec2(1.,0.):normalize(tangent);
        vec2 p=abs(n.y)>.81?site_pos.xz:vec2(dot(tangent,site_pos.xz),site_pos.y);
        vec2 q=p*10.;
        vec2 aa=max(fwidth(q),vec2(.0003));
        vec2 dist=abs(fract(q+.5)-.5);
        vec2 joint=(1.-smoothstep(vec2(.019)-aa*.48,vec2(.019)+aa*.48,dist))*(1.-smoothstep(vec2(.15),vec2(.64),aa));
        float texture_scale=1.-smoothstep(.214,.655,max(aa.x,aa.y));
        float drift=(tile_noise(floor(q))-.5)*texture_scale;
        float grout=max(joint.x,joint.y);
        coat*=(1.+drift*.067)*(1.-grout*.365);
        coat*=mix(vec3(.81,.833,.862),vec3(1.),smoothstep(.16,1.32,site_pos.y));
        if(cinematic){
            coat*=mix(vec3(.858,.944,1.049),vec3(1.021,1.012,.966),warm);
            glow+=vec3(.011,.016,.021)*(1.-warm)*(1.-.824*night);
        }
        rough=.596+.117*grout+.052*drift;
    }else{
        vec3 ray=normalize(reflect(-view,n));
        float rim=pow(1.-clamp(dot(n,view),0.,1.),3.);
        vec3 sky=cinematic?summer_light(sky_atlas,ray,sun_dir,dusk,night,2.1):
            late_sky(summer_atlas(sky_atlas,sky_uv(ray),2.1),ray,sun_dir,dusk);
        vec3 mirror=mix(vec3(.014,.048,.048),min(sky,vec3(1.07)),smoothstep(-.03,.156,ray.y));
        mirror=mix(mirror,vec3(.026,.057,.098),.832*night);
        // A low-contrast lighter transom preserves the dark blue lettering above the white name.
        float upper=smoothstep(3.29,3.405,site_pos.y);
        coat=mix(coat*.457,vec3(.433,.516,.479),upper);
        float response=.098+rim*.258;
        glow=mirror*response+coat*(.061+.092*dusk+.031*night);
        glow+=vec3(.031,.041,.046)*upper*(1.-.65*night);
        rough=.205+.083*upper;
        metal=.194;
        sheen=.391;
    }
    ALBEDO=coat;
    EMISSION=glow;
    ROUGHNESS=rough;
    METALLIC=metal;
    SPECULAR=sheen;
}
