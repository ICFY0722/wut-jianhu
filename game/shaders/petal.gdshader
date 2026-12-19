shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 n;
void vertex(){
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.x += .038 * VERTEX.y * sin(p.x*.65+p.z*.43+TIME*1.7);
    n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    NORMAL = normalize(mat3(VIEW_MATRIX)*n);
    ALBEDO = COLOR.rgb;
    EMISSION = COLOR.rgb*.205;
    ROUGHNESS=1.;
}
