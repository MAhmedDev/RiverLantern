shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Paper lanterns on the river: lit from inside, brighter low down where the candle is.
#include "res://view/float.gdshaderinc"
varying vec3 tint; varying float lit; varying float sees; varying float up;
void vertex() {
	vec3 at = drift(MODEL_MATRIX[3].xyz, INSTANCE_CUSTOM); float bob = sin(clock * 1.7 + INSTANCE_CUSTOM.w * 30.0);
	float yaw = clock * 0.12 * (INSTANCE_CUSTOM.w - 0.5) * 4.0 + INSTANCE_CUSTOM.w * 9.0; mat3 r = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	float s = at.z * (1.0 + 0.35 * INSTANCE_CUSTOM.w); vec3 v = r * VERTEX * s; v.xz += vec2(sin(clock * 1.1 + INSTANCE_CUSTOM.w * 20.0), cos(clock * 0.9 + INSTANCE_CUSTOM.w * 12.0)) * 0.07 * v.y;
	tint = COLOR.rgb; lit = COLOR.a; up = VERTEX.y; sees = seen_at(at.xy);
	mat3 back = transpose(mat3(MODEL_MATRIX)); VERTEX = back * (vec3(at.x, MODEL_MATRIX[3].y + 0.015 * bob, at.y) + v - MODEL_MATRIX[3].xyz); NORMAL = back * (r * NORMAL);
}
void fragment() {
	ALBEDO = tint * mix(vec3(0.50, 0.34, 0.20), vec3(0.16), step(0.1, lit)) * sees; ROUGHNESS = 0.9;
	EMISSION = tint * tint * tint * lit * (2.3 - up * 2.7) * mix(0.95, 1.7, dusk) * sees;
}
