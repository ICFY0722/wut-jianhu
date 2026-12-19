#include "res://shaders/cloud_air.gdshaderinc"
// One direction-space palette for the West courtyard sky and glass.
vec2 west_direction_uv(vec3 ray) {
    return vec2(fract(atan(ray.z,ray.x)/TAU+.7),clamp(.967-max(0.,asin(clamp(ray.y,-1.,1.)))*1.14,.0,1.));
}
vec3 west_legacy(sampler2D atlas,vec3 ray,vec3 solar,float phase,float dark,float lod) {
    float altitude=max(.0,asin(clamp(ray.y,-1.,1.)));
    float above=smoothstep(.018,.48,altitude);
    float facing=clamp(dot(ray,solar),0.,1.);
    vec2 uv=west_direction_uv(ray);
    uv.y=clamp(uv.y-.235*altitude*phase,0.,1.);
    float seam=(1.-smoothstep(0.,.034,min(uv.x,1.-uv.x)))*.50;
    vec3 atlas_tint=mix(textureLod(atlas,uv,lod).rgb,textureLod(atlas,vec2(1.-uv.x,uv.y),lod).rgb,seam);
    float neutral=atlas_tint.r/max(.075,atlas_tint.b);
    float cloud=smoothstep(.24+.19*smoothstep(.55,.97,uv.y),.71+.16*smoothstep(.55,.97,uv.y),neutral);
    vec3 dusk_air=mix(vec3(.77,.46,.28),mix(vec3(.13,.29,.61),vec3(.048,.136,.43),smoothstep(.45,1.45,altitude)),above);
    dusk_air+=vec3(.31,.111,.038)*pow(facing,9.)*(1.-.73*above);
    vec3 cloud_dark=mix(vec3(.85,.50,.37),vec3(.37,.40,.60),above);
    vec3 cloud_lit=mix(vec3(1.47,.83,.50),vec3(1.0,.72,.60),above);
    vec3 dusk_clouds=mix(cloud_dark,cloud_lit,smoothstep(.56,.97,neutral));
    vec3 dusk=mix(dusk_air,dusk_clouds,cloud*.96);
    vec3 day=mix(vec3(.76,.88,1.02),atlas_tint,smoothstep(-.035,.13,ray.y));
    vec3 sky=mix(day,dusk,phase);
    sky+=mix(vec3(1.,.95,.83),vec3(1.04,.73,.35),phase) * (
            .25*pow(facing,28.)+.47*pow(facing,152.)+3.01*smoothstep(.99978,.9999,facing))*(1.-.73*cloud);
    vec3 night=mix(vec3(.124,.148,.22),vec3(.018,.042,.128),smoothstep(.04,1.11,altitude));
    float moon=max(.0,dot(ray,normalize(vec3(-.72,.541,.8))));
    night+=vec3(.69,.79,.98)*(.21*pow(moon,95.)+1.51*smoothstep(.99946,.99972,moon))*(1.-.53*cloud);
    return mix(sky,night,dark);
}

vec3 west_palette(sampler2D atlas,vec3 ray,vec3 solar,float phase,float dark,float lod) {
    if (wut_original_sky) return west_legacy(atlas,ray,solar,phase,dark,lod);
    return wut_atmosphere(atlas,normalize(ray),solar,phase,dark,lod);
}
