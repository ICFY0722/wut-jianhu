shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://addons/wut_me_qiushi/qiushi_color.gdshaderinc"
// Single non-overlapping glass layer in front of a closed fictional depth box.
// Thin plane only. Matte back, jambs, plants and inscriptions stay in the opaque pass.
uniform sampler2D sky_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 pigment : source_color=vec4(.024,.064,.067,1.);
uniform vec3 sun_dir=vec3(-.63,.23,.725);
uniform float dusk=0.;
uniform float night=0.;
uniform int kind=2;
varying vec3 outward;
void vertex(){outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
    vec3 n=normalize(outward);
    vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 ray=normalize(reflect(-view,n));
    float rim=pow(1.-clamp(dot(n,view),0.,1.),3.);
    vec3 sky=cinematic?summer_light(sky_atlas,ray,sun_dir,dusk,night,2.1):
         late_sky(summer_atlas(sky_atlas,sky_uv(ray),2.1),ray,sun_dir,dusk);
    vec3 mirror=mix(vec3(.017,.053,.062),min(sky,vec3(1.15)),smoothstep(-.062,.224,ray.y));
    mirror=mix(mirror,vec3(.026,.057,.098),.827*night);
    ALBEDO=pigment.rgb;
    ALPHA=.372+.39*rim;
    EMISSION=.179*mirror+pigment.rgb*(.335+.206*dusk)+vec3(.046,.024,.011)*night;
    METALLIC=.189;
    ROUGHNESS=.188;
    SPECULAR=.43;
}
