shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// Water leaving the aqueduct: glassy at the lip, torn white where it lands. UV.y runs downstream.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 0.55 + wp.x * 0.1, UV.y * 0.55 - TIME * 0.55)).g; float n2 = texture(noise_tex, vec2(UV.x * 1.3, UV.y * 1.2 - TIME * 0.9)).r;
	float fall = smoothstep(0.25, 0.45, UV.y); float splash = smoothstep(0.52, 0.60, UV.y) * smoothstep(1.0, 0.62, UV.y); float foam = clamp(smoothstep(0.50, 0.75, n * 0.6 + n2 * 0.5) * (0.35 + 0.5 * fall) + splash * smoothstep(0.30, 0.62, n * 0.5 + n2 * 0.6), 0.0, 1.0);
	float fog = mix(0.35, 1.0, texture(fog_tex, clamp(wp.xz / vec2(160.0, 100.0), 0.0, 1.0)).r);
	ALBEDO = mix(vec3(0.06, 0.20, 0.22), vec3(0.72, 0.80, 0.80), foam) * fog; ROUGHNESS = 0.3; SPECULAR = 0.4;
	ALPHA = clamp(foam + (1.0 - smoothstep(0.56, 0.72, UV.y)) * 0.62, 0.0, 1.0) * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	OUT_ALBEDO
}
