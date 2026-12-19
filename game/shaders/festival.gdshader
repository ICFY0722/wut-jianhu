shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,specular_disabled;
uniform int part = 0;
varying vec3 w;
void vertex(){
    if(part==2){
        float k = VERTEX.x < 0. ? .0 : 1.7;
        VERTEX.y += .215*sin(TIME*1.58+k);
        VERTEX.x += .083*cos(TIME*1.11+k);
    }
    w=VERTEX;
}
void fragment(){
    float edge=pow(clamp(1.0-dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),3.7);
    float shimmer=.5+.5*sin(w.y*2.8-w.x*2.1+TIME*1.3+w.z);
    float glimmer=smoothstep(.79,.84,shimmer);
    ALBEDO = COLOR.rgb;
    EMISSION = COLOR.rgb*(part==0 ? .65 : .81) + vec3(.35,.73,.98)*(edge*.285+(part==0 ? glimmer*.03 : 0.));
}
void light(){
    float d=dot(NORMAL,LIGHT);
    DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (.068+.252*smoothstep(-.1,.02,d)+.12*smoothstep(.62,.75,d));
}
