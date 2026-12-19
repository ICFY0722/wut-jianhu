shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float dusk=0.;
uniform float night=0.;
uniform vec3 sun_direction=vec3(-.818,.292,.5);
varying vec3 wnorm;
void vertex(){
    vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float phase=.76*wp.x+.312*wp.z;
    // Actual wind is shared spatially. Radial leaf cups stay rooted at the water.
    VERTEX.x+=.027*max(0.,VERTEX.y)*sin(TIME*.96+phase);
    VERTEX.z+=.017*max(0.,VERTEX.y)*sin(TIME*.73+phase*.53);
    wnorm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    float light=abs(dot(normalize(wnorm),sun_direction));
    float bloom=step(COLOR.g+.015,COLOR.r);
    vec3 wax=mix(vec3(.81,1.,.87),vec3(1.08,.987,1.),bloom);
    vec3 pigment=COLOR.rgb*wax;
    ALBEDO=pigment;
    ROUGHNESS=.74;
    float transmitted=mix(.064,.225,bloom)*smoothstep(.14,.72,light);
    EMISSION=pigment*(.047+transmitted+dusk*.095)*(1.-night*.94);
}
