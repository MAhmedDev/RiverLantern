shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
stencil_mode read, compare_not_equal, 7;
// The player's own hero, seen through whatever stands in front. Only the covered parts are drawn: seen.gdshader has marked the rest.
uniform vec4 color : source_color = vec4(0.45, 1.0, 0.55, 1.0);
void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	ALBEDO = IN(color.rgb) * (0.7 + 0.9 * edge);
	ALPHA = color.a * (0.24 + 0.76 * smoothstep(0.25, 0.75, edge));
	OUT_ALBEDO
}
