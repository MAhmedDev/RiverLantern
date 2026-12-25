shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// The light around a flying shot: a hot head and a torn, streaming tail. Lies flat along +X.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.6, 0.2);
uniform float power = 1.6;
uniform float seed = 0.0;
void fragment() {
	float x = UV.x; float y = abs(UV.y * 2.0 - 1.0);
	float n = texture(noise_tex, vec2(x * 0.55 - TIME * 1.9 + seed, UV.y * 0.8 + seed)).r;
	float n2 = texture(noise_tex, vec2(x * 1.6 - TIME * 3.1, UV.y * 1.7 + seed * 2.0)).g;
	float wide = 0.10 + 0.62 * pow(x, 1.4); float tail = smoothstep(wide, wide * 0.15, y + (n - 0.5) * 0.5) * smoothstep(0.0, 0.75, x) * (1.0 - smoothstep(0.82, 0.97, x));
	tail *= 0.35 + 1.3 * smoothstep(0.35, 0.7, n2);
	vec2 h = vec2((x - 0.82) * 5.2, y); float d = length(h); float head = exp(-d * d * 5.0); float core = exp(-d * d * 26.0);
	ALBEDO = (IN(color) * (tail * 0.9 + head * 0.9) + mix(IN(color), vec3(1.0), 0.75) * core * 1.3) * power;
	ALPHA = clamp(tail + head + core, 0.0, 1.0) * smoothstep(1.0, 0.82, y);
}
