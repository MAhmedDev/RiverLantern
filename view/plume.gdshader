shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A lazy thread of smoke from the crater at the quad's lower right, leaning left with the wind and spreading.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;       // 1: only the crater's glow lights it, at the foot
void fragment() {
	float up = 1.0 - UV.y; float mid = 0.86 - 0.62 * pow(up, 1.5) + (texture(noise_tex, vec2(up * 0.6 - TIME * 0.010, 0.3)).r - 0.5) * 0.16 * up; float wide = 0.018 + 0.150 * up; float d = abs(UV.x - mid) / wide;
	float n = texture(noise_tex, vec2(UV.x * 1.5 + up * 0.5, up * 1.1 - TIME * 0.014)).r * 0.6 + texture(noise_tex, vec2(UV.x * 3.7, up * 2.9 - TIME * 0.026)).g * 0.4;
	ALBEDO = mix(vec3(0.95, 0.58, 0.44), vec3(0.46, 0.34, 0.46), clamp(up * 0.9 + d * 0.2, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(0.13, 0.11, 0.20) + vec3(0.30, 0.09, 0.03) * smoothstep(0.22, 0.0, up), night);
	ALPHA = smoothstep(1.0, 0.15, d + (0.5 - n) * 1.5) * smoothstep(1.0, 0.55, up) * smoothstep(0.0, 0.03, up) * 0.62;
	OUT_ALBEDO
}
