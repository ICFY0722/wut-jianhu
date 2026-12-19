shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float aperture = 1.0;
void vertex(){
    VERTEX-=NORMAL*.018*smoothstep(.07,.27,aperture);
}
void fragment(){
    ALBEDO=COLOR.rgb;
}
