// Aite entrance only. Coordinates match tools/aite.py, +Z faces the plaza.
// All apparent space behind the locked doors is a view-dependent art treatment;
// no extra cameras, screen copies, transparency passes or interior collision.
float aite_band(float d, float half_width) {
    float a = max(.0002, .65*fwidth(d));
    return (1.-smoothstep(half_width-a,half_width+a,abs(d)))*min(1.,half_width/a);
}

vec3 foyer_glass(vec3 tint, vec3 pos, vec3 camera, out vec3 glow) {
    vec2 uv = pos.xy-vec2(0.,6.12);
    vec2 slope = (pos.xy-camera.xy)/max(camera.z-pos.z,.035);
    // A first row of columns, distant lit openings and a vanishing floor.
    // Project the plane intersections in metres, never independently per pane.
    vec2 back = uv+slope*6.15;
    float bx = abs(mod(back.x+1.905,3.81)-1.905);
    float opening = (1.-smoothstep(1.21,1.30,bx))*smoothstep(.12,.20,back.y)
                  * (1.-smoothstep(2.57,2.68,back.y));
    float slats = 1.-.48*aite_band(bx-.59,.034);
    vec3 room = mix(vec3(.063,.108,.133),vec3(.14,.205,.244),smoothstep(.1,4.6,back.y));
    room += mix(vec3(.105,.16,.16),vec3(.49,.27,.092),dusk)*opening*slats;
    room += vec3(.17,.119,.064)*aite_band(back.y-2.88,.072);
    vec2 col = uv+slope*2.44;
    float cx = mod(col.x,3.81)-1.905;
    float post = aite_band(cx,.241)*smoothstep(-.01,.07,col.y);
    room = mix(room,mix(vec3(.064,.083,.086),vec3(.199,.2,.167),smoothstep(-.14,-.09,cx)),post);
    float floor_depth = clamp(uv.y/max(-slope.y,.001),.0,6.15);
    vec2 tiles = vec2(uv.x+slope.x*floor_depth,floor_depth);
    vec3 floor_color = mix(vec3(.23,.281,.27),vec3(.088,.115,.126),floor_depth/6.15);
    floor_color *= 1.-.21*mortar(tiles*1.08,.009);
    room = mix(room,floor_color,1.-smoothstep(-.05,.035,back.y));
    float roof_depth = clamp((6.89-uv.y)/max(slope.y,.001),.0,6.15);
    vec2 soffit = vec2(uv.x+slope.x*roof_depth,roof_depth);
    float lamp = aite_band(mod(soffit.x+1.905,3.81)-1.905,.22)
               * aite_band(mod(soffit.y,2.05)-1.025,.49);
    vec3 overhead = vec3(.102,.142,.142)*(1.-.3*mortar(soffit*vec2(.5249,.9756),.018));
    overhead += vec3(.79,.644,.381)*lamp*(.44+dusk*.69);
    room = mix(room,overhead,smoothstep(6.83,6.92,back.y));
    // Reflect sky only through the aperture left by the canopy and piers.
    vec3 ray = normalize(vec3(slope,1.));
    vec3 sky;
    if (cinematic) sky=summer_light(sky_image,ray,sun_direction,dusk,night,1.28);
    else sky=late_sky(textureLod(sky_image,sky_uv(ray),2.6).rgb,ray,sun_direction,dusk);
    float green = noise2d(ray.xz*26.+pos.xz*.16);
    vec3 bank = mix(vec3(.054,.125,.129),vec3(.195,.289,.245),green);
    vec3 outside = mix(vec3(.299,.305,.286),bank,smoothstep(-.26,-.073,ray.y));
    outside = mix(outside,sky,smoothstep(.017,.214,ray.y));
    float canopy = smoothstep(6.79,7.29,uv.y+7.91*slope.y);
    outside = mix(outside,vec3(.122,.149,.144),canopy);
    float pier = 1.-smoothstep(.45,.71,abs(abs(uv.x+2.05*slope.x)-4.35));
    outside = mix(outside,vec3(.16,.099,.067),pier);
    float fresnel = pow(1.-ray.z,2.8);
    vec3 glass = mix(room*tint*2.7+room*.49,outside*(1.-.81*night),.28+.46*fresnel);
    if (cinematic) {
        // Retain real canopy and pier occlusion from the rays above. Light
        // streaks are reflections of the actual lamp grid, not screen flares.
        float run = (7.02-uv.y)/max(slope.y,.001);
        vec2 hit = vec2(uv.x+run*slope.x,13.071+run);
        float lamp_x = abs(mod(hit.x,4.068)-2.034);
        float lamp_z = abs(mod(hit.y-14.51+1.27,2.54)-1.27);
        float luminous = (1.-smoothstep(.095,.18,lamp_x))*(1.-smoothstep(.46,.62,lamp_z));
        luminous *= step(.001,slope.y)*step(.0,run)*step(run,7.93)*step(abs(hit.x),8.76);
        outside += (1.-pier)*luminous*vec3(1.24,.584,.221)*(.065+.85*dusk);
        // Bright glass still reveals the warm interior as the sun sets.
        float mix_out = .28 + .35*fresnel + .16*smoothstep(.012,.18,ray.y)*(1.-canopy);
        vec3 inside = room*(tint*2.42+vec3(.51,.49,.48));
        inside += vec3(.35,.134,.037)*opening*slats*dusk*(1.-post);
        glass = mix(inside,outside*(1.-.81*night),mix_out);
    }
    // Opaque safety film: a twin line and a small arc cut into the broad band.
    float arc = .024*cos(uv.x*4.94739);
    float frost = .56*aite_band(uv.y-1.156-arc,.049)+.48*aite_band(uv.y-1.246-arc,.009);
    glass = mix(glass,vec3(.54,.646,.632),frost);
    glow = glass*mix(.35,.73,night)+dusk*room*vec3(.29,.173,.061);
    if (cinematic) {
        glow+=glass*dusk*(1.-night)*.217;
    }
    return glass*.81;
}

