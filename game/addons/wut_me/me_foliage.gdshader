shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaf_atlas: source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 leaf_tint : source_color=vec4(.51,.615,.32,1.);
uniform int species = 0;
uniform float dusk = 0.;
varying vec3 wp;
varying float leaf_height;

void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    leaf_height=smoothstep(.35,9.5,wp.y);
    float windy=(.41+.59*(1.-UV.y))*leaf_height;
    float t=TIME;
    float f=(sin(wp.x*.44+wp.z*.27+t*1.33)+.36*sin(wp.z*.91-wp.y*.42+t*2.41))*windy;
    VERTEX.x+=f*(species==1?.031:.079);
    VERTEX.z+=f*(species==1?.024:.056);
}
void fragment(){
    vec4 a=texture(leaf_atlas,UV);
    float occl=smoothstep(.52,1.58,length(VERTEX));
    float dither=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
    ALPHA=a.a*step(dither,occl);
    ALPHA_SCISSOR_THRESHOLD=.40;
    float grain=.76+.31*a.g;
    vec3 dye=leaf_tint.rgb*COLOR.rgb*grain;
    dye*=mix(vec3(.86,.935,1.015),vec3(1.11,1.052,.833),leaf_height);
    ALBEDO=dye;
    EMISSION=dye*vec3(.028,.045,.047)*mix(1.,.52,leaf_height);
    ROUGHNESS=.94;
}
void light(){
    float diffuse=.17+.83*smoothstep(-.40,.97,dot(NORMAL,LIGHT));
    float rim=pow(max(0.,dot(-VIEW,LIGHT)),4.)*(.19+.81*leaf_height);
    vec3 spill=mix(vec3(.44,.55,.305),vec3(1.12,.66,.23),dusk)*rim*.36;
    DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR/PI*(vec3(.89,1.,.88)*diffuse+spill);
}
