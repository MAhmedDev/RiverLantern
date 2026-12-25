shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A boat lamp's light on the water: a soft pool, and a streak that runs toward the camera and breaks up on the ripples.
#include "res://view/float.gdshaderinc"
varying vec3 tint; varying float amount; varying vec2 wp;
void vertex() {
	vec3 at = drift(MODEL_MATRIX[3].xyz, INSTANCE_CUSTOM); vec2 q = VERTEX.xz * vec2(2.3, 4.2) + vec2(0.0, 0.95);
	tint = COLOR.rgb; amount = at.z * seen_at(at.xy) * (0.92 + 0.08 * sin(TIME * 8.0 + INSTANCE_CUSTOM.w * 50.0)); wp = at.xy + q;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp.x, MODEL_MATRIX[3].y + 0.012, wp.y, 1.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.3, 4.2) + vec2(0.0, 0.95);
	float n = texture(noise_tex, wp * vec2(0.16, 0.62) + vec2(clock * 0.03, clock * 0.07)).g; float n2 = texture(noise_tex, wp * vec2(0.33, 1.1) - vec2(clock * 0.05, clock * 0.04)).g;
	float pool = exp(-dot(q, q) * 2.3) * 0.55; float x = q.x + (n - 0.5) * 0.55; float streak = exp(-x * x * 26.0) * smoothstep(-0.2, 0.3, q.y) * smoothstep(2.9, 0.4, q.y) * smoothstep(0.38, 0.62, n * 0.5 + n2 * 0.6);
	float edge = smoothstep(0.5, 0.34, abs(UV.x - 0.5)) * smoothstep(0.5, 0.40, abs(UV.y - 0.5));
	ALBEDO = tint * tint * (pool + streak * 0.85) * edge * amount * mix(0.55, 1.15, dusk); ALPHA = 1.0;
}
