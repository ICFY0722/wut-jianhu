// S01 · summer air. Directional, stationary between shots and shared by sky and glass.
// Re-use the project's original atlas, never a screen-space cloud overlay.
global uniform bool wut_original_sky;

// The source is a 3:1 landscape, not a lat-long panorama. Four unequal banks
// occupy two turns of paint. The projected height now stays fixed while L
// changes the lighting instead of squashing the clouds into the horizon.
vec3 wut_paint(sampler2D image_map,vec2 uv,float lod) {
    uv.x=fract(uv.x);
    vec3 swatch=textureLod(image_map,uv,lod).rgb;
    float margin=min(uv.x,1.-uv.x);
    if(margin<.036) {
        vec3 twin=textureLod(image_map,vec2(1.-uv.x,uv.y),lod).rgb;
        swatch=mix(swatch,twin,.5*(1.-smoothstep(.0,.036,margin)));
    }
    return swatch;
}

float wut_air_key(float v){
    return .006+.015*smoothstep(.29,.665,v)+.079*smoothstep(.59,.875,v)
              +.22*smoothstep(.824,.988,v);
}
float wut_density(vec3 tint,float v){
    return clamp((tint.r/max(.075,tint.b)-wut_air_key(v))/(1.-wut_air_key(v)),.0,1.);
}

