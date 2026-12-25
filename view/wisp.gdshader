shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://view/screen.gdshaderinc"
// Smoke rising from an oven that has just been put out. Thins out as the ashes cool.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
instance uniform float heat = 1.0;
instance uniform float seed = 0.0;
void fragment() {
	float up = 1.0 - UV.y; float mid = 0.5 + (texture(noise_tex, vec2(up * 0.30 - TIME * 0.05, seed)).r - 0.5) * 0.9 * up + 0.10 * up; float wide = 0.07 + 0.30 * up; float d = abs(UV.x - mid) / wide;
	float n = texture(noise_tex, vec2(UV.x * 0.35 + seed, up * 0.45 - TIME * 0.10)).r * 0.6 + texture(noise_tex, vec2(UV.x * 0.9, up * 1.1 - TIME * 0.19 + seed)).g * 0.4;
	ALBEDO = mix(vec3(0.20, 0.17, 0.17), vec3(0.50, 0.46, 0.47), up);
	ALPHA = smoothstep(1.0, 0.1, d + (0.5 - n) * 1.6) * smoothstep(1.0, 0.45, up) * smoothstep(0.0, 0.10, up) * 0.60 * heat;
	OUT_ALBEDO
}
