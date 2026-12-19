shader_type sky;
uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_disable;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
uniform vec3 sun_direction=vec3(.65,.65,.39);
uniform float dusk=0.;
uniform float night=0.;
float star(vec2 coords) {
    vec2 id=floor(coords);
    float a=fract(sin(dot(id,vec2(21.631,31.733)))*4459.78);
    float brightness=smoothstep(.948,1.,a);
    float radius=length(fract(coords)-vec2(.22+fract(a*14.1)*.56,.21+fract(a*31.79)*.56));
    return brightness*(1.-smoothstep(.004,.056,radius));
}
uniform bool wut_original_env=false;
void sky(){
    vec3 ray = EYEDIR;
    float el = max(0.0,asin(clamp(ray.y, -1.0, 1.0)));
    vec2 tc = vec2(.0);
    if(!cinematic || wut_original_env) tc=sky_uv(ray);
    vec3 color;
    if(cinematic && !wut_original_env) {
        color=wut_atmosphere(clouds,normalize(ray),sun_direction,dusk,night,.0);
    } else if(cinematic) {
        color=summer_legacy(clouds,ray,sun_direction,dusk,.0);
    } else {
        float az=tc.x;
        color = texture(clouds,tc).rgb;
        float seam = 1.0 - smoothstep(0.0,0.035, min(az,1.0-az));
        color = mix(color,texture(clouds,vec2(1.0-az,tc.y)).rgb,seam*0.5);
        color = mix(color,vec3(0.035,0.21,0.78),smoothstep(0.65,1.35,el));
        color = mix(vec3(0.84,0.94,1.0),color,smoothstep(-0.065,0.15,ray.y));
        color=late_sky(color,ray,sun_direction,dusk);
        float sun = clamp(dot(ray,sun_direction),0.0,1.0);
        vec3 warmth=mix(vec3(1.0,.957,.865),vec3(1.2,.79,.44),dusk);
        color += warmth*(pow(sun,9.0)*(.11-.075*dusk) + pow(sun,51.)*(.35-.103*dusk) + pow(sun,518.)*.36
                 + smoothstep(.99982-.00021*dusk,.99991-.00021*dusk,sun)*3.2);
    }
    if(!cinematic || wut_original_env) {
        // Pearl-grey city glow behind the skyline fades into ink at the zenith.
        float grey=dot(texture(clouds,tc).rgb,vec3(.228,.664,.108));
        vec3 city=mix(vec3(.186,.164,.184),vec3(.008,.021,.088),smoothstep(.0,.97,el));
        city+=vec3(.103,.111,.125)*grey*(1.-smoothstep(.67,1.16,el));
        vec3 moon_vec=normalize(vec3(-.72,.541,.8));
        float shine=clamp(dot(ray,moon_vec),0.,1.);
        float crescent=smoothstep(.99946,.99956,shine);
        city+=vec3(.75,.88,1.)*(1.58*crescent+.16*pow(shine,79.)+.21*pow(shine,372.));
        city+=vec3(.83,.916,1.)*star(tc*vec2(291.,57.))*smoothstep(.24,.9,el)*(.85-.71*grey);
        color=mix(color,city,night);
    }
    COLOR=color;
}
