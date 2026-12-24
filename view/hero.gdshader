shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Sculpted characters. Colour, baked contact shade, roughness, metal and glow live on the mesh; fine weave, scratches and grain
// come from tiling textures projected in the rest pose, so they stay glued to the body while it moves.
uniform sampler2D cloth_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 flash : source_color = vec4(1.0, 0.25, 0.2, 0.0);
uniform vec4 rim : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float rim_power = 0.55;
uniform float dissolve = 0.0;
varying vec3 rest; varying vec4 surf;
void vertex() { rest = CUSTOM0.xyz; surf = vec4(UV, UV2); }
vec3 tri_n(sampler2D t, vec3 p, vec3 w) { return (texture(t, p.zy).xyz * w.x + texture(t, p.xz).xyz * w.y + texture(t, p.xy).xyz * w.z) * 2.0 - 1.0; }
void fragment() {
	float kind = floor(surf.z + 0.5); float glow = surf.w;
	vec3 fc = cross(dFdx(rest), dFdy(rest)); vec3 w = pow(abs(fc / max(length(fc), 1e-9)) + 0.02, vec3(3.0)); w /= w.x + w.y + w.z;
	vec3 c = COLOR.rgb; float rough = surf.x; float metal = surf.y;
	float nz = texture(noise_tex, rest.xy * 1.9 + rest.z).g; float grime = texture(noise_tex, rest.zy * 0.8 + rest.x * 0.5).r;
	vec3 d = vec3(0.0); float k = 0.0;
	if (kind == 1.0) { d = tri_n(cloth_n, rest * 1.6, w); k = 0.30; c *= 0.86 + 0.26 * grime; }
	else if (kind == 3.0) { d = tri_n(metal_n, rest * 1.3, w); k = 0.7; float o = texture(metal_o, rest.xy * 1.3).g; rough = clamp(rough * (0.62 + o * 0.95), 0.12, 0.9); c *= 0.78 + 0.34 * grime; }
	else if (kind == 2.0 || kind == 7.0) { d = tri_n(metal_n, rest * 2.2, w); k = 0.45; rough = clamp(rough + (nz - 0.5) * 0.3, 0.2, 1.0); }
	else if (kind == 0.0) { SSS_STRENGTH = 0.35; rough = clamp(rough + (nz - 0.5) * 0.12, 0.3, 0.8); c *= 0.95 + 0.10 * nz; }
	if (!(dot(NORMAL, NORMAL) > 0.5)) { NORMAL = vec3(0.0, 0.0, 1.0); }   // a broken normal would bloom into a white blob
	NORMAL = normalize(NORMAL + d * vec3(1.0, 1.0, 0.0) * k * 0.5);
	if (kind == 8.0) { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); EMISSION = c * (0.18 + f * 1.5) * glow; c *= 0.55; rough = 0.06; SPECULAR = 0.8; }
	if (kind == 6.0) { float fl = 0.85 + 0.15 * sin(TIME * 7.0 + rest.y * 9.0) * sin(TIME * 4.3 + rest.x * 5.0); EMISSION = c * glow * fl; }
	if (kind == 9.0) { CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.05; }
	ALBEDO = min(c * 1.14, vec3(1.0)); ROUGHNESS = rough; METALLIC = metal;
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.65;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	EMISSION += rim.rgb * edge * rim_power * (0.35 + 0.65 * COLOR.a) * (0.25 + c) + flash.rgb * flash.a * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * 2.6;   // a hit lights the outline and leaves the sculpt readable
	if (dissolve > 0.0) { float q = texture(noise_tex, rest.xy * 1.4 + rest.z * 0.6).g; if (q < dissolve) { discard; } EMISSION += vec3(1.0, 0.6, 0.2) * smoothstep(dissolve + 0.09, dissolve, q) * 4.0; }
}
