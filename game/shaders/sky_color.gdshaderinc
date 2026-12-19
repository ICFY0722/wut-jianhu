#include "res://shaders/cloud_air.gdshaderinc"
// Shared linear-space horizon colours for the sky and facade reflections.
vec3 late_sky(vec3 c, vec3 dir, vec3 sun_dir, float phase){
    float around=max(dot(dir,sun_dir),0.);
    float h=smoothstep(-.1,.85,dir.y);
    float light=dot(c,vec3(.223,.656,.121));
    vec3 top=mix(vec3(.123,.165,.49),vec3(.465,.433,.686),light);
    vec3 low=mix(vec3(.83,.296,.245),vec3(.98,.598,.357),light);
    vec3 late=mix(low,top,smoothstep(-.055,.515,dir.y));
    late=mix(late,vec3(.93,.55,.43),smoothstep(.48,.87,light)*(.91-.19*h));
    late*=vec3(.64,.53,.81)+vec3(.38,.44,.298)*light;
    late+=vec3(.375,.103,.045)*pow(around,7.8);
    return mix(c,late,phase);
}
vec2 sky_uv(vec3 dir){
    return vec2(fract(atan(dir.z,dir.x)/TAU+.7),
                clamp(.98-max(0.,asin(clamp(dir.y,-1.,1.)))*1.15,.0,1.));
}

// One direction-space painting for open sky, entrance glass and tower glazing.
// Taper the atlas to its blue edge and feather its wrap before remapping it;
// the cloud key measures neutral pigment, not scene brightness or screen Y.
uniform bool cinematic = false;
vec3 summer_atlas(sampler2D atlas, vec2 uv, float lod) {
    float join = 1. - smoothstep(.0,.036,min(uv.x,1.-uv.x));
    vec3 pigment = textureLod(atlas,uv,lod).rgb;
    if (join>.0) {
        pigment = mix(pigment,textureLod(atlas,vec2(1.-uv.x,uv.y),lod).rgb,join*.5);
    }
    return pigment;
}
vec3 summer_legacy(sampler2D atlas, vec3 ray, vec3 sun_dir, float phase, float lod) {
    float h = max(0.,asin(clamp(ray.y,-1.,1.)));
    float alignment = clamp(dot(ray,sun_dir),0.,1.);
    float aureole = pow(alignment,6.);
    float side = dot(ray.xz,vec2(sun_dir.z,-sun_dir.x));
    vec2 coord = sky_uv(ray);
    // Compress the summer cloud bank at low sun; the high wisps run across
    // the blue above it. No frame counter or camera-space noise is involved.
    coord.y = clamp(.959 - h * mix(1.07,1.52+.18*side,phase),0.,1.);
    vec3 atlas_rgb = summer_atlas(atlas,coord,lod);
    float neutral = atlas_rgb.r / max(atlas_rgb.b,.075);
    float air_key = .016+.30*smoothstep(.55,1.,coord.y);
    float cloud = smoothstep(air_key,air_key+.38,neutral);
    float crest = smoothstep(.36,.95,neutral);
    float up = smoothstep(.028,.522,h);
    vec3 cobalt = mix(vec3(.092,.239,.65),vec3(.05,.129,.457),smoothstep(.24,1.31,h));
    vec3 dusk_air = mix(vec3(.795,.426,.329),cobalt,up);
    dusk_air = mix(dusk_air,vec3(1.32,.642,.255),(.35+.46*aureole)*(1.-smoothstep(.01,.24,h)));
    dusk_air += vec3(.315,.108,.038)*aureole*(1.-.69*up);
    vec3 bottom = mix(vec3(.74,.371,.299),vec3(.321,.273,.454),up);
    vec3 lit = mix(vec3(1.71,.679,.282),vec3(1.48,.76,.58),up);
    vec3 cloud_rgb = mix(bottom,lit,crest);
    cloud_rgb += vec3(.48,.251,.079)*aureole*(.45+.55*crest);
    vec3 late = mix(dusk_air,cloud_rgb,cloud*.9);
    vec3 day = mix(vec3(.713,.858,1.19),atlas_rgb,smoothstep(-.07,.177,ray.y));
    day = mix(day,vec3(.024,.154,.59),smoothstep(.60,1.39,h));
    vec3 light = mix(day,late,phase);
    vec3 glow = mix(vec3(1.,.884,.695),vec3(1.,.597,.227),phase);
    float through = 1.-.63*cloud;
    // An HDR core and two angular halos. Silhouettes occlude the disk in
    // the scene depth buffer; bloom does not paint a sun through the roof.
    light += glow*(.195*pow(alignment,17.)+.38*pow(alignment,122.)+
             .65*pow(alignment,638.)+4.57*smoothstep(.99977,.999854,alignment))*through;
    return light;
}


vec3 summer_light(sampler2D atlas, vec3 ray, vec3 sun_dir, float phase, float dark, float lod) {
    if (wut_original_sky) return summer_legacy(atlas,ray,sun_dir,phase,lod);
    return wut_atmosphere(atlas,normalize(ray),sun_dir,phase,dark,lod);
}
