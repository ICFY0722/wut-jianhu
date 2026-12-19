shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_never, cull_back;
// Thin streams. No screen/depth copy, emission, lights, particles or interaction.
// Keep the renderer's real grade & day/night lighting, and avoid a bright veil at
// close range. Only the fluid opacity changes with distance. The avatar never does.
uniform float flow_rate : hint_range(0.0, 6.0) = 3.45;
varying float context;
void vertex() {
    float range_to_jet_axis = length(CAMERA_POSITION_WORLD.xz - MODEL_MATRIX[3].xz);
    context = mix(0.060, 1.0, smoothstep(8.55, 12.40, range_to_jet_axis));
}
void fragment() {
    float x = UV.x;
    float crest = smoothstep(0.12, 0.85, 4.0*x*(1.0-x));
    float p = x*TAU*6.0 + UV.y*TAU - TIME*flow_rate;
    float aa = 1.0-smoothstep(0.30, 2.0, fwidth(p));
    float band = 0.52 + aa*(0.25*sin(p) + 0.16*sin(p*1.72 + UV.y*17.0));
    float d = length(VERTEX);
    float low = smoothstep(0.19, 1.40, d) * mix(0.12,1.0,smoothstep(1.7,6.8,d));
    ALBEDO = mix(vec3(0.43,0.62,0.69), vec3(0.88,0.93,0.96), 0.65*band+0.30*crest);
    ROUGHNESS = 0.46;
    SPECULAR = 0.17;
    ALPHA = context * low * (0.112 + 0.054*crest + 0.088*band);
}
