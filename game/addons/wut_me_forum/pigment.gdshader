shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
// The light vectors, tilt and atlas are shared with the East street scene.
// Glints live in world space, separate from the moon/sun. Thin brick joints 
// disappear below a pixel instead of turning into moving horizontal stripes.
uniform sampler2D sky_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 pigment : source_color = vec4(.59,.55,.49,1.);
uniform vec3 sun_dir = vec3(-.63,.23,.725);
uniform float dusk = 0.;
uniform float night = 0.;
uniform int kind = 0;
varying vec3 wall;
varying vec3 orientation;
void vertex(){
    wall=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    orientation=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float cell_noise(vec2 pos) {
    vec3 p=fract(pos.xyx*vec3(.10531,.09311,.09838));
    p+=dot(p,p.yzx+31.05);
    return fract((p.x+p.y)*p.z);
}
float paper(vec2 p) {
    vec2 cell=floor(p);
    vec2 s=fract(p); s=s*s*(3.-2.*s);
    return mix(mix(cell_noise(cell),cell_noise(cell+vec2(1.,0.)),s.x),
               mix(cell_noise(cell+vec2(0.,1.)),cell_noise(cell+vec2(1.)),s.x),s.y);
}
float seam(float d,float width,float footprint) {
    float f=max(footprint,.001);
    float coverage=1.-smoothstep(width-.47*f,width+.47*f,abs(fract(d+.5)-.5));
    return coverage*(1.-smoothstep(.28,.84,f));
}
void fragment() {
    vec3 n=normalize(orientation);
    vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec2 along=vec2(n.z,-n.x);
    vec2 map=abs(n.y)>.86?wall.xz:vec2(dot(wall.xz,normalize(along+vec2(.000001))),wall.y);
    vec3 coat=pigment.rgb*COLOR.rgb;
    float warm=clamp(dot(n,sun_dir)*.91+.05,0.,1.);
    float fleck=paper(map*vec2(.49,.93));
    float stains=paper(map*vec2(2.316,.23));
    vec3 glare=vec3(0.);
    float gloss=.24;
    float metal=.011;
    float roughness=.84;
    if(kind==1) {
        // Blue-green enamel. Keep darker vertical ceramic sides; only a restrained
        // directional reflection from the painted sky, never an unoccluded sun disc.
        vec3 ray=normalize(reflect(-view,n));
        vec2 uv=sky_uv(ray);
        vec3 cloud=summer_atlas(sky_atlas,uv,2.4);
        if(cinematic){cloud=summer_light(sky_atlas,ray,sun_dir,dusk,night,2.4);}
        else {cloud=late_sky(cloud,ray,sun_dir,dusk);}
        cloud=mix(min(cloud,vec3(1.14)),vec3(.043,.084,.171),night);
        float rim=pow(1.-max(0.,dot(view,n)),3.);
        float up=smoothstep(.06,.66,ray.y);
        coat*=mix(.93,1.09,fleck);
        coat*=mix(vec3(.91,.962,1.03),vec3(1.06,1.015,.948),warm);
        glare=cloud*(.014+.076*rim)*up*(.4+.6*max(0.,n.y));
        roughness=.362+.061*stains;gloss=.41;metal=.108;
    } else {
        if(kind==0 || kind==2){
            vec2 pitch=kind==0?vec2(.218,.077):vec2(.27,.091);
            vec2 q=map/pitch;
            vec2 footprint=fwidth(q);
            float offset=.5*mod(floor(q.y),2.);
            float joints=max(seam(q.y,.061,footprint.y),
                       seam(q.x+offset,.039,footprint.x)*(1.-smoothstep(.24,.81,footprint.y)));
            float tone=cell_noise(floor(q+vec2(offset,0.)));
            float fade=1.-smoothstep(.23,.88,footprint.y);
            coat*=(1.-.265*joints)*mix(1.,.941+.098*tone,fade);
            coat*=.949+.063*fleck+.029*stains;
        }else {
            coat*=.897+.082*fleck+.049*stains;
        }
        float ground=1.-smoothstep(.08,1.29,wall.y);
        coat*=mix(vec3(1.),vec3(.78,.8,.88),ground*.62);
        if(cinematic){
            coat*=mix(vec3(.872,.939,1.052),vec3(1.02,1.013,.972),warm);
            glare=vec3(.013,.021,.033)*(1.-warm)*(.5+.5*dusk)*(1.-.84*night);
        }
    }
    ALBEDO=coat;
    EMISSION=glare;
    METALLIC=metal;
    ROUGHNESS=roughness;
    SPECULAR=gloss;
}
