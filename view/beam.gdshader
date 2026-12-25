shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A soft shaft of light that always faces the camera around its upright axis.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0);
uniform float life = 1.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 to = normalize((CAMERA_POSITION_WORLD - o) * vec3(1.0, 0.0, 1.0)); vec3 side = vec3(to.z, 0.0, -to.x);
	vec3 w = o + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0); float y = 1.0 - UV.y;
	float n = texture(noise_tex, vec2(UV.x * 0.7, UV.y * 0.6 + TIME * 0.7)).r;
	float a = exp(-x * x * (6.0 + 30.0 * (1.0 - life))) * (1.0 - smoothstep(0.35, 1.0, y)) * smoothstep(0.0, 0.03, y) * (0.55 + 0.9 * n) * smoothstep(1.0, 0.85, x);
	ALBEDO = mix(IN(color), vec3(1.0), exp(-x * x * 60.0) * 0.7) * 1.7; ALPHA = clamp(a * life, 0.0, 1.0);
}
