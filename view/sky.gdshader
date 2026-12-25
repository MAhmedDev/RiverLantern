shader_type sky;
#include "res://view/screen.gdshaderinc"
// Late golden hour: warm horizon, indigo overhead, lit clouds and first stars.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;       // 1: the last night of the year, over the title
void sky() {
	vec3 d = EYEDIR; float up = clamp(d.y, -0.2, 1.0);
	vec3 col = mix(vec3(1.0, 0.50, 0.20), vec3(0.62, 0.30, 0.34), smoothstep(0.0, 0.16, up));
	col = mix(col, vec3(0.17, 0.17, 0.38), smoothstep(0.10, 0.42, up));
	col = mix(col, vec3(0.035, 0.05, 0.15), smoothstep(0.35, 1.0, up));
	float s = max(0.0, dot(d, LIGHT0_DIRECTION));
	col += vec3(1.0, 0.55, 0.22) * (pow(s, 6.0) * 0.35 + pow(s, 60.0) * 0.7) + vec3(1.0, 0.85, 0.6) * smoothstep(0.9993, 0.9997, s) * 9.0;
	col = mix(col, mix(vec3(0.115, 0.085, 0.17), vec3(0.012, 0.018, 0.06), smoothstep(0.0, 0.45, up)), night);
	if (up > 0.015) {
		vec2 uv = d.xz / (up + 0.14);
		float a = texture(noise_tex, uv * 0.10 + vec2(TIME * 0.0012, 0.0)).r; float b = texture(noise_tex, uv * 0.31 - vec2(TIME * 0.002, 0.0)).g;
		float c = smoothstep(0.50, 0.86, a * 0.72 + b * 0.36) * smoothstep(0.015, 0.14, up);
		float edge = smoothstep(0.50, 0.68, a * 0.72 + b * 0.36);
		vec3 lit = mix(vec3(1.25, 0.62, 0.34), vec3(0.34, 0.24, 0.40), edge) * (0.65 + 0.9 * pow(s, 3.0)) * (1.0 - 0.88 * night);
		col = mix(col, lit, c * 0.85);
		if (!AT_CUBEMAP_PASS) {
		vec2 g = floor(d.xz / (up + 0.3) * 150.0); float r = fract(sin(dot(g, vec2(12.9, 78.2))) * 43758.5);
		col += vec3(0.9, 0.95, 1.0) * step(0.9965, r) * smoothstep(0.35 - 0.30 * night, 0.8 - 0.55 * night, up) * (1.0 - c) * (0.5 + 0.5 * sin(TIME * 2.0 + r * 900.0));
		}
	}
	COLOR = mix(col, vec3(0.20, 0.13, 0.13), smoothstep(0.0, -0.15, d.y));
	OUT_SKY
}
