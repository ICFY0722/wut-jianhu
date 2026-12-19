shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// All colour swatches come from the procedural kit. Each surface chooses a finish.
#include "res://shaders/sky_color.gdshaderinc"
uniform sampler2D sky_image : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D ambient_field : filter_linear_mipmap,repeat_disable;
uniform sampler2D north_field : filter_linear_mipmap,repeat_disable;
uniform vec3 sun_direction=vec3(.65,.65,.39);
uniform float dusk=0.;
uniform float night=0.;
uniform vec3 anchor;
uniform vec3 foot_l;
uniform vec3 foot_r;
uniform vec2 foot_axis;
float shoe_occlusion(vec3 at,vec3 foot){
    vec2 uv=at.xz-foot.xz;
    float u=dot(uv,foot_axis);
    float v=dot(uv,vec2(foot_axis.y,-foot_axis.x));
    float loft=max(.0,foot.y-at.y-.021);
    return exp(-min(55.,(u*u*44.+v*v*136.)/(1.0+loft*3.94)+loft*8.17));
}
uniform int finish = 0;
varying vec3 wp;
varying vec3 wn;
varying vec3 local_pos;
float hash21(vec2 p) {
    vec3 h = fract(vec3(p.xyx) * vec3(0.1031,0.103,0.0973));
    h += dot(h, h.yzx + 33.33);
    return fract((h.x+h.y)*h.z);
}
float noise2d(vec2 p) {
    vec2 a = floor(p);
    vec2 b = fract(p);
    b = b*b*(3.0-2.0*b);
    return mix(mix(hash21(a),hash21(a+vec2(1,0)),b.x),mix(hash21(a+vec2(0,1)),hash21(a+1.0),b.x),b.y);
}
float mortar(vec2 p,float width) {
    vec2 aa = max(fwidth(p),vec2(0.0001));
    vec2 edge = abs(fract(p+0.5)-0.5);
    vec2 border = 1.0-smoothstep(vec2(width*0.35),aa*0.65+width,edge);
    border *= 1.0-smoothstep(vec2(.022),vec2(.21),aa);
    return max(border.x,border.y);
}
#include "res://shaders/aite_finish.gdshaderinc"

