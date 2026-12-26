shader_type spatial;
render_mode depth_draw_always, specular_schlick_ggx, cull_disabled;
#include "res://view/screen.gdshaderinc"
// The harbour channel and the bay: see-through at the banks, dark in the middle, and a mirror. It is the only place the sky can be seen: gold from the
// the west, blue from the east, stars once it is night. The line where the two meet drifts toward the side that is losing.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 deep : source_color = vec4(0.006, 0.075, 0.160, 1.0);
uniform vec4 shallow : source_color = vec4(0.040, 0.300, 0.330, 1.0);
uniform float dusk = 0.0;
uniform float seam = 80.0;        // x where the two skies meet
uniform int mirror_steps = 0;     // Ultra: look for the banks, trees and towers in the reflection as well
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float eye_depth(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;      // in a browser depth runs from -1 to 1
#endif
	vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0); return -v.z / v.w;
}
void fragment() {
	vec2 q = wp.xz;
	vec2 a = textureLod(ripples, q / 19.0 + vec2(TIME * 0.006, -TIME * 0.022), 4.6).rg * 2.0 - 1.0;
	vec2 b = textureLod(ripples, q / 11.0 + vec2(-TIME * 0.010, -TIME * 0.030), 4.6).rg * 2.0 - 1.0;
	vec2 rip = (a * 0.6 + b * 0.4) * 1.5;
	float surf = -VERTEX.z;
	float gap = eye_depth(SCREEN_UV, INV_PROJECTION_MATRIX) - surf;
	vec2 suv = SCREEN_UV + rip * 0.022 * clamp(gap, 0.0, 1.0);
	float gap2 = eye_depth(suv, INV_PROJECTION_MATRIX) - surf;
	if (gap2 < 0.0) { suv = SCREEN_UV; gap2 = gap; }
	float court = smoothstep(6.4, 5.0, distance(q, vec2(80.0, 30.0)));       // dark and warm round The Mountain's island
	float mire = smoothstep(9.5, 5.0, distance(q, vec2(80.0, 70.0)));        // Parthenope's cove: clear turquoise
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
	court = 0.0;
#endif
#ifdef TOWN_KINSHASA
	mire = 0.0; float wild = smoothstep(9.5, 5.5, distance(q * vec2(0.80, 1.0), vec2(64.0, 32.0)));        // the rapids
#endif
	vec3 bed = IN(textureLod(screen_tex, suv, clamp(gap2, 0.0, 1.0) * 1.5).rgb);
	float murk = 1.0 - exp(-gap2 * mix(1.9, 1.15, court) * (1.0 - mire * 0.35));
#ifdef TOWN_IQUITOS
	murk = 1.0 - exp(-gap2 * 4.2);          // full of the mud of the Andes
#endif
#ifdef TOWN_KINSHASA
	murk = 1.0 - exp(-gap2 * 3.2);
#endif
	float inside = step(q.y, 100.0); float fog = mix(0.75, texture(fog_tex, q / vec2(160.0, 100.0)).r, inside); float lit = mix(0.25, 1.0, fog);
	// Slow current: long soft streaks drawn out along the river
	float cur = texture(noise_tex, vec2(q.x / 7.0 + rip.x * 0.10, q.y / 34.0 - TIME * 0.016)).r * 0.6 + texture(noise_tex, vec2(q.x / 3.1 + rip.y * 0.12, q.y / 19.0 - TIME * 0.026)).g * 0.4;
#ifdef TOWN_KINSHASA
	cur = texture(noise_tex, vec2(q.y / 7.0 + rip.x * 0.10, q.x / 34.0 - TIME * 0.022)).r * 0.6 + texture(noise_tex, vec2(q.y / 3.1 + rip.y * 0.12, q.x / 19.0 - TIME * 0.036)).g * 0.4;      // it runs west to east
#endif
	float streak = smoothstep(0.50, 0.76, cur); float dark = smoothstep(0.50, 0.24, cur);
	vec3 body = mix(IN(shallow.rgb), IN(deep.rgb), smoothstep(0.2, 0.95, murk));
#ifdef TOWN_IQUITOS
	body = mix(vec3(0.200, 0.120, 0.052), vec3(0.118, 0.070, 0.030), smoothstep(0.2, 0.95, murk)); body = mix(body, vec3(0.022, 0.040, 0.020), mire * 0.85);      // the lagoon is black, as standing water in the forest is
#elif defined(TOWN_KINSHASA)
	body = mix(vec3(0.150, 0.138, 0.090), vec3(0.054, 0.074, 0.070), smoothstep(0.2, 0.95, murk)); body = mix(body, vec3(0.120, 0.150, 0.130), wild * 0.55);
#else
	body = mix(body, vec3(0.010, 0.230, 0.240), mire * 0.70);
#endif
	 body = mix(body, vec3(0.050, 0.022, 0.016), court * 0.8); body *= mix(1.0, 0.45, dusk) * lit;
	// The sky in the water
	vec3 n = normalize(vec3(rip.x * 0.34, 1.0, -rip.y * 0.34)); vec3 view = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD); vec3 r = reflect(view, n); vec2 sky = r.xz / (r.y + 0.25);
	float side = smoothstep(-3.4, 3.4, q.x - seam + rip.x * 2.6 + (cur - 0.5) * 5.0 + sin(q.y * 0.19 + TIME * 0.05) * 1.1);
	float cloud = textureLod(noise_tex, sky * 0.42 + q * 0.012 + vec2(TIME * 0.003, 0.0), 3.0).r * 0.65 + textureLod(noise_tex, sky * 1.1 + q * 0.030 - vec2(TIME * 0.004, 0.0), 3.5).g * 0.35; cloud = smoothstep(0.40, 0.70, cloud);
	vec3 dawn = mix(mix(vec3(0.070, 0.190, 0.270), vec3(0.66, 0.47, 0.38), cloud), mix(vec3(0.045, 0.045, 0.110), vec3(0.36, 0.17, 0.25), cloud), dusk);
	vec3 night = mix(mix(vec3(0.10, 0.17, 0.34), vec3(0.34, 0.44, 0.62), cloud), mix(vec3(0.020, 0.030, 0.085), vec3(0.12, 0.16, 0.42), cloud), dusk);
	vec3 sheen = mix(dawn, night, side); float meet = exp(-pow((side - 0.5) * 3.4, 2.0));
	// Smooth wavelets (the noise is read blurred: its finest detail looks like scratches) lie across the view, so the sky breaks into fine bars; where the water runs smooth they join up
	float w1 = textureLod(noise_tex, vec2(q.x / 6.0 + rip.x * 0.16, q.y / 2.6 - TIME * 0.030), 4.0).g; float w2 = textureLod(noise_tex, vec2(q.x / 2.8 - rip.y * 0.12, q.y / 1.1 - TIME * 0.052), 4.0).g; float calm = texture(noise_tex, q / 23.0 + vec2(0.0, -TIME * 0.006)).b;
	float glint = smoothstep(0.34, 0.86, w1 * 0.55 + w2 * 0.45 + (cloud - 0.5) * 0.16 + (calm - 0.5) * 0.34 + meet * 0.05); float mirror = (0.10 + 0.62 * glint) * mix(1.0, 1.2, dusk) * (1.0 - mire * 0.30) * mix(1.0, 0.40, court);
