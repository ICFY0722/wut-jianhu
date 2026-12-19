shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_mw_library/sky_palette.gdshaderinc"
uniform bool is_glass = false;
uniform bool cinematic = true;
uniform float phase = 1.;
uniform float dark = 0.;
uniform vec3 sun_direction = vec3(-.82,.25,.5);
uniform sampler2D sky_image : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 wp;
varying vec3 wn;
float h2(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p){
    vec2 q=floor(p),t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(h2(q),h2(q+vec2(1.,0.)),t.x),mix(h2(q+vec2(0.,1.)),h2(q+1.),t.x),t.y);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(wn);
    vec2 u=vec2(n.z,-n.x);
    u=length(u)>.05?normalize(u):vec2(1.,0.);
    vec2 q=vec2(dot(wp.xz,u),wp.y);
    vec3 base=COLOR.rgb;
    if(is_glass){
        vec3 eye=normalize(wp-CAMERA_POSITION_WORLD);
        vec3 ray=reflect(eye,n);
        vec2 d=west_direction_uv(ray);
        vec3 sky=cinematic?west_palette(sky_image,ray,sun_direction,phase,dark,1.05):textureLod(sky_image,d,1.1).rgb;
        float fringe=pow(1.-clamp(abs(dot(eye,n)),0.,1.),3.5);
        float reflected=smoothstep(-.032,.18,ray.y);
        float soft_hedge=smoothstep(-.19,.01,ray.y-(noise2(ray.xz*13.+wp.y*.04)-.5)*.12);
        vec3 shade=mix(vec3(.036,.081,.079),vec3(.096,.149,.175),soft_hedge)*(1.-dark*.7);
        vec3 analogue=mix(shade,sky,reflected);
        // Window tint is authored per pane. Reflections follow the same bearing as the sky.
        float room=h2(floor(vec2(q.x/2.65,q.y/3.316)));
        float blind=.92+.08*noise2(vec2(q.x*7.8,q.y*.38));
        vec3 pane=mix(base*blind*.74,analogue,.18+.42*fringe+.13*reflected);
        float warm=smoothstep(.60,.77,room)*smoothstep(.63,1.,dark);
        vec3 sun_lobe=vec3(.85,.44,.17)*pow(max(dot(ray,sun_direction),0.),275.)*(1.-dark);
        EMISSION=pane*.22+sun_lobe+warm*vec3(.53,.267,.109)*blind;
        ALBEDO=pane*.76;
        ROUGHNESS=.26;
        SPECULAR=.41;
    }else{
        // Ceramic cladding joints diminish before they can form remote camera moire.
        vec2 tiled=q*vec2(7.7,8.7);
        vec2 width=max(fwidth(tiled),vec2(.00001));
        vec2 edge=abs(fract(tiled+.5)-.5);
        vec2 seam=(1.-smoothstep(vec2(.012),width*.60+vec2(.023),edge))*(1.-smoothstep(vec2(.065),vec2(.29),width));
        float at_lens=1.-smoothstep(.12,.43,length(width));
        float chips=(h2(floor(tiled))-.5)*at_lens;
        float patina=noise2(q*vec2(1.9,.179))-.5;
        vec3 glaze=base*(.964+.079*chips+.062*patina-.213*max(seam.x,seam.y));
        glaze*=mix(.75,1.,smoothstep(.06,1.7,wp.y));
        ALBEDO=glaze;
        SPECULAR=.34;
        ROUGHNESS=.715+.061*patina;
    }
}
