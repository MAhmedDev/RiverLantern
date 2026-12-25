shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://view/screen.gdshaderinc"
// The neighbours' umbrellas: coloured panels, wet and a little shiny, as dark as the street around them when nobody can see there.
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fog = mix(0.55, 1.0, texture(fog_tex, wp.xz / vec2(160.0, 100.0)).r);
	ALBEDO = COLOR.rgb * fog; ROUGHNESS = 0.35; SPECULAR = 0.5; BACKLIGHT = COLOR.rgb * 0.25;
	OUT_ALBEDO
}
