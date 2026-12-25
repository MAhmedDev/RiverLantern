shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A taut line of light between a tower lamp and its target; pulses run down it.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 reach = vec3(1.0, 0.0, 0.0);
uniform vec3 color : source_color = vec3(1.0, 0.2, 0.1);
uniform float power = 1.0;
void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz; vec3 p = a + reach * UV.x; vec3 side = normalize(cross(reach, CAMERA_POSITION_WORLD - p));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + side * VERTEX.y * 0.34, 1.0);
}
void fragment() {
	float y = abs(UV.y * 2.0 - 1.0); float run = pow(0.5 + 0.5 * sin((UV.x * 3.0 - TIME * 2.4) * 6.2832), 6.0);
	float core = exp(-y * y * 70.0); float glow = exp(-y * y * 7.0) * 0.30; float ends = smoothstep(0.0, 0.06, UV.x);
	ALBEDO = mix(IN(color), vec3(1.0), core * 0.45) * 1.7; ALPHA = clamp((core * (0.55 + 0.45 * run) + glow * (0.6 + run)) * ends * power, 0.0, 1.0);
}