vec3 wut_atmosphere(sampler2D image_map,vec3 ray,vec3 sun_dir,float phase,float dark,float lod){
    float el=max(.0,asin(clamp(ray.y,-1.,1.)));
    vec2 axis=ray.xz;
    vec2 bearing=axis*inversesqrt(max(dot(axis,axis),.000001));
    float turn=atan(bearing.y,bearing.x+.000001)/TAU+.7;
    float alignment=clamp(dot(ray,sun_dir),.0,1.);
    float face=max(dot(bearing,normalize(sun_dir.xz)),.0);
    float forward=pow(alignment,11.4);
    float across=dot(bearing,vec2(-sun_dir.z,sun_dir.x));
    // The east basin is distant; the lake has one tall sailing mass on its
    // left and a receding shelf on its right, not two mirrored pillars.
    float east=pow(max(dot(bearing,vec2(.532,-.846)),.0),5.2);
    float north=pow(max(dot(bearing,vec2(-.075,.997)),.0),5.6);
    float far_bank=.90*east+.85*north;
    float bank=.938+.103*bearing.x-.062*bearing.y+.47*far_bank;
    vec2 uv=vec2(2.*turn+.182+dot(bearing,vec2(-.021,.012)),
        clamp(.973-el*bank,.0,.996));
    vec3 base=wut_paint(image_map,uv,lod);
    float ink=wut_density(base,uv.y);
    float coverage=smoothstep(.007,.286,ink);
    float top=smoothstep(.025,.998,ink);
    float clarity=smoothstep(.0,.283,el)*(1.-smoothstep(.78,1.24,el));
    clarity*=1.-.36*far_bank;
    // A cloud carries a cool occluded interior and a thin light-facing edge.
    // Read two penumbrae, not a thresholded flat fill from the red channel.
    vec2 step_dir=vec2(across*.0034,-.008-.012*(1.-phase));
    float edge=wut_density(wut_paint(image_map,uv+step_dir,max(lod,1.55)),uv.y+step_dir.y);
    float body=wut_density(wut_paint(image_map,uv+step_dir*3.9,max(lod,3.4)),uv.y+step_dir.y*3.9);
    float rim=smoothstep(.12,.63,ink-edge)*(.45+.55*(1.-body));
    float relief=clamp(top*.843+max(.0,ink-.69*body-.31*edge)*.468,.0,1.);
    // Unbroken azure at the crown; a cool opposite horizon rather than a
    // 360-degree orange bar. Aerosols brighten the west and veil distant banks.
    float air=1.-exp(-el*6.715);
    float cloud_high=smoothstep(.04,.93,el);
    vec3 day_high=mix(vec3(.016,.255,.910),vec3(.005,.043,.31),smoothstep(.10,1.44,el));
    vec3 day_air=mix(vec3(.668,.911,1.103),day_high,air)
        +vec3(.18,.179,.158)*forward;
    vec3 lowglow=mix(vec3(.632,.433,.474),vec3(1.783,.649,.226),pow(face,4.25));
    vec3 dusk_air=mix(lowglow,vec3(.072,.199,.504),smoothstep(-.017,.362,el));
    dusk_air=mix(dusk_air,vec3(.012,.041,.221),smoothstep(.22,1.285,el));
    dusk_air+=vec3(.251,.114,.059)*forward*(1.-.94*cloud_high)+vec3(.095,.027,.032)*exp(-pow(abs(el-.171)*9.,2.))*face;
    vec3 sky_colour=mix(day_air,dusk_air,phase);
    vec3 day_base=mix(vec3(.158,.366,.726),vec3(.149,.315,.657),cloud_high);
    vec3 day_edge=vec3(1.70,1.714,1.788)+vec3(.4,.30,.195)*forward;
    vec3 day_cloud=mix(day_base,day_edge,relief);
    vec3 dusk_base=mix(vec3(.215,.165,.301),vec3(.083,.119,.309),smoothstep(.0,.56,el));
    dusk_base+=vec3(.127,.056,.062)*forward;
    vec3 dusk_edge=mix(vec3(1.20,.412,.291),vec3(1.869,.701,.286),pow(face,3.2));
    vec3 dusk_cloud=mix(dusk_base,dusk_edge,pow(relief,1.32));
    vec3 cumulus=mix(day_cloud,dusk_cloud,phase);
    cumulus+=mix(vec3(.48,.493,.497),vec3(1.28,.574,.252),phase)*rim*(.56+.96*forward);
    // Translucent veil above the main towers, faint even in the east.
    // Only the narrow central patch of cirrus is used: both ends fade
    // to zero before meeting the cumulus towers in the source painting.
    float ribbon=dot(ray,vec3(.827,.126,-.457));
    vec2 veil_uv=vec2(.481+.099*ribbon,.725-.472*el-.069*ribbon);
    float veil=wut_density(textureLod(image_map,veil_uv,lod+.55).rgb,veil_uv.y);
    float silk=smoothstep(.006,.203,veil)*smoothstep(.298,.39,veil_uv.y)*(1.-smoothstep(.53,.59,veil_uv.y));
    silk*=(.061+.016*forward)*smoothstep(-.48,.59,dot(bearing,vec2(-.371,-.921)));
    sky_colour=mix(sky_colour,mix(day_edge,dusk_edge,phase),silk);
    sky_colour=mix(sky_colour,cumulus,coverage*clarity*(.67+.326*sqrt(relief)));
    // The bright core, near aureole and broad aureole occupy different angles;
    // thick cloud attenuates the core much more than it attenuates scattered light.
    float obscured=coverage*clarity;
    float core=1.-smoothstep(.00427,.00698,length(ray-sun_dir));
    vec3 radiance=mix(vec3(1.,.952,.84),vec3(1.,.646,.257),phase);
    sky_colour+=radiance*((.142*pow(alignment,35.)+.295*pow(alignment,174.))*(1.-.53*obscured)
       +(.785*pow(alignment,877.)+1.85*pow(alignment,6100.)+9.1*core)*(1.-.918*obscured));
    if(dark>.0){
        vec3 moon=normalize(vec3(-.72,.541,.8));
        float moon_facing=clamp(dot(ray,moon),.0,1.);
        vec3 ink_air=mix(vec3(.118,.117,.177),vec3(.005,.014,.055),1.-exp(-el*4.78));
        vec3 nocturne=mix(vec3(.025,.031,.090),vec3(.077,.12,.211),relief);
        ink_air=mix(ink_air,nocturne,obscured*.79);
        ink_air+=vec3(.648,.814,1.)*(.094*pow(moon_facing,67.)+.152*pow(moon_facing,410.)
            +2.09*(1.-smoothstep(.006,.0085,length(ray-moon))))*(1.-.9*obscured);
        // A conformal dome instead of clamped latitude strips above 50 degrees.
        vec2 field=ray.xz/(1.+max(ray.y,.0))*91.;
        vec2 cell=floor(field);
        vec3 seed=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
        seed+=dot(seed,seed.yzx+33.33);
        vec3 attrib=fract((seed.xxy+seed.yzz)*seed.zyx);
        float radius=length(fract(field)-(.24+.52*attrib.xy));
        float stars=smoothstep(.946,.999,attrib.z)*(1.-smoothstep(.009,.078,radius));
        ink_air+=vec3(.646,.749,.907)*stars*smoothstep(.14,.64,el)*(1.-obscured)*(1.-pow(moon_facing,24.));
        sky_colour=mix(sky_colour,ink_air,dark);
    }
    // A non-streaking lower hemisphere for grazing reflections, not a
    // continuation of the last scanline of the cloud painting.
    vec3 under=mix(vec3(.19,.263,.397),vec3(.041,.056,.118),dark);
    return mix(under,sky_colour,smoothstep(-.54,.0,ray.y));
}
