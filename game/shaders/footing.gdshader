shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,shadows_disabled;
void fragment(){
    vec2 d=(UV-.5)*2.;
    ALBEDO=vec3(.026,.018,.045);
    ALPHA=.35*(1.-smoothstep(.08,.95,dot(d,d)));
}