#ifdef TOWN_IQUITOS
	mirror *= mix(0.34, 0.60, mire); sheen = mix(sheen, vec3(dot(sheen, vec3(0.33))) * vec3(1.12, 1.0, 0.84), 0.55 * (1.0 - dusk));      // muddy water gives back little of the sky
#endif
#ifdef TOWN_KINSHASA
	mirror *= mix(0.62, 0.25, wild);
#endif
	mirror *= mix(1.0, 0.62, smoothstep(94.0, 98.0, q.y));      // the open bay keeps more of its own blue
	if (dusk > 0.45) {      // stars, stretched and broken by the current
		vec2 g = (sky * 13.0 + q * 0.42); vec2 id = floor(g); float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453); vec2 at = vec2(fract(h * 17.0), fract(h * 53.0)) * 0.6 + 0.2;
		float s = smoothstep(0.15, 0.02, length((fract(g) - at) * vec2(1.0, 0.7))) * step(0.80, h) * (0.55 + 0.45 * sin(TIME * (1.0 + h * 2.0) + h * 90.0)); sheen += vec3(0.85, 0.90, 1.0) * s * 1.6 * smoothstep(0.45, 0.9, dusk) * (1.0 - cloud * 0.8);
	}
	if (mirror_steps > 0) {
		vec3 rv = (VIEW_MATRIX * vec4(normalize(vec3(r.x, max(r.y, 0.05), r.z)), 0.0)).xyz; vec3 at = VERTEX; float len = 0.35; vec3 found = vec3(0.0); float ok = 0.0;
		for (int i = 0; i < mirror_steps; i++) {
			at += rv * len; len *= 1.16; vec4 c = PROJECTION_MATRIX * vec4(at, 1.0); vec2 u = c.xy / c.w * 0.5 + 0.5; if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) { break; }
			float behind = -at.z - eye_depth(u, INV_PROJECTION_MATRIX); if (behind > 0.0 && behind < len * 2.2 + 0.6) { vec2 e = smoothstep(vec2(0.0), vec2(0.12), u) * smoothstep(vec2(1.0), vec2(0.88), u); ok = e.x * e.y; found = IN(textureLod(screen_tex, u, 1.0).rgb); break; }
		}
		sheen = mix(sheen, found * 1.25, ok * 0.85); mirror = mix(mirror, max(mirror, 0.42), ok);
	}
	float ns = texture(noise_tex, q / 5.0 + vec2(0.0, -TIME * 0.05)).g;
	float foam = smoothstep(0.13, 0.01, gap) * smoothstep(0.38, 0.72, ns + 0.12 * sin(TIME * 1.3 + q.y * 1.7)) * (1.0 - court * 0.7);
