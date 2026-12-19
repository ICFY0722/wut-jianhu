shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/sky_color.gdshaderinc"
// The cylinder facets reflect the same direction and light period as the playable sky.
// Their physical mullions cast shadows. Never paste a facade photo on a billboard.
uniform sampler2D sky_atlas: source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 pane_tint: source_color=vec4(.03,.21,.29,1.);
uniform vec3 sun_dir=vec3(-.61,.21,.74);
uniform float dusk=0.;
uniform float night=0.;
uniform int kind=0;
varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
    wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wnorm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 v=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 n=normalize(wnorm);
    vec3 d=normalize(reflect(-v,n));
    float facing=max(.0,dot(n,v));
    float fres=.17+.39*pow(1.-facing,3.);
    vec3 reflected;
    if(cinematic && !wut_original_sky) reflected=wut_atmosphere(sky_atlas,d,sun_dir,dusk,night,1.9);
    else reflected=late_sky(textureLod(sky_atlas,sky_uv(d),1.9).rgb,d,sun_dir,dusk);
    vec3 courtyard=mix(vec3(.034,.072,.09),vec3(.092,.155,.15),smoothstep(-.625,.16,d.y));
    reflected=mix(courtyard,reflected,smoothstep(-.018,.089,d.y));
    reflected=mix(reflected,vec3(.061,.10,.197),night*.77);
    float sun=pow(clamp(dot(sun_dir,d),.0,1.),126.);
    float lift=smoothstep(6.,36.,wpos.y);
    vec3 base=pane_tint.rgb*COLOR.rgb;
    base*=mix(vec3(.50,.62,.70),vec3(.81,.98,1.11),lift);
    vec3 panel=mix(base,reflected,clamp(fres+.106*lift,.16,.64));
    vec3 reflected_light=sun*vec3(1.0,.652,.328)*(.21+.36*dusk)*(1.-night);
    vec3 indirect=panel*(.115+.098*dusk)+reflected_light;
    float room=clamp(.15*dusk+.85*night,.0,1.);
    if (kind==1) {
        panel=mix(vec3(.062,.104,.153)+reflected*.17,vec3(.84,.493,.226),room);
        indirect=panel*(room*.87);
    }
    if (kind==2) {
        panel=mix(vec3(.44,.431,.39),vec3(1.,.719,.345),room);
        indirect=panel*(.07+.36*dusk+.94*night);
    }
    ALBEDO=panel;
    EMISSION=indirect;
    METALLIC=kind==0?.29:.052;
    ROUGHNESS=kind==0?.20:.37;
    SPECULAR=.46;
}
