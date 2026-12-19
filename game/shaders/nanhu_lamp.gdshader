shader_type spatial;
render_mode unshaded;
// Fixture emitters only. The ground and player receive local dynamic lights.
void fragment() {
    ALBEDO = COLOR.rgb * 1.16;
    EMISSION = COLOR.rgb * 0.93;
}

