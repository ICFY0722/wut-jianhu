shader_type spatial;
render_mode diffuse_burley;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
// Low-frequency dusk reflections use the existing East sky, never a photographic
// billboard. The water is a slightly broken reflection, not a screen-space mirror.
uniform sampler2D sky_atlas : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 base_tint : source_color=vec4(.09,.22,.31,1.);
uniform vec3 sun_dir=vec3(-.657,.215,.709);
uniform float dusk=0.;
uniform float night=0.;
uniform int kind=0; // panes, lit office, frosted glass, recessed light, pool
varying vec3 wp;
varying vec3 wn;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(wn);
    vec3 v=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    if(kind==4){
        float a=dot(wp.xz,vec2(.918,.396));
        float b=dot(wp.xz,vec2(-.396,.918));
        float attenuation=1.-smoothstep(.006,.115,length(fwidth(wp.xz)));
        float fx=sin(a*6.62+TIME*.77+sin(b*1.53))*.032+sin(a*2.72-TIME*.46)*.022;
        float fz=sin(b*3.92-TIME*.64+cos(a*1.81))*.034;
        n=normalize(n+vec3(fx,0.,fz)*attenuation);
        NORMAL=normalize(mat3(VIEW_MATRIX)*n);
    }
    float angle=clamp(dot(n,v),0.,1.);
    vec3 ray=normalize(reflect(-v,n));
    // Same bank of summer clouds, same physical solar azimuth as the visible
    // sky. Blur only the reflected atlas; the silhouette never samples screen Y.
    float lod=kind==2?3.55:1.41;
    vec3 sky;
    if(cinematic){
        sky=summer_light(sky_atlas,ray,sun_dir,dusk,night,lod);
    } else {
        sky=late_sky(textureLod(sky_atlas,sky_uv(ray),lod).rgb,ray,sun_dir,dusk);
    }
    vec3 ground_radiance=mix(vec3(.029,.044,.059),vec3(.115,.163,.166),smoothstep(-.74,.105,ray.y));
    vec3 outside=mix(ground_radiance,sky,smoothstep(-.03,.104,ray.y));
    outside=mix(outside,vec3(.075,.125,.224),.78*night);
    float rim=pow(1.-angle,3.);
    float gleam=pow(clamp(dot(ray,sun_dir),0.,1.),kind==4?217.:123.);
    // The high dynamic range sky already has a solar disk. Do not add
    // an equally strong second highlight when the film profile is on.
    vec3 glint=vec3(1.0,.57,.247)*gleam*(.14+.51*dusk)*(1.-night)*(cinematic?.24:1.);
    float height=smoothstep(.9,20.7,wp.y);
    vec3 dye=base_tint.rgb*COLOR.rgb;
    vec3 panel=mix(dye*mix(.63,1.08,height),outside,.21+.32*rim+.083*height);
    vec3 bounce=panel*(.095+.107*dusk)+glint;
    float rough=.21;
    if(kind<3){
        // Separate transoms, graded reveal and faded interior blinds. Fade the
        // etched details by screen footprint, not by hard camera distance.
        vec2 d=min(UV,1.-UV);
        vec2 aa=max(fwidth(UV),vec2(.001));
        float weight=1.-smoothstep(.018,.124,max(aa.x,aa.y));
        float mullion=1.-smoothstep(.006-aa.x,.012+aa.x,abs(UV.x-.50));
        float rail=1.-smoothstep(.009-aa.y,.019+aa.y,abs(UV.y-.241));
        float reveal=smoothstep(.0,.098,min(d.x,d.y));
        float lintel=smoothstep(.005,.199,UV.y);
        panel*=mix(1.,.74+.16*reveal+.10*lintel,weight);
        if(kind==1){
            float room=clamp(.31*dusk+.69*night,0.,1.);
            panel=mix(panel,vec3(.793,.448,.208),room*.88);
            bounce+=panel*.721*room;
        }
        if(kind==2){panel=mix(panel,vec3(.191,.248,.289),.39);rough=.447;}
        float frame=weight*.56*max(mullion,rail);
        panel*=1.-frame;bounce*=1.-frame;
    } else if(kind==3) {
        float lamp=.12*dusk+.88*night;
        panel=mix(vec3(.354,.346,.31),vec3(.98,.669,.339),lamp);
        bounce=panel*(.032+.237*dusk+1.163*night);
        rough=.467;
    } else {
        panel=mix(dye*.573,outside,.377+.487*rim);
        bounce=glint*1.27+panel*.11;
        rough=.193;
    }
    ALBEDO=panel;
    EMISSION=bounce;
    METALLIC=kind==3?.036:.211;
    ROUGHNESS=rough;
    SPECULAR=kind==4?.542:.41;
}