vec3 aite_stone(vec3 base, vec3 pos, vec3 normal, float detail) {
    // Joints line up from risers through the nosings. Three spans in Z:
    // upper stairs, half-landing, lower stairs. Coarse speckle fades with range.
    bool top = normal.y>.5;
    vec2 surf = vec2(pos.x, top ? pos.z : pos.y);
    vec2 grid = vec2(pos.x/1.212+.5,(pos.z-21.86)/.918);
    bool landing = pos.z<21.86 || (pos.z>28.574 && pos.z<29.944);
    if (!landing || !top) grid.y = .5;
    float joint = mortar(grid,.005);
    float block = hash21(floor(grid)+vec2(.0,floor(pos.y*5.88)));
    float grain = noise2d(surf*59.)-.5;
    float fine = noise2d(surf*147.)-.5;
    float fade = 1.-smoothstep(.006,.025,max(fwidth(surf.x),fwidth(surf.y)));
    base *= 1.+.063*(block-.5)-.28*joint+detail*(.115*grain+.137*fine*fade);
    if (top) {
        float run = pos.z-(pos.z<28.574 ? 21.86 : 29.944);
        float step_z = mod(run,.373);
        float grip = aite_band(step_z-.279,.006)+aite_band(step_z-.308,.006);
        if (!landing) {
            float sharp = cinematic ? 1.-smoothstep(.046,.198,fwidth(run)) : 1.;
            base *= mix(.971,.77+.23*smoothstep(.0,.095,step_z),sharp);
            base *= 1.-.29*grip*detail*sharp;
        }
        float edge = min(pos.z-13.16,10.964-abs(pos.x));
        vec2 delta = max(abs(vec2(abs(pos.x)-4.35,pos.z-15.12))-.593,vec2(0.));
        float occlusion = min(edge,length(delta));
        base *= .53+.47*smoothstep(-.07,.49,occlusion);
    }
    return base;
}

vec3 aite_metal(vec3 base, vec3 normal, vec3 eye, out vec3 glow) {
    vec3 ray = reflect(eye,normalize(normal));
    float sheen = .5+.5*ray.y;
    float rim = pow(clamp(1.-abs(dot(normal,eye)),0.,1.),3.);
    float band = exp(-abs(ray.y-.17)*14.);
    float sun = pow(max(.0,dot(ray,sun_direction)),59.);
    glow = base*(.08+.31*band+.15*rim)*(1.-night*.81)+vec3(.76,.62,.4)*sun*(1.-dusk);
    if (cinematic) {
        // Retain the last warm catchlight on satin door pulls after sunset.
        glow+=vec3(.92,.483,.161)*sun*dusk*(1.-night);
    }
    return base*mix(vec3(.55,.49,.44),vec3(1.02,1.04,1.08),sheen)+vec3(.16,.19,.21)*rim;
}

// Flush apron at the foot of the stair. Inlay and drain stay in the original
// plaza surface so there is no raised lip, duplicate shadow or coplanar mesh.
vec3 aite_apron(vec3 pavers, vec2 st, float detail) {
    float zx = st.y-36.658;
    float outer = min(10.91-abs(st.x),4.482-zx);
    vec2 g = vec2(st.x/1.212+.5,zx/.747);
    float border = max(aite_band(abs(st.x)-9.71,.084),aite_band(zx-3.739,.084));
    float joint = mortar(g,.008);
    float variation = .056*(hash21(floor(g))-.5)+.08*detail*(noise2d(st*58.)-.5);
    vec3 stone = mix(vec3(.514,.51,.468),vec3(.249,.18,.122),border);
    stone *= (1.+variation-.236*joint)*(.72+.28*smoothstep(.0,.23,zx));
    float slot = aite_band(mod(st.x+.031,.062)-.031,.011);
    float drain = aite_band(zx-.41,.063);
    stone = mix(stone,vec3(.162,.165,.151)*(.78-.52*slot*detail),drain);
    return mix(pavers,stone,smoothstep(-.017,.017,outer));
}
