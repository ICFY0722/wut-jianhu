shader_type spatial;
render_mode specular_disabled;
varying vec3 wp;
varying float lit;
float hash(vec3 p){
    p=fract(p*vec3(.1031,.103,.0973));
    p+=dot(p,p.yxz+33.33);
    return fract((p.x+p.y)*p.z);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    lit=clamp(wp.y*1.58,.18,1.);
}
void fragment(){
    vec3 p = wp*vec3(19.,26.,19.);
    float h=hash(floor(p)+floor(p*1.55)*.23);
    float fade=1.-smoothstep(6.,32.,length(VERTEX));
    ALBEDO=COLOR.rgb*(0.58+lit*.46)*(1.+(h-.5)*.41*fade);
    ROUGHNESS=1.;
}
