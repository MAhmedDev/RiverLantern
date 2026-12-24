shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Sculpted ground: cobbles, leaf litter, moss and cliff rock blended by painted mask, slope and stone height.
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ridge_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ridge_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ridge_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marsh_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marsh_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marsh_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 area = vec2(240.0, 180.0);
uniform vec2 margin = vec2(40.0, 40.0);
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp; varying float hollow;

float h_at(vec2 xz) { return textureLod(height_tex, (xz + margin) / area, 0.0).r; }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += h_at(wp.xz);
	wp.y = VERTEX.y;
	float e = 0.35;
	float hi = 0.0; for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; vec2 o = vec2(cos(a), sin(a)); hi += clamp((h_at(wp.xz + o * 0.9) - wp.y) / 0.9, 0.0, 1.4) + clamp((h_at(wp.xz + o * 2.2) - wp.y) / 2.2, 0.0, 1.2); }
	hollow = 1.0 - clamp(hi / 12.0 * 1.35, 0.0, 0.72);
	NORMAL = normalize(vec3(h_at(wp.xz - vec2(e, 0.0)) - h_at(wp.xz + vec2(e, 0.0)), 2.0 * e, h_at(wp.xz - vec2(0.0, e)) - h_at(wp.xz + vec2(0.0, e))));
}
vec3 bend(vec3 n, vec3 t, float k) { vec2 d = (t.xy * 2.0 - 1.0) * k; return normalize(n + vec3(d.x, 0.0, -d.y)); }
void fragment() {
	vec2 p = wp.xz;
	float e = 0.2;
	vec3 n0 = normalize(vec3(h_at(p - vec2(e, 0.0)) - h_at(p + vec2(e, 0.0)), 2.0 * e, h_at(p - vec2(0.0, e)) - h_at(p + vec2(0.0, e))));
	vec3 big = texture(noise_tex, p / 61.0).rgb;
	vec3 mid = texture(noise_tex, p / 17.0).rgb;
	vec2 jit = (mid.rg - 0.5) * 1.1;
	vec4 m = texture(mask, (p + jit) / vec2(160.0, 100.0));
	float inside = step(0.0, p.x) * step(p.x, 160.0) * step(0.0, p.y) * step(p.y, 100.0);
	m *= inside;
	float south = smoothstep(42.0, 58.0, p.y + (big.r - 0.5) * 14.0);
	// Natural ground
	vec2 g = p / 5.2;
	vec2 gx = dFdx(g); vec2 gy = dFdy(g); vec3 ca = vec3(0.0); vec3 cn = vec3(0.0); vec3 co = vec3(0.0);
	if (south < 0.999) { ca = textureGrad(ridge_a, g, gx, gy).rgb; cn = textureGrad(ridge_n, g, gx, gy).rgb; co = textureGrad(ridge_o, g, gx, gy).rgb; }
	if (south > 0.001) { vec2 q = g * 1.15; vec2 qx = gx * 1.15; vec2 qy = gy * 1.15; ca = mix(ca, textureGrad(marsh_a, q, qx, qy).rgb, south); cn = mix(cn, textureGrad(marsh_n, q, qx, qy).rgb, south); co = mix(co, textureGrad(marsh_o, q, qx, qy).rgb, south); }
	// Where people walk, the litter is trodden flat: quieter colour, so characters stand out from the ground
	float trod = clamp(m.r * 1.6 - 0.3, 0.0, 1.0);
	vec3 plain = mix(textureLod(ridge_a, g, 6.0).rgb, textureLod(marsh_a, g, 6.0).rgb, south);
	ca = mix(ca, plain * (0.70 + 0.35 * mid.g), trod * 0.52);
	cn = mix(cn, vec3(0.5, 0.5, 1.0), trod * 0.35);
	float bald = smoothstep(0.55, 0.8, mid.b) * 0.45 + trod * smoothstep(0.45, 0.75, big.g) * 0.25;
	ca = mix(ca, vec3(0.16, 0.115, 0.07) * (0.7 + mid.r * 0.6), bald);
	// Old road: stones win where they stand proud of the litter
	vec2 r = (p + vec2(sin(p.y * 0.23 + 1.3) + 0.5 * sin(p.y * 0.51 + p.x * 0.17), sin(p.x * 0.19) + 0.5 * sin(p.x * 0.43 - p.y * 0.21)) * 0.55) / 4.8;
	vec3 ra = vec3(0.0); vec3 rn = vec3(0.5, 0.5, 1.0); vec3 ro = vec3(1.0, 0.9, 0.0); vec2 rx = dFdx(r); vec2 ry = dFdy(r);
	if (m.g > 0.01) { ra = textureGrad(cobble_a, r, rx, ry).rgb; rn = textureGrad(cobble_n, r, rx, ry).rgb; ro = textureGrad(cobble_o, r, rx, ry).rgb;
		// Joints packed with earth and moss instead of black gaps; some stretches have sunk almost out of sight
		vec3 fill = mix(vec3(0.150, 0.118, 0.080), vec3(0.085, 0.120, 0.050), south * 0.6 + 0.4 * smoothstep(0.5, 0.7, mid.r)) * (0.75 + 0.5 * mid.g);
		float sunk = smoothstep(0.50, 0.74, big.b * 0.55 + mid.b * 0.45);
		float joint = smoothstep(0.52 + sunk * 0.22, 0.20 + sunk * 0.22, ro.b);
		ra = mix(ra, vec3(dot(ra, vec3(0.3, 0.55, 0.15))) * vec3(1.02, 0.98, 0.92), 0.35);
		ra = mix(ra, fill, joint * 0.72); ro.r = mix(ro.r, 1.0, joint * 0.55); rn = mix(rn, vec3(0.5, 0.5, 1.0), 0.12 + 0.35 * sunk);
	}
	float road = clamp((m.g * 1.7 - 0.55 + (ro.b - co.b) * 0.75 + (big.g - 0.5) * 0.5) * 2.6, 0.0, 1.0);
	vec3 a = mix(ca, ra * 1.25, road);
	vec3 o = mix(co, ro, road);
	vec3 n = bend(n0, mix(cn, rn, road), mix(0.75, 1.15, road));
	// Cliffs: rock projected from the side
	float cliff = smoothstep(0.86, 0.66, n0.y + (co.b - 0.5) * 0.18);
	if (cliff > 0.001) {
		vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z;
		vec2 ux = vec2(wp.z, -wp.y) / 5.0; vec2 uy = p / 5.0; vec2 uz = vec2(wp.x, -wp.y) / 5.0;
		vec3 ka = texture(rock_a, ux).rgb * w.x + texture(rock_a, uy).rgb * w.y + texture(rock_a, uz).rgb * w.z;
		vec3 ko = texture(rock_o, ux).rgb * w.x + texture(rock_o, uy).rgb * w.y + texture(rock_o, uz).rgb * w.z;
		vec2 dx = texture(rock_n, ux).rg * 2.0 - 1.0; vec2 dz = texture(rock_n, uz).rg * 2.0 - 1.0;
		vec3 kn = normalize(n0 + vec3(0.0, dx.y, dx.x) * w.x * 0.9 + vec3(dz.x, dz.y, 0.0) * w.z * 0.9);
		ka *= mix(vec3(1.18, 1.0, 0.84), vec3(0.78, 0.92, 0.88), south);
		a = mix(a, ka, cliff); o = mix(o, ko, cliff); n = normalize(mix(n, kn, cliff));
	}
	// Damp banks and river bed
	float wet = smoothstep(0.10, -0.12, wp.y) * inside;
	a = mix(a, vec3(0.105, 0.095, 0.070) * (0.7 + 0.6 * mid.g), wet * 0.62);
	a *= mix(1.0, 0.50, wet);
	float rough = mix(o.g, 0.22, wet * 0.8);
	a *= 0.72 + 0.36 * big.b;
	a = mix(vec3(dot(a, vec3(0.3, 0.55, 0.15))), a, 0.82) * vec3(0.94, 0.98, 1.06);
	float fog = mix(0.35, texture(fog_tex, p / vec2(160.0, 100.0)).r, inside);
	ALBEDO = a * mix(vec3(0.20, 0.24, 0.36), vec3(1.0), fog);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = o.r * hollow; AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = rough; SPECULAR = 0.4;
}
