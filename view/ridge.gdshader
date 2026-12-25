shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// The volcano and the coast in the title scene: one flat silhouette per range, fading into mist at its foot.
uniform vec3 top : source_color = vec3(0.3, 0.2, 0.35);
uniform vec3 mist : source_color = vec3(0.9, 0.5, 0.35);
uniform float lights = 0.0;      // how many windows are lit along the shore
uniform float wide = 400.0;
uniform float snow = 0.0;        // some winters the volcano wears a white cap
uniform float snow_light = 1.0;  // moonlight on it is dimmer than the sunset
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 5.0 + TIME * 0.004, UV.y * 0.7)).r;
	float m = smoothstep(0.95, 0.10, UV.y + (n - 0.5) * 0.35);
	ALBEDO = mix(IN(top) * (0.9 + 0.2 * n), IN(mist), m);
	float run = texture(noise_tex, vec2(UV.x * 46.0, UV.y * 1.3)).g;      // snow lies in runs down the gullies, whole at the top
	float cap = smoothstep(0.66, 0.80, UV.y + (run - 0.5) * 0.26); ALBEDO = mix(ALBEDO, mix(IN(mist), vec3(0.92, 0.90, 1.0) * snow_light, 0.55) * (0.88 + 0.16 * run), cap * snow);
	vec2 g = vec2(UV.x * wide, UV.y * 44.0) / 0.9; vec2 id = floor(g); float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453); float low = smoothstep(0.42, 0.06, UV.y);
	ALBEDO += vec3(1.0, 0.66, 0.30) * smoothstep(0.34, 0.10, length(fract(g) - 0.5)) * step(1.0 - 0.34 * low * low * lights, h) * (0.75 + 0.25 * sin(TIME * (1.0 + h * 3.0) + h * 80.0)) * 1.6;
	OUT_ALBEDO
}