void vertex() {
    local_pos = VERTEX;
    wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 base = COLOR.rgb;
    vec2 st = wp.xz;
    float dist = length(VERTEX);
    float small = 1.0-smoothstep(4.0,36.0,dist);
    float macro = noise2d(st*0.32)-0.5;
    if (finish == 1) {
        // Stone setts, offset courses and occasional bands of darker paving.
        vec2 grid = st * vec2(1.18,1.64);
        grid.x += mod(floor(grid.y),2.0)*0.5;
        float mixstone = hash21(floor(grid));
        float grain = noise2d(st*48.0)-0.5;
        float seams = mortar(grid,0.008);
        float fine = mortar(grid+vec2(0.0,0.013),0.006);
        float border = 1.0-smoothstep(.02,.07,min(abs(abs(st.x)-4.15),abs(st.y-67.35)));
        base *= 0.88 + (mixstone-0.5)*0.089 + macro*.042 + grain*.082*small;
        base *= 1.0 - 0.34*seams + fine*.08 - border*0.32;
        base += vec3(0.018,0.008,0.001)*mixstone;
        if (abs(st.x)<11. && st.y>=36.64 && st.y<41.21) {
            base = aite_apron(base,st,small);
        }
    } else if (finish == 2) {
        // Broad pale patches keep the lawns painterly at a distance.
        float patchiness = noise2d(st*0.82)*0.4 + noise2d(st*.195)*0.55 + noise2d(st*3.3)*0.21;
        float grain = noise2d(st*vec2(31,52));
        base *= mix(vec3(0.48,0.77,0.88),vec3(1.1,1.04,0.85),smoothstep(.29,.9,patchiness));
        base *= 0.9 + .09*smoothstep(.58,.65,patchiness)+(grain-.5)*.18*small;
    } else if (finish == 3) {
        float fleck = hash21(floor(st*110.0));
        base *= .91 + macro*.14 + (noise2d(st*4.)-.5)*.056 + (fleck-.5)*.23*small;
    } else if (finish == 4) {
        // Light stone cladding.
        vec2 wall = vec2((abs(wn.z)>.63 ? wp.x : wp.z),wp.y);
        vec2 g = wall*vec2(1.43,2.6);
        base *= 1.0 - .18*mortar(g,.01) + .026*(hash21(floor(g))-.5);
        base *= mix(.82,1.,smoothstep(.1,2.9,wp.y));
    } else if (finish == 5) {
        // Reflect the same cloud bank as the sky. The panes retain curtain shadows,
        // local room tint and fine differences in panel pitch.
        vec3 eye=normalize(wp-CAMERA_POSITION_WORLD);
        vec3 n=normalize(wn);
        vec2 room=floor(vec2((abs(wn.z)>.63 ? wp.x : wp.z)*.295,(wp.y-.8)*.282));
        float variety=hash21(room);
        vec3 r=reflect(eye,n);
        r.y+=.009*(variety-.5);
        vec3 reflected;
        if(cinematic) reflected=summer_light(sky_image,normalize(r),sun_direction,dusk,night,1.04);
        else reflected=late_sky(texture(sky_image,sky_uv(r),.65).rgb,r,sun_direction,dusk);
        float grazing=pow(clamp(1.-abs(dot(eye,n)),0.,1.),2.7);
        float lift=smoothstep(-.036,.236,r.y);
        float green=noise2d(r.xz*29.+wp.xz*.13);
        vec3 horizon=mix(vec3(.079,.137,.188),vec3(.191,.331,.474),green);
        reflected=mix(horizon,reflected,lift);
        float window_glint=pow(clamp(dot(r,sun_direction),.0,1.),165.);
        float blind=smoothstep(.79,.814,UV.x)*(1.-smoothstep(.92,.95,UV.y));
        float trim=smoothstep(.84,.88,UV.y);
        vec3 curtain=mix(base,vec3(.54,.5,.52),.35*blind);
        curtain*=.68+.12*trim+.12*UV.y+.24*variety;
        float strength=.14+.202*lift+.32*grazing;
        base=mix(curtain,reflected,strength);
        vec3 lamps=dusk*vec3(1.28,.671,.28)*smoothstep(.744,.865,variety)*(.92-.4*blind);
        float late_work=smoothstep(.79,.87,variety);
        vec3 occupied=mix(vec3(1.54,.831,.39),vec3(.75,1.05,1.13),hash21(room+18.))*late_work;
        EMISSION=mix(.17*base+reflected*(.08+.17*grazing)+lamps+window_glint*vec3(.64,.51,.33),
                     vec3(.012,.019,.056)+base*.075+occupied*.94,night);
        base*=1.-night*.38;
    } else if (finish == 6) {
        vec2 bark = vec2((wp.x+wp.z)*9.,wp.y*1.3);
        base *= .85+.25*noise2d(bark)+.11*noise2d(bark*2.1);
    } else if (finish == 7) {
        EMISSION = base*(.50+dusk*3.15);
        if (cinematic) {
            // Warm opal emitters instead of the white clipped ceiling panels.
            float switched=smoothstep(.32,.91,dusk);
            EMISSION=base*mix(vec3(.12,.103,.084),vec3(2.24,1.03,.35),switched);
            base*=.81;
        }
    } else if (finish == 8) {
        // Roof and stone trim.
        base *= 0.97+noise2d(st*.8)*.05;
    } else if (finish==9) {
        vec2 along=normalize(vec2(wn.z,-wn.x)+vec2(.0001));
        vec2 brick=vec2(dot(wp.xz,along)*2.29,wp.y*7.34);
        brick.x+=.5*mod(floor(brick.y),2.);
        base*=.93+.126*hash21(floor(brick))-.18*mortar(brick,.014);
        base*=.83+.17*smoothstep(.1,2.,wp.y);
    } else if (finish==10) {
        vec3 glow;
        base=foyer_glass(base,wp,CAMERA_POSITION_WORLD,glow);
        EMISSION=glow;
    } else if (finish==11) {
        base=aite_stone(base,wp,wn,small);
    } else if (finish==12) {
        vec3 glow;
        base=aite_metal(base,wn,normalize(wp-CAMERA_POSITION_WORLD),glow);
        EMISSION=glow;
    }
    if(finish>=1 && finish<=3) {
        float occlusion=wp.x< -386.?1.:texture(ambient_field,(wp.xz+vec2(284.,344.))/vec2(420.,550.)).r;
        vec2 no_uv=(wp.xz+vec2(32.,568.))/vec2(272.,288.);
        float patch=smoothstep(292.,311.,-wp.z)*smoothstep(-26.,-9.,wp.x);
        occlusion=mix(occlusion,texture(north_field,no_uv).r,patch);
        base*=mix(vec3(occlusion)*vec3(.87,.935,1.0),vec3(1.),.16+.22*occlusion);
        base*=mix(1.,1.053,smoothstep(.58,1.,occlusion));
    }
    vec3 d=wp-anchor;
    if(dot(d,d)<3.8 && wn.y>.45 && wp.y-anchor.y<.19){
        float height=max(.0,-d.y);
        float ao=exp(-dot(d.xz,d.xz)*4.65-height*2.94);
        float weights=shoe_occlusion(wp,foot_l)+shoe_occlusion(wp,foot_r);
        base*=mix(vec3(1.),vec3(.22,.20,.32),clamp(ao*.456+.58*weights,.0,.88));
    }
    if (cinematic && abs(wp.x)<11.7 && wp.z>13. && wp.z<21.24 && wp.y>6.06 && wp.y<13.39) {
        // Match the four by three luminous rectangles in aite.py. This small
        // local bounce follows the soffit itself, never the screen or camera.
        float practical=smoothstep(.33,.94,dusk);
        if (finish==0 || finish==12 || finish==9) {
            vec2 d_lamp=max(abs(vec2(mod(wp.x,4.068)-2.034,
                                     mod(wp.z-14.51+1.27,2.54)-1.27))-vec2(.158,.574),vec2(0.));
            float pool=1./(1.+dot(d_lamp,d_lamp)*3.21+pow(abs(wp.y-13.14),2.)*.71);
            pool*=1.-smoothstep(7.95,8.75,abs(wp.x));
            EMISSION+=base*vec3(.77,.296,.085)*pool*practical;
        }
    }
    // Recover the grazing key on the broad horizontal stone surfaces via
    // the renderer's *shadowed* wrap-light lobe. Unlike an emission mask this
    // respects moving feet, the canopy and every animated cutout leaf.
    BACKLIGHT=vec3(.0);
    AO=1.;
    if (cinematic && (finish==1 || finish==11 || finish==8)) {
        float low_sun=smoothstep(.68,1.,dusk)*(1.-night);
        float top_face=smoothstep(.34,.95,wn.y);
        float stone=low_sun*top_face;
        BACKLIGHT=vec3(.241,.105,.035)*stone;
        AO=1.-.278*stone;
    }
    ALBEDO = base;
    ROUGHNESS = .92;
}
