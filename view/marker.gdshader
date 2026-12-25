shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// Marks on the ground made by the player's own orders: where a click went, what is being attacked, where the hero is heading.
uniform vec4 color : source_color = vec4(1.0);
uniform float style = 0.0;     // 0 four arrowheads closing in, 1 brackets around a target, 2 a small mark at the end of the walk, 3 the player's own ring
instance uniform float age = 0.0;
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.10 - w.y, 0.0);
}
float aa(float d) { return 1.0 - smoothstep(-fwidth(d), fwidth(d), d); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float al = 0.0; vec3 c = IN(color.rgb);
	float quarter = 1.5707963;
	if (style < 0.5) {
		float k = 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 3.0);
		float a = mod(atan(p.y, p.x) + quarter, quarter) - quarter * 0.5; vec2 q = vec2(cos(a), abs(sin(a))) * r;
		float tip = mix(0.52, 0.16, k); float x = q.x - tip;
		float head = max(max(q.y - x * 0.80, x - 0.34), -(q.y - (x - 0.16) * 0.80));      // an arrowhead with a notch, pointing in
		float rim = abs(r - mix(0.16, 0.10, k)) - 0.022;
		float dark = aa(min(head, rim) - 0.035);
		al = max(aa(head), aa(rim)); c = mix(vec3(0.02, 0.03, 0.04), mix(c * 1.5, vec3(1.6), 0.45 * (1.0 - k)), al); al = max(al, dark * 0.55);
		al *= 1.0 - smoothstep(0.55, 1.0, age);
	} else if (style < 1.5) {
		float third = quarter * 4.0 / 3.0; float a = mod(atan(p.y, p.x) + TIME * 0.5, third) - third * 0.5;
		float arc = max(abs(r - 0.88) - 0.045, (abs(a) - 0.62) * r);
		al = aa(arc) * 0.85; float dark = aa(arc - 0.03); c = mix(vec3(0.03, 0.01, 0.01), c * 1.5, al); al = max(al, dark * 0.4) * clamp(age, 0.0, 1.0);
	} else if (style > 2.5) {
		float d = min(abs(r - 0.86) - 0.05, max(abs(p.y) - (0.98 - p.x) * 0.9, 0.90 - p.x)); al = aa(d); float dark = aa(d - 0.05);
		c = mix(vec3(0.0, 0.05, 0.02), c * 1.4, al); al = max(al, dark * 0.5) * clamp(age, 0.0, 1.0);
	} else {
		float beat = 0.5 + 0.5 * sin(TIME * 5.0); float d = min(abs(r - 0.62 - 0.10 * beat) - 0.07, r - 0.20); al = aa(d); float dark = aa(d - 0.08);
		c = mix(vec3(0.02, 0.03, 0.04), c * 1.3, al); al = max(al * 0.8, dark * 0.35) * clamp(age, 0.0, 1.0);
	}
	ALBEDO = c; ALPHA = clamp(al, 0.0, 1.0) * color.a;
	OUT_ALBEDO
}
