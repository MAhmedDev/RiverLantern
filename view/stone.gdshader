shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// Triplanar rock or bark for props, with moss settling on upward faces.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 2.6;
uniform float moss = 0.75;
uniform bool use_fog = true;
uniform float dusk = 0.0;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp; varying vec3 wn; varying vec3 tint; varying vec3 base;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL); tint = COLOR.rgb;
}
void fragment() {
	vec3 n0 = normalize(wn); vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z;
	vec2 ux = vec2(wp.z, -wp.y) / scale; vec2 uy = wp.xz / scale; vec2 uz = vec2(wp.x, -wp.y) / scale;
	vec3 a = IN(texture(tex_a, ux).rgb) * w.x + IN(texture(tex_a, uy).rgb) * w.y + IN(texture(tex_a, uz).rgb) * w.z;
	vec3 o = texture(tex_o, ux).rgb * w.x + texture(tex_o, uy).rgb * w.y + texture(tex_o, uz).rgb * w.z;
	vec2 dx = texture(tex_n, ux).rg * 2.0 - 1.0; vec2 dy = texture(tex_n, uy).rg * 2.0 - 1.0; vec2 dz = texture(tex_n, uz).rg * 2.0 - 1.0;
	vec3 n = normalize(n0 + vec3(0.0, dx.y, dx.x) * w.x + vec3(dy.x, 0.0, -dy.y) * w.y + vec3(dz.x, dz.y, 0.0) * w.z);
	a *= tint;
	float mo = smoothstep(0.55, 0.9, n.y + (o.b - 0.5) * 0.5) * moss;
	a = mix(a, vec3(0.10, 0.15, 0.045) * (0.6 + o.b), mo);
	vec2 uv = base.xz / vec2(160.0, 100.0);
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float fog = use_fog ? mix(0.35, texture(fog_tex, uv).r, inside) : 1.0;
	ALBEDO = a * mix(vec3(0.20, 0.24, 0.36), vec3(1.0), fog) * mix(vec3(1.0), vec3(0.64, 0.68, 0.78), dusk);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = o.r; AO_LIGHT_AFFECT = 0.5; ROUGHNESS = mix(o.g, 0.95, mo);
	OUT_ALBEDO
}
