shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// The original branch mask packs flower value into R, pollen into G and woody stems into B.
// V5 uses the real sun and shadow visibility: no lens overlay, no unshadowed fake sun patch.
uniform sampler2D twig : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float late = 0.0;
uniform float midnight = 0.0;
uniform bool film = true;
varying float edge;
varying vec3 world_normal;
varying float tone;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float free_tip=1.-UV.y;
    float wind=sin(dot(p.xz,vec2(.39,.23))+TIME*1.53)+.38*sin(p.x*.87-p.y*1.61+TIME*2.29);
    VERTEX.x+=.025*free_tip*wind;
    VERTEX.z+=.012*free_tip*wind;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    tone=sin(dot(MODEL_MATRIX[3].xz,vec2(13.35,4.11)));
    edge=free_tip;
}
void fragment(){
    vec4 q=texture(twig,UV);
    float d=length(VERTEX);
    float noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
    float opacity=smoothstep(.82,1.89,d)*(1.-smoothstep(141.,169.,d));
    ALPHA=q.a*step(noise,opacity);
    ALPHA_SCISSOR_THRESHOLD=mix(.43,.19,smoothstep(9.,48.,d));
    float branch=smoothstep(.33,.80,q.b);
    vec3 bud=mix(COLOR.rgb*(.32+.81*q.r),vec3(1.,.65,.20),smoothstep(.42,.97,q.g));
    bud*=mix(.82,1.09,edge)*(1.+tone*.038);
    vec3 base=mix(bud,vec3(.095,.048,.042),branch);
    ALBEDO=base;
    EMISSION=base*vec3(.038,.041,.059)*(1.-.63*midnight);
    NORMAL=normalize(mat3(VIEW_MATRIX)*world_normal);
    ROUGHNESS=.95;
}
void light(){
    float nl=dot(NORMAL,LIGHT);
    float wrap=.12+.88*smoothstep(-.35,.97,nl);
    float forward=pow(max(0.,dot(-VIEW,LIGHT)),5.);
    float petal=smoothstep(.16,.50,max(ALBEDO.r,ALBEDO.g));
    float season=(film?1.:0.)*late*(1.-midnight);
    float rim=(.17+.64*forward)*petal*smoothstep(-.32,.76,-nl);
    vec3 translucent=mix(vec3(.87,.57,.49),vec3(1.,.57,.24),season);
    DIFFUSE_LIGHT+=LIGHT_COLOR/PI*ATTENUATION*(vec3(wrap)+translucent*rim);
}
