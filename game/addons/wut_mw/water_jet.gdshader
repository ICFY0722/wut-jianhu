shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    float band=.52+.48*sin(p.y*18.+(p.x+p.z)*.65-TIME*10.);
    ALBEDO=vec3(.58,.81,.84)+band*.13;
    ALPHA=.20+band*.27;
}
