shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A strip of ground that is about to be crossed by a charge or a heavy shot. It fills from the caster outward
// and is full at the moment the ability comes out.
uniform vec4 color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float fill = 0.0;
uniform vec2 size = vec2(8.0, 1.0);
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.10 - w.y, 0.0);
}
void fragment() {
	float along = UV.x * size.x; float y = abs(UV.y * 2.0 - 1.0) * size.y * 0.5; float side = size.y * 0.5 - y;
	float rim = 1.0 - smoothstep(0.03, 0.10, side); float reached = step(UV.x, fill);
	float front = exp(-pow((along - fill * size.x) * 2.2, 2.0));
	float chevron = smoothstep(0.30, 0.42, abs(fract(along * 0.55 + y * 0.8 - TIME * 1.6) - 0.5)) * reached;
	float ends = smoothstep(0.0, 0.5, along) * smoothstep(0.0, 1.2, size.x - along);
	ALBEDO = IN(color.rgb) * (1.0 + rim * 0.8 + front);
	ALPHA = clamp(rim * 0.85 + 0.12 + reached * 0.16 + chevron * 0.16 + front * 0.5, 0.0, 0.92) * ends * color.a;
	OUT_ALBEDO
}
