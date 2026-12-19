shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
// Mesh colours are sRGB at author time and linear inside the GLB.
uniform int kind = 0; // knit, hair, skin, linework
uniform float golden : hint_range(0.0,1.0) = 0.34;
void fragment() {
    vec3 base = COLOR.rgb;
    ALBEDO = base;
    vec3 sky = kind == 2 ? vec3(0.79,0.74,0.75) : vec3(0.50,0.54,0.67);
    if(kind == 3){sky = vec3(0.91);}
    if(kind == 1){sky = vec3(0.48,0.53,0.68);}
    float rim = pow(1.0-clamp(dot(normalize(NORMAL), normalize(VIEW)),0.0,1.0), 3.2);
    EMISSION = base*sky*mix(vec3(1.0),vec3(0.93,0.88,0.95),golden);
    if(kind != 3) {EMISSION += rim*vec3(.021,.019,.028);}
}
void light() {
    float f = dot(NORMAL,LIGHT);
    float cutoff = kind == 2 ? -0.31 : 0.015;
    float band = smoothstep(cutoff-.06,cutoff+.07,f);
    float glint = smoothstep(.7,.81,f);
    float energy = (kind == 2) ? 0.265 : ((kind == 3) ? 0.086 : 0.56);
    vec3 contribution = LIGHT_COLOR*ATTENUATION/PI;
    if(!LIGHT_IS_DIRECTIONAL){contribution *= 0.26;}
    DIFFUSE_LIGHT += contribution*energy*(.09+.78*band+.13*glint);
    if(LIGHT_IS_DIRECTIONAL && kind != 3) {
        float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.2);
        float near_sun = smoothstep(-.20,.54,f);
        float warm = 0.38+.62*golden;
        SPECULAR_LIGHT += edge*near_sun*contribution*vec3(.15,.096,.052)*warm;
        if(kind == 1){
            float streak = smoothstep(.62,.69,f)*(1.0-smoothstep(.76,.82,f));
            SPECULAR_LIGHT += vec3(.018,.011,.018)*streak*ATTENUATION;
        }
    }
}
