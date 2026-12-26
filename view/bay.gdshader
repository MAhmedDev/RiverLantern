shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// The bay behind the title: evening sky lying on the water, with a road of light under the sun.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 silt : source_color = vec3(0.3, 0.2, 0.1);      // a river carries half the country with it
uniform float muddy = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float far = smoothstep(-0.22, -0.02, v.y);
	float a = texture(noise_tex, vec2(wp.x / 46.0, wp.z / 15.0 + TIME * 0.010)).r; float b = texture(noise_tex, vec2(wp.x / 17.0 + TIME * 0.006, wp.z / 6.0 + TIME * 0.020)).g; float w = a * 0.55 + b * 0.45;
	vec3 c = mix(vec3(0.045, 0.070, 0.150), vec3(0.62, 0.31, 0.24), far); c = mix(c, c * 1.55 + vec3(0.05, 0.02, 0.01), smoothstep(0.48, 0.66, w)); c *= 0.80 + 0.30 * smoothstep(0.40, 0.55, b);
	c = mix(c, IN(silt) * (0.35 + 1.5 * far) * (0.8 + 0.4 * w), muddy);
	vec2 s = normalize(vec2(-0.4067, -0.9135)); float road = pow(max(0.0, dot(normalize(v.xz), s)), 160.0) * smoothstep(0.46, 0.68, w + far * 0.10);
	ALBEDO = c + vec3(1.0, 0.62, 0.30) * road * 1.5;
	OUT_ALBEDO
}
