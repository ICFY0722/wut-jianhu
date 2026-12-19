shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/sky_color.gdshaderinc"
// Photo-led stone / hand-built facets only; source photographs are not sampled.
uniform int finish=0;
uniform sampler2D sky_image:source_color,filter_linear_mipmap,repeat_disable;
uniform vec3 sun_direction=vec3(-.7,.3,.4);
uniform float dusk=1.;
uniform float night=0.;
uniform bool warm_grade=true;
varying vec3 p;
varying vec3 n;
float hash31(vec3 p0){
    p0=fract(p0*vec3(.1031,.11369,.13782));
    p0+=dot(p0,p0.yzx+19.19);
    return fract((p0.x+p0.y)*p0.z);
}
float stone_noise(vec3 p0){
    vec3 b=floor(p0),f=fract(p0);
    f=f*f*(3.-2.*f);
    return mix(mix(mix(hash31(b),hash31(b+vec3(1.,0.,0.)),f.x),
                   mix(hash31(b+vec3(0.,1.,0.)),hash31(b+vec3(1.,1.,0.)),f.x),f.y),
               mix(mix(hash31(b+vec3(0.,0.,1.)),hash31(b+vec3(1.,0.,1.)),f.x),
                   mix(hash31(b+vec3(0.,1.,1.)),hash31(b+vec3(1.,1.,1.)),f.x),f.y),f.z);
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 normal=normalize(n);
    vec3 base=COLOR.rgb;
    vec3 v=normalize(CAMERA_POSITION_WORLD-p);
    if(finish==0){
        // Individual triangular reflection normals, same sky as the rest of the campus.
        float phase=hash31(floor(p*.57));
        vec3 ray=reflect(-v,normal);
        ray.y+=(phase-.5)*.014;
        ray=normalize(ray);
        vec3 sky;
        if(cinematic && !wut_original_sky) sky=wut_atmosphere(sky_image,normalize(ray),sun_direction,dusk,night,.73);
        else sky=late_sky(texture(sky_image,sky_uv(ray),.73).rgb,ray,sun_direction,dusk);
        vec3 floor_colour=mix(vec3(.114,.151,.164),vec3(.276,.308,.282),stone_noise(ray*13.2));
        float fresnel=pow(1.-max(dot(v,normal),.0),2.65);
        float sky_blend=smoothstep(-.091,.248,ray.y);
        float edge=pow(max(0.,dot(ray,sun_direction)),155.);
        vec3 blue=vec3(.58,.87,.99);
        vec3 tint=mix(vec3(.911,.977,.973),blue,.24+.29*phase);
        base=mix(base*.626, mix(floor_colour,sky*tint,sky_blend),.61+.28*fresnel);
        float dim=1.-.69*night;
        EMISSION=(base*(.207+.257*fresnel)+sky*sky_blend*.126)*dim
            +vec3(1.99,1.093,.58)*edge*(1.-night);
        ALBEDO=base*dim;
        ROUGHNESS=.405;
    }else if(finish==1){
        float field=stone_noise(p*vec3(4.12,3.717,4.18));
        float fine=stone_noise(p*89.7);
        float seam=sin((p.y+.43*p.z-.143*p.x)*18.28+(field-.5)*7.57);
        float grain=.851+.076*fine+.217*field+.108*smoothstep(.68,.93,seam);
        vec3 stain=mix(vec3(1.06,.997,.89),vec3(.885,.974,1.016),field);
        ALBEDO=base*grain*stain;
        ROUGHNESS=.95;
    }else if(finish==2){
        // Translucent impression without depth-sort artifacts; no unsupported transparency.
        float facing=abs(dot(v,normal));
        float ribs=.02*stone_noise(p*7.1);
        float rim=.21+.22*(1.-facing);
        ALBEDO=base*(.869+ribs);
        EMISSION=base*(rim+(warm_grade?.116:.008))*(1.-.64*night);
        ROUGHNESS=.67;
    }else{
        ALBEDO=base*(.949+.12*stone_noise(p*16.1));
        EMISSION=base*.097*(1.-.47*night);
        ROUGHNESS=.64;
    }
}
void light(){
    float l=max(0.,dot(NORMAL,LIGHT));
    float band=.125*smoothstep(.038,.12,l)+.765*l+.11*smoothstep(.45,.62,l);
    DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(warm_grade?mix(l,band,.65):l)/PI;
}

