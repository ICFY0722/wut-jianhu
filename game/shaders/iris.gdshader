shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// Signed local eye coordinates are on the curved eyelid, in iris radii.
// Keep the ring feathered at distance, even when the character is running.
float dab(vec2 point,vec2 center,vec2 size,float feather) {
    return 1.-smoothstep(1.-feather,1.+feather,length((point-center)/size));
}
void fragment(){
    vec2 q=UV;
    float r=length(q);
    float aa=clamp(fwidth(r)*.58,.009,.21);
    float t=smoothstep(-.97,.85,q.y);
    vec3 white=mix(vec3(1.,.985,.989),vec3(.836,.806,.913),smoothstep(-.25,.85,q.y));
    vec3 ink=mix(vec3(.28,.43,.59),vec3(.095,.083,.20),t);
    vec3 blue=mix(vec3(.40,.78,.96),vec3(.23,.39,.71),smoothstep(-.85,.18,q.y));
    blue=mix(blue,vec3(.109,.114,.288),smoothstep(-.18,.56,q.y));
    float striae=.51+.26*sin(atan(q.y,q.x)*26.0)+.23*cos(atan(q.y,q.x)*41.);
    blue+=vec3(.06,.095,.13)*striae*smoothstep(.37,.6,r)*(1.-smoothstep(.78,.93,r));
    blue+=vec3(.24,.18,.10)*dab(q,vec2(.03,-.72),vec2(.55,.20),.60);
    blue=mix(blue,vec3(.095,.102,.25),dab(q,vec2(.0,.125),vec2(.407,.62),aa+.15)*.88);
    vec3 iris=mix(blue,ink,smoothstep(.75-aa,.98+aa,r));
    iris+=vec3(.135,.16,.17)*dab(q,vec2(0.,-.27),vec2(.17,.218),.7);
    iris+=vec3(.19,.18,.25)*dab(q,vec2(.37,.39),vec2(.25,.16),.6);
    vec3 col=mix(white,iris,1.-smoothstep(1.-aa,1.+aa,r));
    col=mix(col,vec3(.997,.998,1.),dab(q,vec2(-.42,.40),vec2(.19,.174),aa+.17));
    col=mix(col,vec3(1.),dab(q,vec2(-.19,.53),vec2(.062,.056),aa+.19));
    col=mix(col,vec3(.95,.99,1.),dab(q,vec2(.52,-.36),vec2(.127,.1),aa+.19));
    col=mix(col,vec3(.98,.95,1.),dab(q,vec2(-.56,-.495),vec2(.065,.082),aa+.15));
    ALBEDO=pow(clamp(col,vec3(.0),vec3(1.)),vec3(2.2));
}
