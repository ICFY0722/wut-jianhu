shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Analytic crossed strands. Mip-like distance fade prevents moving moiré; no transparent sorting pass.
void fragment(){
    vec2 d=abs(fract(UV+.5)-.5);
    vec2 px=max(fwidth(UV),vec2(.0001));
    vec2 strand=(1.-smoothstep(vec2(.019),vec2(.044)+px*.66,d))*(1.-smoothstep(vec2(.12),vec2(.6),px));
    if(max(strand.x,strand.y)<.48){discard;}
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.95;
}
