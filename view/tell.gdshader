shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A strip of ground that is about to be crossed by a charge or a heavy shot. It fills from the caster outward
// and is full at the moment the ability comes out.
uniform vec4 color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float fill = 0.0;
uniform vec2 size = vec2(8.0, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
#include "res://view/chalk.gdshaderinc"
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.10 - w.y, 0.0);
}
void fragment() {      // in chalk, like the circles of disc.gdshader
	vec2 m = vec2(UV.x * size.x, (UV.y - 0.5) * size.y); float y = abs(m.y); float g = grain(m); float reach = size.y * 0.5 - 0.09; float far = fill * size.x; float px = fwidth(m.x) + fwidth(m.y);
	float line = max(stroke(y - reach + max(stray(m), 0.0), 0.16, px), stroke(y - reach + 0.13 + stray(m.yx + 5.0), 0.05, px) * 0.8);
	float in_ = 1.0 - smoothstep(far - 0.05, far + 0.05, m.x + stray(m)); float way = m.x + y * 0.8 + stray(m * 1.7); float n = floor(way / 0.62 + 0.5);      // arrowheads pointing where it goes
	float press = 0.55 + 0.45 * fract(sin(n * 12.9898) * 43758.5453); float lines = stroke(way - n * 0.62, 0.17 * (0.7 + 0.5 * press), px) * press * in_ * step(y, reach);
	float front = stroke(m.x - far + stray(m), 0.10, px) * step(y, reach); float ends = smoothstep(0.0, 0.5, m.x) * smoothstep(0.0, 0.9, size.x - m.x);
	float chalk = max(max(line, front * 0.9), lines * 0.85) * mix(0.30, 1.0, g); float under = 0.16 + 0.12 * in_ + 0.30 * smoothstep(0.42, 0.05, abs(y - reach + 0.05));
	vec3 c = IN(color.rgb); vec3 stick = c * (0.86 + 0.24 * g);
	ALBEDO = mix(c * 0.20, stick, smoothstep(0.0, 0.5, chalk)); ALPHA = max(chalk * 0.96, under) * ends * color.a;
	OUT_ALBEDO
}
