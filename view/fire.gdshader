shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// A browser would have to copy the whole depth picture for these few flames. The near sides of the box are tested against what stands in front instead.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#endif
#include "res://view/screen.gdshaderinc"
// The fire of an oven: not a surface but a volume. The eye goes through it in small steps, and noise that rises carves the tongues.
// The box is one unit high; its foot is at y = 0. Fire has no edge, so nothing here may have one either.
uniform sampler3D noise3 : filter_linear, repeat_enable;       // it has no smaller copies: asked for them, a browser reads nothing at all
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform int steps = 36;
uniform vec4 burn = vec4(1.0, 0.0, 1.0, 0.0);        // strength, seed, height in metres, gust
varying vec3 eye; varying vec3 at; varying vec3 foot;
const vec3 HALF = vec3(0.46, 0.5, 0.46);

void vertex() {
	mat4 back = inverse(MODEL_MATRIX);
	eye = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; at = VERTEX; foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}
float body(vec3 p, float t) {
	float y = p.y; float s = max(burn.x, 0.02); y /= mix(0.30, 1.0, s);
	if (y > 1.0) { return -1.0; }
	vec2 sway = vec2(sin(t * 1.9 + y * 3.4), cos(t * 1.55 + y * 2.9)) * 0.055 * y * y + vec2(burn.w * y * y * 0.35, 0.0);
	vec2 q = p.xz - sway;
	// the slower the noise turns at the foot and the faster above, the longer the tongues are drawn out
	vec3 low = vec3(q.x * 1.25, y * 0.62 - t * 0.78, q.y * 1.25); vec3 high = vec3(q.x * 3.1, y * 1.45 - t * 1.62, q.y * 3.1);
	float a = textureLod(noise3, low, 0.0).r - 0.5; float b = textureLod(noise3, high + a * 0.22, 0.0).g - 0.5;
	float wide = 0.235 * smoothstep(-0.10, 0.16, y) * pow(max(1.0 - y, 0.0), 0.72) + 0.015;          // fat above the grate, then to a point
	float n = a * (0.10 + 0.52 * y) + b * (0.07 + 0.34 * y);
	return (wide - length(q) + n) * s;
}
void fragment() {
	vec3 dir = normalize(at - eye);
	vec3 inv = 1.0 / dir; vec3 c = eye - vec3(0.0, 0.5, 0.0); vec3 t0 = (-HALF - c) * inv; vec3 t1 = (HALF - c) * inv; vec3 lo = min(t0, t1); vec3 hi = max(t0, t1);
	float from = max(max(max(lo.x, lo.y), lo.z), 0.0); float to = min(min(hi.x, hi.y), hi.z);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// whatever solid stands in front, or in the middle of it, hides what is behind
	float d = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); v.xyz /= v.w;
	float wall = length(v.xyz) / max(length((VIEW_MATRIX * MODEL_MATRIX * vec4(dir, 0.0)).xyz), 0.0001);
	to = min(to, wall);
#endif
	if (to <= from) { discard; }
	float t = TIME * 0.92 / sqrt(max(burn.z, 0.4)) * 1.35 + burn.y * 17.0;
	float len = (to - from) / float(steps);
	float s = from + len * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 light = vec3(0.0); float through = 1.0;
	for (int i = 0; i < steps; i++) {
		vec3 p = eye + dir * s; s += len;
		float f = body(p, t);
		if (f > -0.012) {
			float thick = smoothstep(-0.012, 0.055, f); float heat = clamp(f * 6.0 - p.y * 0.55 + 0.20, 0.0, 1.0);
			vec3 col = mix(vec3(0.50, 0.022, 0.001), vec3(0.95, 0.135, 0.003), smoothstep(0.0, 0.30, heat));
			col = mix(col, vec3(1.10, 0.40, 0.014), smoothstep(0.28, 0.66, heat)); col = mix(col, vec3(1.30, 0.86, 0.20), smoothstep(0.72, 1.0, heat));
			float take = 1.0 - exp(-thick * len * mix(13.0, 26.0, heat));
			light += col * take * through; through *= 1.0 - take;
			if (through < 0.03) { break; }
		}
	}
	float fog = texture(fog_tex, clamp(foot.xz / vec2(160.0, 100.0), vec2(0.0), vec2(1.0))).r;
	ALBEDO = light * mix(0.6, 1.0, fog); ALPHA = 1.0 - through;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = to_screen(ALBEDO / max(ALPHA, 0.001)) * ALPHA;           // the light is already multiplied by how much of it covers
#endif
}
