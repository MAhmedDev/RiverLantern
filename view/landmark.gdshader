shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// The landmarks, gates and walls sculpted by tools/make_landmarks.py. Vertex data: colour + baked shading, roughness + metal, surface kind + glow.
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float dusk = 0.0;            // 0 late sun, 1 night: windows and lamps come up as the sky goes down
uniform float moss = 0.14;
uniform bool use_fog = true;
uniform float mossy = 1.0;
uniform float power = 1.0;  // 0 when this light has been put out
varying vec3 rest; varying vec4 surf; varying vec3 base; varying float up_n;
void vertex() { rest = VERTEX; surf = vec4(UV, UV2); base = MODEL_MATRIX[3].xyz; up_n = normalize(mat3(MODEL_MATRIX) * NORMAL).y; }
vec3 tri_n(sampler2D s, vec3 p, vec3 w) { return (texture(s, p.zy).xyz * w.x + texture(s, p.xz).xyz * w.y + texture(s, p.xy).xyz * w.z) * 2.0 - 1.0; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float kind = floor(surf.z + 0.5); float glow = surf.w; vec3 p = rest;
	vec3 fc = cross(dFdx(rest), dFdy(rest)); vec3 w = pow(abs(fc / max(length(fc), 1e-9)) + 0.02, vec3(3.0)); w /= w.x + w.y + w.z;
	vec3 c = COLOR.rgb; float rough = surf.x; float metal = surf.y; float ao = COLOR.a; vec3 d = vec3(0.0); float k = 0.0; vec3 e = vec3(0.0);
	float grime = texture(noise_tex, p.zy * 0.23 + p.x * 0.17).r; float nz = texture(noise_tex, p.xy * 0.61 + p.z * 0.37).g; float night = mix(0.40, 1.0, dusk);
	if (kind == 5.0) {
		vec3 r = IN(texture(rock_a, p.zy * 0.34).rgb) * w.x + IN(texture(rock_a, p.xz * 0.34).rgb) * w.y + IN(texture(rock_a, p.xy * 0.34).rgb) * w.z;
		c *= 0.45 + r * 1.55; d = tri_n(rock_n, p * 0.34, w); k = 0.9; rough = clamp(rough + (nz - 0.5) * 0.2, 0.3, 1.0);
		float mo = smoothstep(0.66, 1.05, up_n * 0.92 + (grime - 0.5) * 1.3) * moss * mossy; c = mix(c, vec3(0.075, 0.095, 0.036) * (0.6 + nz), mo); rough = mix(rough, 0.95, mo);
	}
	else if (kind == 7.0 || kind == 4.0) { d = tri_n(bark_n, p * vec3(1.1, 0.45, 1.1), w); k = 0.6; c *= 0.74 + 0.50 * nz; }
	else if (kind == 3.0) { d = tri_n(metal_n, p * 0.6, w); k = 0.7; rough = clamp(rough * (0.8 + nz * 0.5), 0.15, 0.95); c *= 0.76 + 0.38 * grime; }
	else if (kind == 10.0) {      // palm leaf: straws running down from the middle of the roof
		float a = atan(p.z, p.x) * 4.0; float r = length(p.xz);
		float straw = texture(noise_tex, vec2(a * 1.9, r * 0.10)).g * 0.6 + texture(noise_tex, vec2(a * 4.7, r * 0.16 + 0.4)).r * 0.4; float row = fract(r * 2.6 + texture(noise_tex, vec2(a * 0.8, 0.3)).r * 0.55);
		c *= (0.42 + 1.05 * smoothstep(0.28, 0.72, straw)) * mix(0.66, 1.08, smoothstep(0.0, 0.35, row)); float old_ = smoothstep(0.35, 0.60, texture(noise_tex, vec2(a * 0.6, r * 0.5 + 0.7)).b); c *= mix(vec3(0.80, 0.74, 0.62), vec3(0.50, 0.49, 0.50), old_);      // a year of rain turns it grey
		d = vec3((straw - 0.5) * 1.2, 0.0, 0.0); k = 0.8;
	}
	else if (kind == 1.0) {
		c *= 0.80 + 0.36 * nz;
	}
	if (kind == 6.0) { float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4); e = c * (0.35 + 0.75 * core) * glow * night * (0.93 + 0.07 * sin(TIME * 9.0 + base.x + rest.y * 3.0)) * power; c *= 0.25; }
	else if (glow > 0.0) { e = c * vec3(1.0, 0.72, 0.40) * glow * 1.5 * night * power; }
	NORMAL = normalize(NORMAL + d * vec3(1.0, 1.0, 0.0) * k * 0.5);
	if (use_fog) { vec2 uv = base.xz / vec2(160.0, 100.0); float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0); float fog = mix(0.6, texture(fog_tex, uv).r, inside); c *= mix(vec3(0.30, 0.34, 0.46), vec3(1.0), fog); e *= mix(0.6, 1.0, fog); }
	ALBEDO = min(c, vec3(1.0)) * mix(1.0, 0.80, dusk); ROUGHNESS = rough; METALLIC = metal; AO = ao; AO_LIGHT_AFFECT = 0.55; EMISSION = e;
	OUT_ALBEDO OUT_EMISSION
}
