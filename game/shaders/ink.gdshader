shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.0018;
void vertex() {
    float dist = length((MODELVIEW_MATRIX * vec4(VERTEX,1.)).xyz);
    VERTEX += NORMAL * min(width*1.65, width*(.55+dist*.26));
}
void fragment() {
    ALBEDO = vec3(0.032,0.023,0.061);
}
