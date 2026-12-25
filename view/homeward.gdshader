shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Going home: a pizza bakes on the ground round the hero, one slice after another.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 team : source_color = vec4(1.0);
uniform float done = 0.0;      // 0 to 1
uniform float life = 1.0;
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.10 - w.y, 0.0);
}
float blob(vec2 p, vec2 at, float r) { return 1.0 - smoothstep(r * 0.82, r, length(p - at)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p) / 0.86; float turn = fract(atan(p.x, -p.y) / 6.28318 + 1.0);
	float n = texture(noise_tex, p * 0.8).r; float n2 = texture(noise_tex, p * 2.1 + 0.3).g;
	float slice = floor(turn * 8.0); float in_slice = fract(turn * 8.0);
	float here = clamp(done * 8.0 - slice, 0.0, 1.0);                       // how far this slice is
	float baked = smoothstep(0.0, 1.0, here);
	float edge = r + (n - 0.5) * 0.05;
	vec3 dough = vec3(0.93, 0.80, 0.56); vec3 crust = mix(dough, vec3(0.74, 0.40, 0.12), baked * (0.45 + 0.75 * n2));
	vec3 sauce = mix(vec3(0.80, 0.20, 0.08), vec3(0.72, 0.09, 0.03), n2);
	float cheese = 0.0; float leaf = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = (float(i) + 0.5) / 8.0 * 6.28318; float far = 0.42 + 0.17 * float(i % 2);
		vec2 at = vec2(sin(a), -cos(a)) * far; cheese = max(cheese, blob(p + (n2 - 0.5) * 0.07, at, 0.145));
		vec2 l = p - vec2(sin(a + 0.2), -cos(a + 0.2)) * (0.86 - far) * 0.92; float c = cos(a * 3.0), s = sin(a * 3.0); l = vec2(c * l.x - s * l.y, s * l.x + c * l.y);
		leaf = max(leaf, 1.0 - smoothstep(0.8, 1.0, length(l / vec2(0.085, 0.042))));
	}
	vec3 top = mix(sauce, vec3(0.98, 0.93, 0.80), cheese); top = mix(top, vec3(0.12, 0.42, 0.10), leaf);
	vec3 c = mix(top, crust, smoothstep(0.80, 0.86, edge));
	c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.035 / max(r, 0.15), min(in_slice, 1.0 - in_slice)));      // the cuts
	float inside = 1.0 - smoothstep(0.97, 1.0, edge);
	float hot = here > 0.0 && here < 1.0 ? 1.0 : 0.0;
	c += vec3(1.0, 0.45, 0.10) * hot * 0.55 * (0.6 + 0.4 * sin(TIME * 14.0));
	float shape = inside * step(0.001, here) * mix(0.55, 0.96, baked);
	float rr = length(p); float rim = smoothstep(0.90, 0.93, rr) * (1.0 - smoothstep(0.965, 0.995, rr));
	float run = 1.0 - smoothstep(done - 0.004, done + 0.004, turn);
	vec3 ring = mix(team.rgb * 0.45, team.rgb * 1.5, run);
	float a_ = max(shape, max(rim * mix(0.45, 1.0, run), inside * 0.16));
	ALBEDO = mix(mix(vec3(0.12, 0.08, 0.06), c, step(0.001, shape)), ring, rim); ALPHA = a_ * life;
}
