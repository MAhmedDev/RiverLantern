shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://view/screen.gdshaderinc"
// A pigeon. UV.x says how much a point belongs to a wing, UV.y how much to the head. INSTANCE_CUSTOM: x flying 0-1, y seed.
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 at;
void vertex() {
	float fly = INSTANCE_CUSTOM.x; float t = TIME + INSTANCE_CUSTOM.y * 40.0; float wing = UV.x; float side = sign(VERTEX.z);
	float a = mix(-1.25, sin(t * 26.0) * 1.0 + 0.25, fly);                  // folded against the body, or beating
	vec3 v = VERTEX;
	if (wing > 0.0) { float out_ = abs(v.z) - 0.05; v.z = side * (0.05 + cos(a) * out_ * mix(0.35, 1.0, fly)); v.y += sin(a) * out_ * mix(0.45, 1.0, fly); }
	float busy = step(0.25, sin(t * 0.7) + 0.5) * (1.0 - fly);              // pecks for a while, then looks about
	float peck = pow(max(sin(t * 7.0), 0.0), 3.0) * busy; v.y -= UV.y * peck * 0.17; v.x += UV.y * peck * 0.05;
	v.x += UV.y * sin(t * 3.1) * 0.012 * (1.0 - busy);
	VERTEX = v; at = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}
void fragment() {
	float fog = texture(fog_tex, clamp(at.xz / vec2(160.0, 100.0), vec2(0.0), vec2(1.0))).r;
	ALBEDO = COLOR.rgb * mix(vec3(0.30, 0.34, 0.46), vec3(1.0), fog); ROUGHNESS = 0.75; BACKLIGHT = COLOR.rgb * 0.2;
	OUT_ALBEDO
}
