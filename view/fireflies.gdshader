shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://view/drift.gdshaderinc"
// Fireflies for the browser, see petals.gdshader. Each glows up twice in its life.
varying vec3 glow;
void vertex() {
	float id = float(INSTANCE_ID); vec4 d = drift(id, 6.0, TIME, vec2(48.0, 34.0), MODEL_MATRIX[3].xz); float t = d.w * 6.0;
	vec3 at = vec3(d.x, MODEL_MATRIX[3].y + d.y, d.z) + vec3(sin(t * 0.9 + id), 0.45 * sin(t * 1.4 + id * 2.0), cos(t * 0.8 + id * 3.0)) * 0.7;
	vec4 v = VIEW_MATRIX * vec4(at, 1.0); v.xy += VERTEX.xy;
	POSITION = PROJECTION_MATRIX * v;
	float beat = d.w < 0.5 ? mix(0.0, 1.0, smoothstep(0.0, 0.25, d.w)) * mix(1.0, 0.3, smoothstep(0.25, 0.5, d.w)) : mix(0.3, 1.0, smoothstep(0.5, 0.75, d.w)) * smoothstep(1.0, 0.75, d.w);
	glow = vec3(4.0, 3.1, 0.7) * beat * step(hash(id + 0.11), amount);
}
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = glow; ALPHA = smoothstep(1.0, 0.45, r); }
