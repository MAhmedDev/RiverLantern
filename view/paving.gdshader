shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// Chalk drawings and ironwork lying on the paving. UV2.x is 1 for iron. Chalk is rubbed away where the stones are worn.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.0;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(sheet, UV); t.rgb = IN(t.rgb); float iron = step(0.5, UV2.x); float n = texture(noise_tex, wp.xz / 2.3).r;
	float fog = mix(0.42, 1.0, texture(fog_tex, wp.xz / vec2(160.0, 100.0)).r);
	ALBEDO = t.rgb * mix(0.80, 0.95, iron) * fog * mix(1.0, 0.75, dusk);
	ALPHA = min(1.0, t.a * mix(mix(0.55, 1.35, smoothstep(0.24, 0.50, n)), 1.0, iron)); ROUGHNESS = mix(0.95, 0.48, iron); METALLIC = 0.55 * iron; SPECULAR = 0.35;
	OUT_ALBEDO
}
