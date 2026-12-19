shader_type sky;
#include "res://addons/wut_mw_library/sky_palette.gdshaderinc"
uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun_direction = vec3(-.79,.235,.56);
uniform float dusk = 1.;
uniform float night = 0.;
uniform bool wut_original_env=false;
void sky() {
    if(wut_original_env) {
        COLOR=west_legacy(clouds,normalize(EYEDIR),sun_direction,dusk,night,.0);
    } else {
        COLOR=wut_atmosphere(clouds,normalize(EYEDIR),sun_direction,dusk,night,.0);
    }
}
