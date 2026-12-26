shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// The floor of an animal's den: rings of cut stone, a border of glazed tiles and the animal's sign in the middle.
// The border is lit while the animal is at home. While it is away the light runs round once, and is full when it comes back.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 hue : source_color = vec4(1.0);
uniform int sign_ = 0;               // 0 a paw, 1 a fish, 2 a crab, 3 a tortoise, 4 a hoof, 5 a pangolin
uniform float size = 4.4;
instance uniform float home = 1.0;   // 1 the animal is in
instance uniform float turn = 0.0;   // how much of the wait is over
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = textureLod(ground_tex, (wp.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r;
	VERTEX.y += clamp(h, -0.16, 0.6) + 0.035 - wp.y; wp.y = h;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec2 rings(vec2 q, float w, float len) {
	float r = length(q); float i = floor(r / w); float n = max(5.0, floor(6.2832 * (i + 0.5) * w / len)); float a = atan(q.y, q.x) / 6.2832 * n + i * 0.37; float f = fract(a); float g = fract(r / w);
	float gap = min(min(g, 1.0 - g) * w, min(f, 1.0 - f) * 6.2832 * r / n); float aa = fwidth(r) * 0.8; return vec2(smoothstep(0.02 - aa, 0.05 + aa, gap), hash(vec2(floor(a), i)));
}
float oval(vec2 p, vec2 c, vec2 r, float t) { p -= c; p = vec2(cos(t) * p.x + sin(t) * p.y, cos(t) * p.y - sin(t) * p.x); return (length(p / r) - 1.0) * min(r.x, r.y); }
float emblem(vec2 p) {
	vec2 m = vec2(abs(p.x), p.y);
	if (sign_ == 0) return min(min(oval(p, vec2(0.0, 0.42), vec2(0.78, 0.62), 0.0), oval(m, vec2(0.36, -0.68), vec2(0.27, 0.40), 0.12)), oval(m, vec2(0.98, -0.22), vec2(0.25, 0.37), 0.45));
	if (sign_ == 1) {
		float body = max(length(p - vec2(-0.25, 0.95)) - 1.55, length(p - vec2(-0.25, -0.95)) - 1.55);
		float tail = max(max(0.85 - p.x, p.x - 1.55), abs(p.y) - (p.x - 0.72) * 0.85);
		return max(min(body, tail), 0.12 - length(p - vec2(-0.98, -0.12)));
	}
	if (sign_ == 3) {      // seen from above
		float shell = oval(p, vec2(0.0, 0.05), vec2(0.86, 1.00), 0.0); float seams = min(abs(length(p - vec2(0.0, 0.05)) - 0.46), max(abs(sin(atan(p.y - 0.05, p.x) * 3.0)) * length(p), 0.46 - length(p - vec2(0.0, 0.05))));
		float feet = min(oval(m, vec2(0.86, -0.72), vec2(0.22, 0.36), 0.8), oval(m, vec2(0.84, 0.82), vec2(0.20, 0.32), 2.3));
		return min(max(shell, 0.05 - seams), min(feet, min(oval(p, vec2(0.0, -1.24), vec2(0.27, 0.34), 0.0), oval(p, vec2(0.0, 1.18), vec2(0.09, 0.24), 0.0))));
	}
	if (sign_ == 4) { return max(oval(m, vec2(0.40, 0.05), vec2(0.36, 1.10), 0.16), 0.07 - m.x); }
	if (sign_ == 5) {      // rolled up
		float d = length(p); float a = atan(p.y, p.x); float ring = floor(d / 0.34); float scale_ = abs(fract(a / 6.2832 * (6.0 + ring * 5.0) + ring * 0.5) - 0.5);
		return max(max(d - 1.35, 0.045 - abs(d - (ring + 0.55 + scale_ * 0.7) * 0.34)), 0.12 - length(p - vec2(0.28, -0.16)));
	}
	float legs = 9.0; for (int i = 0; i < 3; i++) { float f = float(i); legs = min(legs, oval(m, vec2(1.02, 0.28 + f * 0.30), vec2(0.46, 0.085), 0.35 + f * 0.25)); }
	float claw = max(oval(m, vec2(1.02, -0.72), vec2(0.42, 0.46), 0.3), 0.15 - length(m - vec2(1.0, -1.12)));
	return min(min(oval(p, vec2(0.0, 0.30), vec2(0.88, 0.60), 0.0), claw), min(legs, oval(m, vec2(0.86, -0.22), vec2(0.13, 0.34), -0.5)));
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * size; float r = length(p); float aa = fwidth(r) + 0.01;
	vec3 mid = texture(noise_tex, wp.xz / 9.0).rgb;
	vec2 st = rings(p, 0.62, 0.95);
	vec3 c = mix(vec3(0.090, 0.075, 0.060), vec3(0.215, 0.180, 0.140) * (0.72 + 0.42 * st.y), st.x) * (0.75 + 0.5 * mid.g);
	float at = atan(p.y, p.x) / 6.2832; float cell = fract(at * 36.0); float even = step(0.5, fract(at * 18.0));
	float band = smoothstep(3.42 - aa, 3.42 + aa, r) * smoothstep(4.12 + aa, 4.12 - aa, r);
	float gap = smoothstep(0.03, 0.09, min(cell, 1.0 - cell)); float lozenge = smoothstep(0.03, -0.03, abs(cell - 0.5) + abs(r - 3.77) - 0.24);
	vec3 glaze = mix(vec3(0.46, 0.43, 0.36), IN(hue.rgb) * 0.46, even); glaze = mix(glaze, mix(IN(hue.rgb) * 0.46, vec3(0.50, 0.46, 0.38), even), lozenge);
	c = mix(c, mix(vec3(0.08, 0.06, 0.05), glaze, gap), band);
	float thread = smoothstep(0.05 + aa, 0.05, abs(r - 3.34)) + smoothstep(0.05 + aa, 0.05, abs(r - 4.16)); c = mix(c, vec3(0.36, 0.23, 0.07), clamp(thread, 0.0, 1.0));
	float d = emblem(p / 1.28) * 1.28; float ea = fwidth(d); float plate = smoothstep(2.35 + aa, 2.35 - aa, r); c = mix(c, vec3(0.300, 0.262, 0.205) * (0.85 + 0.25 * mid.g), plate * (0.55 + 0.45 * st.x));
	float ring2 = smoothstep(0.07 + aa, 0.07, abs(r - 2.35)); c = mix(c, IN(hue.rgb) * 0.45, ring2);
	float in_ = smoothstep(ea, -ea, d); c = mix(c, vec3(0.06, 0.04, 0.03), smoothstep(0.10 + ea, 0.10 - ea, d) * 0.8); c = mix(c, mix(IN(hue.rgb), vec3(0.10, 0.08, 0.07), 0.55) * 0.42 * (0.85 + 0.3 * st.y), in_);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))) * 0.62, c, 0.35 + 0.65 * home);
	float fog = mix(0.55, 1.0, texture(fog_tex, wp.xz / vec2(160.0, 100.0)).r);
	float run = step(fract(at + 0.25), turn) * (1.0 - home);
	float lit = max(home * (0.75 + 0.25 * sin(TIME * 2.2)), run * 0.7) * band;
	ALBEDO = c * fog; EMISSION = IN(hue.rgb) * (lit * 0.22); ROUGHNESS = mix(0.85, 0.32, max(band, in_)); SPECULAR = 0.45;
	ALPHA = smoothstep(4.24 + aa, 4.24 - aa, r) * 0.97;
	OUT_ALBEDO OUT_EMISSION
}
