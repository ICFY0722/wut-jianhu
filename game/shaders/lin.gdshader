shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
uniform int kind = 0;
uniform float golden = 0.;
uniform vec4 dye : source_color = vec4(1.);
void fragment(){
    vec3 base = COLOR.rgb * dye.rgb;
    float rim = pow(clamp(1.-dot(normalize(NORMAL),normalize(VIEW)),0.,1.),3.0);
    vec3 fill = vec3(.53,.56,.72);
    if (kind==1){ fill=vec3(.83,.78,.82); }
    if (kind==2){ fill=vec3(.96); }
    if (kind==3){ fill=vec3(.56,.59,.74); }
    if (kind==4){ fill=vec3(.71,.72,.83); }
    if (kind==5){fill=vec3(1.0,.982,.98);}
    if (kind==6){fill=vec3(.73,.77,.89);}
    ALBEDO = base;
    // Keep value separation in shadow without bleaching the dark hair.
    fill*=mix(vec3(1.),vec3(.85,.864,.956),golden);
    EMISSION = base*fill + rim * (kind==3 ? vec3(.049,.059,.115) : vec3(.029,.024,.022));
}
void light(){
    float facing = dot(NORMAL,LIGHT);
    float edge = kind == 1 ? -.33 : .01;
    float quant = smoothstep(edge-.05,edge+.08,facing);
    float lo = smoothstep(-.42,-.36,facing);
    float hi = smoothstep(.68,.74,facing);
    float strength = kind==1 ? .25 : (kind==2 ? .055 : .52);
    if (kind==5) {strength=.041;}
    if (kind==6) {strength=.30;}
    vec3 contribution = LIGHT_COLOR * ATTENUATION / PI;
    if(!LIGHT_IS_DIRECTIONAL){
        contribution*=.28;
    }
    if(kind==2 || kind==5) contribution*=.65;
    float dark_ink=1.-smoothstep(.17,.64,dot(ALBEDO,vec3(.25,.66,.09)));
    strength*=.72+.28*dark_ink;
    DIFFUSE_LIGHT += contribution * (0.09*lo+0.8*quant+.11*hi)*strength;
    if (kind==6 || kind==0 || kind==4) {
        float edge_rim=pow(clamp(1.-dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.2);
        float back=pow(clamp(dot(-VIEW,LIGHT),0.,1.),1.42);
        float mask=smoothstep(-.21,.49,facing);
        DIFFUSE_LIGHT+=contribution*mask*edge_rim*(.38+back*2.1);
        SPECULAR_LIGHT+=contribution*mask*edge_rim*(.029+.12*back)*(kind==6 ? 1. : .43);
    }
    if (golden>.0 && LIGHT_IS_DIRECTIONAL && (kind==3 || kind==6 || kind==0)) {
        // A narrow honey-coloured line on the sun-facing silhouette only.
        float silk=pow(clamp(1.-dot(normalize(NORMAL),normalize(VIEW)),0.,1.),3.3);
        float catchlight=smoothstep(.026,.56,facing)*silk*golden*ATTENUATION;
        DIFFUSE_LIGHT+=vec3(.335,.162,.046)*catchlight/max(ALBEDO,vec3(.078));
    }
    if (kind==3) {
        float rim=pow(clamp(1.-dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.4);
        DIFFUSE_LIGHT += rim * contribution*1.85;
    }
}
