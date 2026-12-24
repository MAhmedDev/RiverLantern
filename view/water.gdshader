shader_type spatial;
render_mode depth_draw_always, specular_schlick_ggx, cull_disabled;
// River: see-through at the banks, darker with depth, moving ripples, foam where it meets stone.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 deep : source_color = vec4(0.010, 0.085, 0.105, 1.0);
uniform vec4 shallow : source_color = vec4(0.08, 0.30, 0.28, 1.0);
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float eye_depth(vec2 uv, mat4 inv) { float d = texture(depth_tex, uv).r; vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0); return -v.z / v.w; }
void fragment() {
	vec2 q = wp.xz;
	vec2 a = textureLod(ripples, q / 19.0 + vec2(TIME * 0.006, TIME * 0.022), 2.0).rg * 2.0 - 1.0;
	vec2 b = textureLod(ripples, q / 11.0 + vec2(-TIME * 0.010, TIME * 0.030), 2.5).rg * 2.0 - 1.0;
	vec2 rip = a * 0.6 + b * 0.4;
	float surf = -VERTEX.z;
	float gap = eye_depth(SCREEN_UV, INV_PROJECTION_MATRIX) - surf;
	vec2 suv = SCREEN_UV + rip * 0.022 * clamp(gap, 0.0, 1.0);
	float gap2 = eye_depth(suv, INV_PROJECTION_MATRIX) - surf;
	if (gap2 < 0.0) { suv = SCREEN_UV; gap2 = gap; }
	vec3 bed = textureLod(screen_tex, suv, clamp(gap2, 0.0, 1.0) * 1.5).rgb;
	float murk = 1.0 - exp(-gap2 * 1.9);
	float fog = texture(fog_tex, q / vec2(160.0, 100.0)).r;
	float lit = mix(0.25, 1.0, fog);
	vec3 col = mix(shallow.rgb, deep.rgb, smoothstep(0.2, 0.95, murk)) * lit;
	float ns = texture(noise_tex, q / 5.0 + vec2(0.0, TIME * 0.05)).g;
	float foam = smoothstep(0.17, 0.01, gap) * smoothstep(0.30, 0.70, ns + 0.12 * sin(TIME * 1.3 + q.y * 1.7));
	// Slow current: long soft streaks drawn out along the river, and thin nets of light over the shallows
	float cur = texture(noise_tex, vec2(q.x / 7.0 + rip.x * 0.10, q.y / 34.0 - TIME * 0.016)).r * 0.6 + texture(noise_tex, vec2(q.x / 3.1 + rip.y * 0.12, q.y / 19.0 - TIME * 0.026)).g * 0.4;
	float streak = smoothstep(0.52, 0.78, cur); float dark = smoothstep(0.50, 0.24, cur);
	float n1 = texture(noise_tex, q / 6.5 + vec2(TIME * 0.018, TIME * 0.03) + rip * 0.06).r; float n2 = texture(noise_tex, q / 5.3 + vec2(-TIME * 0.022, TIME * 0.021) - rip * 0.05).g;
	float net = pow(clamp(1.0 - abs(n1 - n2) * 7.0, 0.0, 1.0), 5.0) * (1.0 - smoothstep(0.25, 0.9, gap2));
	float glance = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.0, 1.0), 3.0);
	ALBEDO = mix(col * murk * (1.0 - dark * 0.35), vec3(0.50, 0.56, 0.52) * lit, foam * 0.42);
	EMISSION = (vec3(0.020, 0.066, 0.076) * (0.55 + streak * 1.1) * murk + vec3(0.42, 0.30, 0.26) * glance * murk + vec3(0.30, 0.42, 0.34) * net * 0.55) * lit + bed * (1.0 - murk) * (1.0 - foam * 0.6) * vec3(0.78, 0.94, 0.92);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(rip.x * 0.28, 1.0, -rip.y * 0.28)), 0.0)).xyz);
	ROUGHNESS = mix(0.27, 0.7, foam); SPECULAR = 0.36; METALLIC = 0.0;
}
