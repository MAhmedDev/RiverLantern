shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// Ground markers: warning circles that fill as they arm, burning fields, range rings, sweeping cuts and shock rings.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float fill = 0.0;
uniform float wedge = 6.3;
uniform float edge = 0.05;
uniform float body = 0.18;
uniform float style = 0.0;     // 0 plain ring, 1 warning with marks, 2 living field, 3 sweeping cut, 4 shock ring, 5 burning oven floor
uniform float life = 1.0;
uniform bool drape = true;     // lie on the ground, up banks and over stones, instead of cutting through them
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
void vertex() {
	if (drape) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.09 - w.y, 0.0);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x); float ang = abs(a);
	float cut = (1.0 - smoothstep(0.985, 1.0, r)) * (1.0 - smoothstep(wedge * 0.5 - 0.03, wedge * 0.5, ang));
	float rim = smoothstep(1.0 - edge * 2.2, 1.0 - edge, r) * (1.0 - smoothstep(1.0 - edge * 0.45, 1.0, r));
	float n = texture(noise_tex, p * 0.42 + vec2(TIME * 0.06, -TIME * 0.05)).r; float n2 = texture(noise_tex, p * 0.9 - vec2(TIME * 0.11, TIME * 0.04)).g;
	vec3 c = IN(color.rgb); float al = 0.0;
	if (style < 0.5) { al = clamp(body + rim * 0.85, 0.0, 1.0); c *= 1.0 + rim * 0.6; }
	else if (style < 1.5) {
		float marks = smoothstep(0.6, 0.9, sin(a * 28.0 + TIME * 1.5)) * smoothstep(0.80, 0.83, r) * (1.0 - smoothstep(0.90, 0.93, r));
		float front = exp(-pow((r - fill) * 16.0, 2.0)) * step(r, fill + 0.05); float inner = step(r, fill) * (0.16 + 0.16 * n);
		al = clamp(body * (0.5 + r * r) + rim * 0.95 + marks * 0.55 + front * 0.7 + inner, 0.0, 0.95); c *= 1.0 + rim * 0.9 + front * 1.2;
	} else if (style < 2.5) {
		float v = smoothstep(0.42, 0.74, n * 0.6 + n2 * 0.55); al = clamp((body * 0.9 + v * 0.55) * smoothstep(1.0, 0.75, r + (n - 0.5) * 0.25) + rim * 0.5 * (0.4 + n), 0.0, 0.9) * 0.48; c *= 0.75 + v * 1.7;
	} else if (style > 4.5) {       // an oven floor: coals and tongues of flame, with the side's colour round the rim
		float v = n * 0.62 + n2 * 0.55; float hot = smoothstep(0.36, 0.86, v); float tongue = smoothstep(0.80, 1.0, r + (n2 - 0.5) * 0.34) * (1.0 - smoothstep(0.93, 1.0, r));
		vec3 fire = mix(vec3(0.55, 0.05, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.25, 0.6, v)); fire = mix(fire, vec3(1.0, 0.70, 0.22), smoothstep(0.66, 0.92, v)); c = mix(fire * vec3(1.0, 0.72, 0.60), IN(color.rgb) * 1.5, rim * 0.85);
		al = clamp(0.42 + hot * 0.36 + tongue * 0.30 + rim * 0.8, 0.0, 0.94);
	} else if (style < 3.5) {
		float sweep = mix(-wedge * 0.5, wedge * 0.5, clamp((1.0 - life) * 1.7, 0.0, 1.0)); float lag = sweep - a; float arc = smoothstep(0.0, 0.05, lag) * exp(-max(lag, 0.0) * 2.6);
		float band = smoothstep(0.25, 0.92, r) * (0.55 + 0.9 * n2); al = clamp(arc * band * 1.35 + rim * arc, 0.0, 1.0); c = mix(c * 1.6, vec3(1.7), arc * arc * smoothstep(0.7, 1.0, r) * 0.8);
	} else {
		float w = 0.10 + 0.25 * life; float ring = smoothstep(1.0 - w, 1.0 - w * 0.25, r) * (1.0 - smoothstep(1.0 - w * 0.2, 1.0, r)); al = clamp(ring * (0.5 + 0.9 * n) + body * life * life * (1.0 - r) * 1.8, 0.0, 1.0); c = mix(c * 1.7, vec3(1.8), ring * life * 0.5);
	}
	ALBEDO = c; ALPHA = al * cut * color.a * (style > 2.5 && style < 4.5 ? min(1.0, life * 1.6) : 1.0);
	OUT_ALBEDO
}
