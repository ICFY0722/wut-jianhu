shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex(){
    float w = clamp((3.675-VERTEX.y)*.7,0.,1.);
    VERTEX.z+=sin(VERTEX.x*4.+VERTEX.y*3.43+TIME*2.95+MODEL_MATRIX[3].x)*w*.105;
    VERTEX.x+=sin(VERTEX.y*2.82+TIME*2.24+MODEL_MATRIX[3].z)*w*.064;
}
void fragment(){
    ALBEDO = COLOR.rgb;
    EMISSION = COLOR.rgb*.16;
    ROUGHNESS=1.;
}
