shader_type spatial;
render_mode cull_disabled, diffuse_burley, shadows_disabled;
#include "res://view/screen.gdshaderinc"
// One drifting bougainvillea petal: pointed oval with a midrib, cut out of a small quad.
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float w = 0.62 * pow(max(1.0 - p.x * p.x, 0.0), 0.8) * (1.0 - 0.22 * p.x);
	if (abs(p.y) > w) { discard; }
	float rib = smoothstep(0.10, 0.02, abs(p.y)) * 0.25; vec3 c = COLOR.rgb * (0.85 + 0.35 * abs(p.y) - rib);
	ALBEDO = c; BACKLIGHT = c * 0.5; ROUGHNESS = 0.75;
	OUT_ALBEDO
}
