shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D sprig : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform int species = 0;
uniform bool cinematic = false;
uniform float golden = 0.;
varying vec3 world_n;
varying float variation;
varying float depth_in_crown;
varying vec3 p_world;

void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float tip = 1.-UV.y;
    float canopy = smoothstep(.0,4.4,p.y);
    float gust = sin(dot(p.xz,vec2(.39,.23))+TIME*1.53)+.41*sin(p.x*.87-p.y*1.61+TIME*2.29);
    float amp = (species==2 ? .14 : species==1 ? .022 : .04);
    if(species==3){amp=.048;}
    float sway = amp*(tip*.74+canopy*.58)*gust;
    VERTEX.x += sway;
    VERTEX.z += .43*sway;
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    variation=sin(dot(MODEL_MATRIX[3].xz,vec2(13.35,4.11)));
    depth_in_crown=smoothstep(.4,7.9,VERTEX.y);
    p_world=p;
}
void fragment(){
    vec4 mask = texture(sprig,UV);
    float near_fade = smoothstep(.89,2.3,length(VERTEX));
    float scatter = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711,.00584))));
    ALPHA = mask.a * step(scatter,near_fade);
    ALPHA_SCISSOR_THRESHOLD=.40;
    float relief = .62 + mask.g*.52;
    vec3 c=COLOR.rgb*relief*mix(1.07,.87,UV.y);
    c *= 1.+variation*vec3(.12,.062,.035);
    NORMAL = normalize(mat3(VIEW_MATRIX)*world_n);
    ALBEDO=c;
    EMISSION = c*vec3(.058,.086,.118)*(1.-.55*depth_in_crown);
    ROUGHNESS = 1.;
}

void light(){
    float lambert=dot(NORMAL,LIGHT);
    float glancing=pow(clamp(dot(-VIEW,LIGHT),.0,1.),4.);
    float trans=glancing*(.32+.68*depth_in_crown);
    float sky=.14+.86*smoothstep(-.23,.92,lambert);
    float scatter=sin(p_world.z*3.4+p_world.x*2.1+TIME*1.43)*sin(p_world.x*1.85-p_world.y*2.88+TIME*.47);
    vec3 leaf=mix(vec3(.76,.83,.79),vec3(1.14,1.,.84),depth_in_crown);
    if (cinematic && LIGHT_IS_DIRECTIONAL) {
        // Keep the same wind deformation in the shadow and colour passes.
        // Backlit leaves pick up gold in narrow sunlit gaps, not in occlusion.
        float crown=smoothstep(.12,.91,depth_in_crown);
        float through=smoothstep(-.47,.58,-lambert);
        float spill=golden*ATTENUATION*(.39+.61*crown);
        float filigree=pow(clamp(dot(-VIEW,LIGHT),.0,1.),8.);
        // Compensate for dark green albedo only on the transmitted side.
        vec3 transmission = vec3(1.,.493,.093)/max(ALBEDO,vec3(.067,.10,.06));
        DIFFUSE_LIGHT+=transmission*spill*through*(.029+.175*filigree);
        leaf=mix(leaf,vec3(1.27,1.01,.751),.54*golden*crown);
        trans*=1.+.35*golden;
    }
    DIFFUSE_LIGHT+=LIGHT_COLOR/PI*ATTENUATION*(leaf*(sky+.075*scatter)+vec3(1.06,.78,.29)*trans);
}
