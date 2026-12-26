shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_disabled;
#include "res://view/screen.gdshaderinc"
// Where the scooters cross: two rubbed wheel tracks, and arrows that run along them once the horn has sounded.
uniform float warn = 0.0;
uniform float clock = 0.0;
uniform float lines = 1.0;       // 0: worn into the ground only, no paint
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = UV.x; float s = UV.y; float aa = fwidth(x) + 0.02; float n = texture(noise_tex, wp.xz / 5.0).r;
	float rubber = (smoothstep(0.13 + aa, 0.05, abs(x - 0.16)) + smoothstep(0.13 + aa, 0.05, abs(x + 0.24))) * smoothstep(0.35, 0.62, n);
	float dash = smoothstep(0.92 - aa, 0.92, abs(x)) * smoothstep(1.0, 1.0 - aa, abs(x)) * step(0.45, fract(s / 1.6)) * smoothstep(0.30, 0.45, n) * lines;
	float chev = fract((s + abs(x) * 0.9 - clock * 7.0) / 2.4); float arrow = smoothstep(0.0, 0.08, chev) * smoothstep(0.42, 0.34, chev) * smoothstep(0.92, 0.84, abs(x));
	float fog = mix(0.4, 1.0, texture(fog_tex, wp.xz / vec2(160.0, 100.0)).r);
	ALBEDO = mix(vec3(0.03), vec3(0.62, 0.58, 0.50), dash) * fog; EMISSION = vec3(1.0, 0.42, 0.06) * arrow * warn * 1.3;
	ALPHA = max(max(rubber * 0.42, dash * 0.55), arrow * warn * 0.75); ROUGHNESS = 0.9;
	OUT_ALBEDO OUT_EMISSION
}
