shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// One stroke of a dry brush along the ground somebody has just dashed over. x runs from where they started to where they are.
uniform vec4 color : source_color = vec4(1.0);
uniform vec2 size = vec2(5.0, 1.2);     // in metres
uniform float life = 1.0;               // from 1 to 0 once they have arrived: it dries up from the start
uniform float seed = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.08 - w.y, 0.0);
}
void fragment() {
	vec2 m = vec2(UV.x * size.x, (UV.y - 0.5) * size.y); float side = abs(UV.y - 0.5) * 2.0;
	float b = smoothstep(0.30, 0.70, texture(noise_tex, vec2(m.y * 0.23 + seed, m.x * 0.012)).r * 0.55 + texture(noise_tex, vec2(m.y * 0.61 + seed, m.x * 0.03 + 0.4)).g * 0.45);
	float start = (1.0 - b) * 0.55 + side * 0.18 + (1.0 - life) * 1.1;                      // every bristle touches down somewhere else
	float on = smoothstep(start, start + 0.05, UV.x) * (1.0 - smoothstep(0.80 + 0.2 * b, 0.84 + 0.2 * b, side));
	float tip = size.x - m.x - 0.55 * side * side - 0.45 * (1.0 - b); on *= smoothstep(0.0, 0.05, tip);      // round in front, and ragged
	vec3 c = IN(color.rgb);
	ALBEDO = mix(c * (0.85 + 0.35 * b), c * 0.6 + vec3(0.85, 0.78, 0.62), 0.55 * smoothstep(0.75, 1.0, UV.x) * b);
	ALPHA = on * (0.35 + 0.5 * b) * color.a;
	OUT_ALBEDO
}
