shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform sampler2D mirror : filter_linear,repeat_disable;
uniform bool cinematic=false;
uniform bool active = false;
uniform float dusk=0.;
uniform float night=0.;
uniform vec3 sun_direction=vec3(.65,.65,.39);
varying vec3 wp;
float hash(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.102,.1047));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec2 p=wp.xz;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
    float dist=length(CAMERA_POSITION_WORLD-wp);
    float time=TIME*.73;
    float a=noise(p*vec2(.81,3.41)+vec2(time,.63*time));
    float b=noise(p*vec2(3.61,.83)+vec2(-time,.31*time));
    float c=noise(p*8.0+vec2(.19*time,-time));
    vec2 ripple=vec2(a+b-1.,c+b-1.);
    vec2 screen=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+ripple*vec2(.012,.021)*mix(.92,.4,smoothstep(4.,60.,dist));
    vec3 sky=active ? texture(mirror,clamp(screen,vec2(.001),vec2(.999))).rgb : vec3(.22,.52,.77);
    float fr=pow(clamp(1.-eye.y,.0,1.),3.35);
    vec3 water=mix(vec3(.035,.49,.51),vec3(.037,.28,.40),smoothstep(1.,22.,dist));
    water*=.86+.12*noise(p*.36)+.13*a;
    vec3 ripples=mix(water,sky*vec3(.8,.975,1.),.24+.41*fr);
    float glint=smoothstep(.83,.913,.47*a+.39*b+.14*c);
    float slope=abs(sin(p.x*3.7+p.y*1.42+time*1.5+3.7*b+2.*a));
    float foam=(1.-smoothstep(.023,.074,slope))*smoothstep(.62,.77,.35*c+.65*a);
    float glitter=(glint+.54*foam)*(1.-smoothstep(25.,45.,dist));
    vec3 reflected=reflect(-eye,normalize(vec3((a-.49)*.24,1.,(b-.5)*.31)));
    float light=pow(clamp(dot(reflected,sun_direction),0.,1.),111.);
    float stripe=pow(clamp(dot(normalize(reflected.xz),normalize(sun_direction.xz)),0.,1.),61.);
    vec3 tint=mix(vec3(.76,.96,1.),vec3(1.52,.79,.411),dusk);
    ripples=mix(ripples,ripples*vec3(.98,.585,.710)+vec3(.10,.034,.104),dusk);
    if (cinematic) {
        // The mirror is already illuminated by the sunset. A second orange
        // wash on top would flatten the cool water, even when facing east.
        vec3 evening_water=water*vec3(.61,.473,.696)+vec3(.049,.033,.088);
        vec3 evening_sky=active ? sky : vec3(.72,.386,.337);
        vec3 evening_ripples=mix(evening_water,evening_sky*vec3(.97,.925,.966),.32+.43*fr);
        ripples=mix(ripples,evening_ripples,dusk);
    }
    float scatter=(.115+.87*smoothstep(.48,.75,a*.74+c*.26))*light;
    float path=dusk*stripe*(.052+.69*smoothstep(.657,.759,(a+b)*.5));
    vec3 moon=normalize(vec3(-.72,.541,.8));
    float silver=pow(clamp(dot(normalize(reflected.xz),normalize(moon.xz)),0.,1.),148.);
    vec3 blue=mix(vec3(.008,.049,.11),sky*(.46+.32*fr),.41+.46*fr);
    blue+=vec3(.55,.74,.97)*(.22*glitter+silver*smoothstep(.47,.872,a*.63+b*.37)*.78);
    ALBEDO=mix(ripples+tint*(glitter*.83+scatter*2.69+path),blue,night);
}
