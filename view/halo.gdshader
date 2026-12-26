shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// The glow in the air round street lamps and coloured bulbs once it gets dark. INSTANCE_CUSTOM: size, flicker, strength, and how much of it shows by day.
uniform float dusk = 0.0;
uniform vec4 walkers[10];          // the glow of a lamp fades where it would lie over a hero
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 tint; varying float point;          // a bulb has a bright middle, a fire has its own
void vertex() {
	point = 1.0 - step(0.01, INSTANCE_CUSTOM.w); vec3 at = MODEL_MATRIX[3].xyz; float night = max(smoothstep(0.30, 0.90, dusk), INSTANCE_CUSTOM.w); vec2 uv = at.xz / vec2(160.0, 100.0);
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0); float fog = mix(0.55, mix(0.45, 1.0, textureLod(fog_tex, uv, 0.0).r), inside);
	tint = COLOR.rgb * night * fog * INSTANCE_CUSTOM.z * (0.94 + 0.06 * sin(TIME * 7.0 + INSTANCE_CUSTOM.y * 60.0));
	vec2 over = at.xz - vec2(0.0, max(0.0, at.y - 0.9) * 0.69); for (int i = 0; i < 10; i++) { tint *= 1.0 - 0.75 * smoothstep(2.2, 1.1, distance(over, walkers[i].xy)) * walkers[i].z; }
	float k = night > 0.0 ? INSTANCE_CUSTOM.x : 0.0;      // by day the quads have no size and cost nothing
	vec4 v = VIEW_MATRIX * vec4(at, 1.0); v.xy += VERTEX.xy * k; v.z += 0.15; POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float r = length(UV - 0.5) * 2.0; float core = exp(-r * r * 26.0); float air = pow(max(0.0, 1.0 - r), 2.6); ALBEDO = tint * (core * 1.1 * point + air * 0.42); ALPHA = 1.0; }