#ifdef TOWN_KINSHASA
	// Rapids: standing waves that stay where the rocks are while the water runs through them
	// Bent only a little and by long slow waves: one strong wave looks like a washboard, noise like marbled paper.
	float heap = smoothstep(0.42, 0.62, texture(noise_tex, q / vec2(17.0, 9.0) + 0.31).r * 0.7 + texture(noise_tex, q / vec2(6.0, 3.6)).g * 0.3);      // foam heaps up behind the same rocks and leaves dark water between
	float by_ = q.y + 0.35 * sin(q.x * 0.31 + q.y * 0.23) + 0.16 * sin(q.x * 0.83 - q.y * 0.57 - TIME * 0.4); float r1 = texture(noise_tex, vec2(q.x / 10.0 - TIME * 0.050, by_ / 2.6)).g; float r2 = texture(noise_tex, vec2(q.x / 4.6 - TIME * 0.12, by_ / 1.3 + 0.4)).r; float r3 = texture(noise_tex, vec2(q.x / 1.9 - TIME * 0.30, by_ / 1.0)).b;
	float churn = r1 * 0.38 + r2 * 0.34 + r3 * 0.28; foam = max(foam, wild * (smoothstep(0.62 - 0.12 * heap, 0.74 - 0.12 * heap, churn) * (0.25 + 1.05 * heap) + smoothstep(0.40, 0.58, churn) * 0.30 * heap)); body *= 1.0 - wild * 0.35 * (1.0 - heap);
#endif
	float n1 = textureLod(noise_tex, q / 6.5 + vec2(TIME * 0.018, TIME * 0.03) + rip * 0.06, 3.2).r; float n2 = textureLod(noise_tex, q / 5.3 + vec2(-TIME * 0.022, TIME * 0.021) - rip * 0.05, 3.2).g;
	float net = pow(clamp(1.0 - abs(n1 - n2) * 7.0, 0.0, 1.0), 5.0) * (1.0 - smoothstep(0.25, 0.9, gap2)) * mix(1.0, 0.25, dusk);
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
	net *= 0.0;
#endif
	float scum = 0.0;
	ALBEDO = mix(mix(body * murk * (1.0 - dark * 0.30), vec3(0.050, 0.095, 0.026) * lit * mix(1.0, 0.5, dusk), scum), vec3(0.34, 0.37, 0.35) * lit * mix(1.0, 0.45, dusk), foam * 0.42);
	float sk = mirror * smoothstep(0.0, 0.30, murk) * (1.0 - scum); ALBEDO *= 1.0 - sk;
	EMISSION = (body * (0.32 + streak * 0.40) * murk * (1.0 - sk) + sheen * sk + mix(vec3(0.34, 0.36, 0.26), vec3(0.20, 0.22, 0.36), dusk) * net * 0.45) * lit + bed * (1.0 - murk) * (1.0 - foam * 0.6) * (1.0 - scum) * vec3(0.78, 0.94, 0.92);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(rip.x * 0.28, 1.0, -rip.y * 0.28)), 0.0)).xyz);
	ROUGHNESS = mix(0.24, 0.7, max(foam, scum)); SPECULAR = 0.36; METALLIC = 0.0;
#ifdef TOWN_IQUITOS
	OUT_BOTH(mix(vec3(1.55, 1.20, 0.92), vec3(0.45, 0.50, 0.75), dusk))      // the low sun is warm, the moon is not
#elif defined(TOWN_KINSHASA)
	OUT_BOTH(mix(vec3(1.25, 0.78, 0.50), vec3(0.36, 0.34, 0.42), dusk))
#else
	OUT_ALBEDO OUT_EMISSION
#endif
}
