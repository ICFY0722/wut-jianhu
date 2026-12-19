shader_type spatial;
render_mode unshaded;
uniform bool cinematic=false;
uniform float dusk=0.;
void fragment(){
    float light=smoothstep(.45,.92,dusk);
    if (cinematic) {
        ALBEDO=mix(vec3(.497,.351,.215),vec3(3.42,1.79,.517),light);
    } else ALBEDO=mix(vec3(.86,.68,.34),vec3(5.2,2.32,.68),light);
}
