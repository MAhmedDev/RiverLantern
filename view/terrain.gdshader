shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// Sculpted ground: volcanic paving, steps, promenade and rock blended by painted mask, slope and stone height.
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plan : filter_linear, repeat_disable;      // distance along the lane, distance from its middle, distance into blocked ground, lane heading
uniform sampler2D lamp_tex : filter_linear, repeat_disable, hint_default_black;
uniform float dusk = 0.0;
uniform vec2 hearth = vec2(1.0);                                // each side's Great Oven: 0 once it is out
uniform vec2 area = vec2(240.0, 180.0);
uniform vec2 margin = vec2(40.0, 40.0);
uniform vec2 core_at = vec2(16.0, 50.0);                        // the western Great Oven and the well where its heroes come back
uniform vec2 well_at = vec2(6.0, 50.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Many browsers let a shader read only 16 textures, and Godot needs some of those itself: 12 is the most a shader here may have. So the ground
// does without its maps of hollows, roughness and height, and takes their averages.
#define COBBLE_O(at_, dx_, dy_) vec3(0.845, 0.765, 0.562)
#define SLAB_O(at_, dx_, dy_) vec3(0.912, 0.658, 0.652)
#define ROCK_O(qa_, qb_, qc_, part_) vec3(0.927, 0.846, 0.490)
#else
uniform sampler2D cobble_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_o : filter_linear_mipmap_anisotropic, repeat_enable;
#define COBBLE_O(at_, dx_, dy_) textureGrad(cobble_o, at_, dx_, dy_).rgb
#define SLAB_O(at_, dx_, dy_) textureGrad(slab_o, at_, dx_, dy_).rgb
#define ROCK_O(qa_, qb_, qc_, part_) (texture(rock_o, qa_).rgb * part_.x + texture(rock_o, qb_).rgb * part_.y + texture(rock_o, qc_).rgb * part_.z)
#endif
const float INLAY = 0.80;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 wp; varying float hollow;

float h_at(vec2 xz) { return textureLod(height_tex, (xz + margin) / area, 0.0).r; }
global uniform float rained;          // rain on the streets, 0 to 1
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
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// Rings of cut stone round a centre. Returns joint (0 in the gap, 1 on the stone) and a random number per stone.
vec2 rings(vec2 q, float w, float len) {
	float r = length(q); float i = floor(r / w); float n = max(5.0, floor(6.2832 * (i + 0.5) * w / len)); float a = atan(q.y, q.x) / 6.2832 * n + i * 0.37; float f = fract(a); float g = fract(r / w);
	float gap = min(min(g, 1.0 - g) * w, min(f, 1.0 - f) * 6.2832 * r / n); float aa = fwidth(r) * 0.8; return vec2(smoothstep(0.025 - aa, 0.055 + aa, gap), hash(vec2(floor(a), i)));
}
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
	// Everywhere: dark volcanic paving, worn smooth, in slabs laid at a slant; warmer in the old town, cooler by the water
	{ vec2 q = mat2(vec2(0.78, 0.62), vec2(-0.62, 0.78)) * p / 4.6; vec2 qx = dFdx(q); vec2 qy = dFdy(q); ca = IN(textureGrad(slab_a, q, qx, qy).rgb); cn = textureGrad(slab_n, q, qx, qy).rgb; co = SLAB_O(q, qx, qy); ca = vec3(dot(ca, vec3(0.3, 0.55, 0.15))) * mix(vec3(1.12, 0.98, 0.84), vec3(0.92, 0.96, 1.00), south) * (0.78 + 0.35 * mid.g); }
#ifdef TOWN_IQUITOS
	// Red clay, trodden hard, with the marks of the last rain; grass comes back wherever nobody walks
	vec3 fine = texture(noise_tex, p / 3.1).rgb; vec3 grit = texture(noise_tex, p / 0.83).rgb;
	ca = mix(vec3(0.225, 0.128, 0.070), vec3(0.150, 0.098, 0.062), smoothstep(0.38, 0.66, mid.g * 0.6 + fine.r * 0.4)) * (0.74 + 0.34 * fine.g + 0.22 * grit.r); cn = vec3(0.5 + (fine.r - 0.5) * 0.35, 0.5 + (fine.b - 0.5) * 0.35, 1.0); co = vec3(1.0, 0.86 - 0.25 * smoothstep(0.55, 0.7, mid.b), 0.55);
	float weeds = smoothstep(0.50, 0.66, fine.b * 0.55 + grit.g * 0.25 + mid.r * 0.30); ca = mix(ca, vec3(0.070, 0.110, 0.030) * (0.6 + 0.9 * grit.g), weeds * 0.75);
#endif
#ifdef TOWN_KINSHASA
	// Laterite: red earth swept every morning, with the marks of the broom still in it
	vec3 fine = texture(noise_tex, p / 3.1).rgb; vec3 grit = texture(noise_tex, p / 0.83).rgb;
	ca = mix(vec3(0.250, 0.128, 0.068), vec3(0.176, 0.100, 0.060), smoothstep(0.36, 0.66, mid.g * 0.6 + fine.r * 0.4)) * (0.76 + 0.32 * fine.g + 0.18 * grit.r);
	float br = length(fract(p / 3.4 + mid.rg * 0.5) - vec2(0.5, 1.1)); float px_ = fwidth(br * 30.0); ca *= 1.0 - 0.13 * smoothstep(0.35, 0.9, sin(br * 30.0 * 6.2832 * 0.5)) * smoothstep(1.2, 0.3, px_) * smoothstep(0.42, 0.56, fine.b);
	cn = vec3(0.5 + (fine.r - 0.5) * 0.30, 0.5 + (fine.b - 0.5) * 0.30, 1.0); co = vec3(1.0, 0.92, 0.55);
	ca = mix(ca, vec3(0.105, 0.108, 0.036) * (0.6 + 0.9 * grit.g), smoothstep(0.56, 0.70, fine.b * 0.55 + grit.g * 0.25 + mid.r * 0.30) * 0.55);
#endif

	// Where people walk, the litter is trodden flat: quieter colour, so characters stand out from the ground
	float trod = clamp(m.r * 1.6 - 0.3, 0.0, 1.0);
	vec3 plain = vec3(dot(ca, vec3(0.333)));

	cn = mix(cn, vec3(0.5, 0.5, 1.0), trod * 0.35);
	float bald = smoothstep(0.62, 0.80, mid.b) * 0.22;
	ca = mix(ca, vec3(0.20, 0.17, 0.13) * (0.7 + mid.r * 0.6), bald);
	// Three roads, laid along their lanes: worn cobbles on the ridge, dressed flagstones on the causeway, boards over the marsh
	vec4 pl = texture(plan, (p + margin) / area); float s = pl.r; float t = pl.g; float land = pl.b; vec2 go = vec2(cos(pl.a), sin(pl.a)); vec2 across = vec2(-go.y, go.x);
	vec3 ra = vec3(0.0); vec3 rn = vec3(0.5, 0.5, 1.0); vec3 ro = vec3(1.0, 0.9, 0.0); float road = 0.0; float firm = 1.15;
	float ea = fwidth(t); float edge = smoothstep(3.42 + ea, 3.42 - ea, abs(t)) * smoothstep(0.04, 0.12, m.g); float gutter = smoothstep(0.10 + ea, 0.04, abs(abs(t) - 3.34));
	if (m.g > 0.01) {
		float zone = p.y + (mid.r - 0.5) * 3.0;
		vec2 r = vec2(t + 0.35 * sin(s * 0.37), s) / 4.8; vec2 rx = dFdx(r); vec2 ry = dFdy(r);
#ifdef TOWN_IQUITOS
		vec3 pit_ = texture(noise_tex, vec2(t, s) / 2.7).rgb; road = edge; rn = vec3(0.5, 0.5, 1.0); ro = vec3(1.0, 0.8, 0.5);
		if (zone < 33.0) {         // the Malecon: cement tiles in two worn colours, a quarter circle in each corner
			vec2 g_ = vec2(t, s) / 0.86; vec2 f_ = fract(g_) - 0.5; vec2 i_ = floor(g_); float flip = step(0.5, fract((i_.x + i_.y) * 0.5)); float px = max(fwidth(g_.x), fwidth(g_.y)); float soft = smoothstep(0.7, 0.2, px); f_.x *= mix(1.0, -1.0, flip);
			float arc = min(abs(length(f_ - 0.5) - 0.5), abs(length(f_ + 0.5) - 0.5)); float band = smoothstep(0.15 + px, 0.15 - px, arc) * soft + 0.42 * (1.0 - soft);
			ra = mix(vec3(0.262, 0.230, 0.182), vec3(0.196, 0.136, 0.104), band) * (0.72 + 0.32 * pit_.g + 0.20 * hash(i_)); float joint = smoothstep(0.47 - px, 0.5, max(abs(f_.x), abs(f_.y))) * soft; ra = mix(ra, vec3(0.085, 0.070, 0.052), joint * 0.65); ra = mix(ra, vec3(0.180, 0.112, 0.066), smoothstep(0.56, 0.72, pit_.b * 0.6 + mid.b * 0.4) * 0.65); ro = vec3(1.0, 0.62, 0.5);
			float curb = smoothstep(2.86, 2.90, abs(t)); ra = mix(ra, vec3(0.250, 0.225, 0.180) * (0.8 + 0.3 * hash(vec2(floor(s / 1.1), 3.0))), curb); firm = 0.7;
		} else if (zone < 64.0) {  // the Island: river stones set in clay, a run of boards down the middle for the days it floods
			vec2 r_ = vec2(t, s) / 4.8; ra = IN(textureGrad(cobble_a, r_, dFdx(r_), dFdy(r_)).rgb); rn = textureGrad(cobble_n, r_, dFdx(r_), dFdy(r_)).rgb; ro = COBBLE_O(r_, dFdx(r_), dFdy(r_)); ra = vec3(dot(ra, vec3(0.3, 0.55, 0.15))) * vec3(1.14, 0.95, 0.76); ra = mix(vec3(0.165, 0.118, 0.080), ra, 0.55); ra = mix(ra, vec3(0.200, 0.118, 0.066) * (0.7 + 0.6 * pit_.g), smoothstep(0.40, 0.60, pit_.r * 0.5 + mid.b * 0.5) * 0.80); ro.r = mix(ro.r, 1.0, 0.5); rn = mix(rn, vec3(0.5, 0.5, 1.0), 0.4);
			float k_ = s / 0.38; float id = floor(k_); float px = fwidth(k_); float soft = smoothstep(0.7, 0.2, px); float run = smoothstep(0.78, 0.74, abs(t + 0.05 * sin(id * 2.3))); vec3 wood_ = vec3(0.225, 0.155, 0.095) * (0.66 + 0.55 * mix(0.5, hash(vec2(id, 1.0)), soft)) * (0.75 + 0.5 * texture(noise_tex, vec2(t * 0.35, k_ * 0.35)).g); wood_ *= 1.0 - 0.6 * smoothstep(0.10, 0.0, min(fract(k_), 1.0 - fract(k_))) * soft; ra = mix(ra, wood_, run); rn = mix(rn, vec3(0.5, 0.5, 1.0), run); ro = mix(ro, vec3(1.0, 0.78, 0.5), run); firm = 0.8;
		} else {                   // the Long Pier: boards across, no two sawn alike
			float k_ = s / 0.46; float id = floor(k_); float px = fwidth(k_); float soft = smoothstep(0.7, 0.2, px); float cut_ = (hash(vec2(id, 7.0)) - 0.5) * 3.6; float half_ = step(cut_, t); float h_ = hash(vec2(id, 2.0 + half_));
			vec3 grain = texture(noise_tex, vec2(t * 0.16 + h_ * 3.0, k_ * 0.55)).rgb; ra = mix(vec3(0.245, 0.170, 0.105), vec3(0.205, 0.178, 0.145), h_) * (0.66 + 0.42 * mix(0.5, hash(vec2(id, 4.0 + half_)), soft)) * (0.66 + 0.62 * grain.g);
			float seam_ = smoothstep(0.085, 0.0, min(fract(k_), 1.0 - fract(k_))) * soft + smoothstep(0.03, 0.01, abs(t - cut_)) * soft; ra = mix(ra, vec3(0.030, 0.022, 0.016), clamp(seam_, 0.0, 1.0) * 0.85); float beam = smoothstep(2.98, 3.02, abs(t)); ra = mix(ra, vec3(0.190, 0.125, 0.075) * (0.7 + 0.6 * texture(noise_tex, vec2(t, s * 0.12)).g), beam);
			float nail = smoothstep(0.055, 0.035, length(vec2(abs(abs(t) - 2.72), (fract(k_) - 0.5) * 0.46))); ra = mix(ra, vec3(0.05), nail * 0.8 * soft); ro = vec3(1.0, 0.78, 0.5); firm = 0.6;
		}
#elif defined(TOWN_KINSHASA)
		vec3 pit_ = texture(noise_tex, vec2(t, s) / 2.7).rgb; road = edge; rn = vec3(0.5, 0.5, 1.0); ro = vec3(1.0, 0.85, 0.5); vec3 dust = vec3(0.215, 0.118, 0.068) * (0.75 + 0.5 * pit_.g);
		if (zone < 30.0) {         // the Far Bank: six-sided concrete pavers, half of them back under the earth
			vec2 g_ = vec2(t, s) / 0.50; vec2 r_ = vec2(1.0, 1.7320508); vec2 h_ = r_ * 0.5; vec2 a_ = mod(g_, r_) - h_; vec2 b_ = mod(g_ - h_, r_) - h_; vec2 k_ = dot(a_, a_) < dot(b_, b_) ? a_ : b_; vec2 id = g_ - k_; vec2 ab = abs(k_); float rim_ = max(ab.x, dot(ab, vec2(0.5, 0.8660254))); float px = max(fwidth(g_.x), fwidth(g_.y)); float soft = smoothstep(0.8, 0.2, px);
			ra = vec3(0.190, 0.160, 0.128) * (0.72 + 0.34 * pit_.g + 0.24 * mix(0.5, hash(floor(id * 4.0 + 0.5)), soft)); ra = mix(ra, vec3(0.070, 0.045, 0.030), smoothstep(0.40, 0.49, rim_) * soft * 0.75); ra = mix(ra, dust, smoothstep(0.44, 0.62, pit_.b * 0.45 + mid.b * 0.55) * 0.88);
			float curb = smoothstep(2.94, 2.98, abs(t)); ra = mix(ra, vec3(0.215, 0.195, 0.160) * (0.75 + 0.35 * hash(vec2(floor(s / 0.9), 3.0))), curb * 0.8); firm = 0.7;
		} else if (zone < 71.0) {  // the Boulevard: asphalt mended with asphalt, a worn dashed line, kerbstones painted for a visit years ago
			float tar = smoothstep(0.52, 0.56, texture(noise_tex, vec2(floor(s / 3.1) * 0.37, floor(t / 1.7) * 0.61 + 0.2)).g); ra = mix(vec3(0.104, 0.103, 0.104), vec3(0.060, 0.062, 0.068), tar * 0.75) * (0.74 + 0.38 * pit_.g + 0.20 * texture(noise_tex, vec2(t, s) / 0.5).r);
			float crack = smoothstep(0.022, 0.004, abs(pit_.r - 0.5)) * smoothstep(0.45, 0.6, mid.g); ra = mix(ra, vec3(0.030, 0.026, 0.024), crack * 0.6); ra = mix(ra, dust * 0.85, smoothstep(0.54, 0.74, pit_.b * 0.5 + mid.b * 0.5) * 0.45); ra = mix(ra, dust, smoothstep(2.3, 3.2, abs(t) + (pit_.r - 0.5) * 1.6) * 0.55);
			float worn = smoothstep(0.62, 0.42, texture(noise_tex, vec2(t, s) / 1.3).b); float aa = fwidth(t); float line = smoothstep(0.075 + aa, 0.075 - aa, abs(t)) * smoothstep(0.42, 0.40, abs(fract(s / 2.6) - 0.5)); ra = mix(ra, vec3(0.330, 0.310, 0.260), line * worn * 0.60);
			float curb = smoothstep(3.02 - aa, 3.02 + aa, abs(t)); vec3 stone_ = mix(vec3(0.300, 0.280, 0.230), vec3(0.330, 0.215, 0.060), step(0.5, fract(s / 2.4))) * (0.62 + 0.5 * pit_.g); ra = mix(ra, stone_, curb * 0.85); firm = 0.7;
		} else {                   // the Old Railway: sleepers and rails sunk level with the ground, so feet and wheels can use it too
			ra = mix(vec3(0.150, 0.112, 0.082), dust, 0.45 + 0.4 * smoothstep(0.4, 0.6, mid.b)) * (0.66 + 0.50 * texture(noise_tex, vec2(t, s) / 0.42).r + 0.18 * pit_.g); float aa = fwidth(t);
			float k_ = s / 0.74; float id = floor(k_); float px = fwidth(k_); float soft = smoothstep(0.7, 0.2, px); float lng = 1.18 + 0.14 * hash(vec2(id, 5.0)); float tie = smoothstep(0.21 + px, 0.21 - px, abs(fract(k_) - 0.5)) * smoothstep(lng + aa, lng - aa, abs(t)); vec3 beam = vec3(0.118, 0.080, 0.054) * (0.66 + 0.6 * mix(0.5, hash(vec2(id, 1.0)), soft)) * (0.7 + 0.6 * texture(noise_tex, vec2(t * 0.3, k_ * 1.5)).g);
			ra = mix(ra, beam, tie * (1.0 - 0.75 * smoothstep(0.50, 0.66, pit_.b * 0.6 + mid.r * 0.4))); float at = abs(abs(t) - 0.74); ra = mix(ra, vec3(0.050, 0.036, 0.028), smoothstep(0.115 + aa, 0.115 - aa, at) * 0.8); float rail = smoothstep(0.050 + aa, 0.050 - aa, at); ra = mix(ra, vec3(0.270, 0.235, 0.200), rail); ro = mix(ro, vec3(1.0, 0.38, 0.5), rail);
			float curb = smoothstep(3.02 - aa, 3.02 + aa, abs(t)); ra = mix(ra, vec3(0.170, 0.128, 0.090) * (0.7 + 0.5 * hash(vec2(floor(s / 1.9), 2.0))), curb * 0.8); firm = 0.7;
		}
#else
		if (zone < 37.0) {
			ra = IN(textureGrad(cobble_a, r, rx, ry).rgb); rn = textureGrad(cobble_n, r, rx, ry).rgb; ro = COBBLE_O(r, rx, ry);
			// Joints packed with earth instead of black gaps; some stretches have sunk almost out of sight; two wheel ruts run through it
			vec3 fill = vec3(0.135, 0.112, 0.086) * (0.75 + 0.5 * mid.g); float rut = exp(-pow((abs(t) - 1.05) * 3.2, 2.0)) * smoothstep(0.35, 0.6, big.g);
			float sunk = smoothstep(0.50, 0.74, big.b * 0.55 + mid.b * 0.45 + rut * 0.22); float joint = smoothstep(0.52 + sunk * 0.22, 0.20 + sunk * 0.22, ro.b);
			ra = mix(ra, vec3(dot(ra, vec3(0.3, 0.55, 0.15))) * vec3(1.05, 0.97, 0.88), 0.35); ra = mix(ra, fill, joint * 0.45) * 0.95; { float w = s / 1.35; float k = fract(w); float px = fwidth(w); float far_ = smoothstep(0.6, 0.15, px); ra *= mix(1.0, 0.80 + 0.36 * k, far_); ra *= 1.0 - 0.62 * smoothstep(0.10 + px, 0.0, k) * far_; ra = mix(ra, vec3(0.30, 0.275, 0.235) * (0.75 + 0.5 * mid.g), smoothstep(0.90 - px, 0.90, k) * 0.85 * far_); } ro.r = mix(ro.r, 1.0, joint * 0.55); rn = mix(rn, vec3(0.5, 0.5, 1.0), 0.12 + 0.35 * sunk);
			road = edge;
		} else if (zone < 63.0) {
			r = vec2(t, s) / 6.4; rx = dFdx(r); ry = dFdy(r); ra = IN(textureGrad(slab_a, r, rx, ry).rgb); rn = textureGrad(slab_n, r, rx, ry).rgb; ro = SLAB_O(r, rx, ry);
			ra = mix(ra, vec3(dot(ra, vec3(0.3, 0.55, 0.15))) * vec3(1.02, 0.98, 0.93), 0.45); ra = mix(vec3(0.115, 0.100, 0.082), ra * 0.74, 0.78); float at = abs(t); float aa = fwidth(t);
			float spine = smoothstep(0.44 + aa, 0.44 - aa, at); float kerb = smoothstep(2.72 - aa, 2.72 + aa, at); float cut = kerb * smoothstep(0.05, 0.02, abs(fract(s / 1.7) - 0.5) * 1.7) + smoothstep(0.045, 0.015, abs(at - 0.46)) + smoothstep(0.05, 0.02, abs(at - 2.70)) + spine * smoothstep(0.04, 0.015, abs(fract(s / 1.25) - 0.5) * 1.25);
			ra = mix(ra, mix(vec3(0.175, 0.152, 0.120), vec3(0.128, 0.118, 0.108), kerb) * (0.80 + 0.35 * hash(vec2(floor(s / mix(1.25, 1.7, kerb) + 0.5), kerb))) * (0.85 + 0.3 * mid.g), max(spine, kerb) * 0.85); rn = mix(rn, vec3(0.5, 0.5, 1.0), max(spine, kerb) * 0.7);
			ra = mix(ra, vec3(0.075, 0.066, 0.050), clamp(cut, 0.0, 1.0) * 0.7); road = edge; firm = 0.85;
		} else {
			r = vec2(t, s) / 5.4; rx = dFdx(r); ry = dFdy(r); ra = IN(textureGrad(slab_a, r, rx, ry).rgb); rn = textureGrad(slab_n, r, rx, ry).rgb; ro = SLAB_O(r, rx, ry);
			ra = vec3(dot(ra, vec3(0.3, 0.55, 0.15))) * vec3(1.62, 1.50, 1.30) + 0.045; float aa = fwidth(t) + 0.01; float wave = t - 0.55 * sin(s * 1.15); float dark = smoothstep(0.30 + aa, 0.30 - aa, abs(abs(wave) - 0.62)); ra = mix(ra, vec3(0.105, 0.115, 0.130) * (0.8 + 0.4 * mid.g), dark * INLAY);
			float line_ = smoothstep(0.09 + aa, 0.09, abs(abs(t) - 2.55)); ra = mix(ra, vec3(0.42, 0.17, 0.10) * (0.8 + 0.4 * mid.g), line_ * 0.8); road = edge; firm = 0.7;
		}
#endif
	}
	vec3 lay = rn * 2.0 - 1.0; vec2 tilt = across * lay.x - go * lay.y; rn = vec3(tilt.x * 0.5 + 0.5, 0.5 - tilt.y * 0.5, 1.0);      // from the road's own axes to the world's
	vec3 glow = vec3(0.0);
	// Round each Great Oven the ground is paved in rings, with that side's emblem set into it
	float team = step(80.0, p.x); vec2 core = vec2(mix(core_at.x, 160.0 - core_at.x, team), core_at.y); vec2 q = p - core; float far = length(q);
	if (far < 16.0) {
		vec2 st = rings(q, 1.30, 1.75); float kept = smoothstep(13.06, 12.96, far) * smoothstep(0.55, 0.05, land);
		vec3 pv = mix(vec3(0.230, 0.200, 0.150), vec3(0.150, 0.120, 0.110), team) * (0.74 + 0.42 * st.y) * (0.72 + 0.50 * mid.g); float an = atan(q.y, q.x); float inlay = 0.0; float aa = fwidth(far) + 0.02;
		if (team < 0.5) { float k = 6.2832 / 16.0; float da = abs(mod(an + k * 0.5, k) - k * 0.5) * far; float even = mod(floor((an + k * 0.5) / k), 2.0); float end = mix(9.4, 7.6, even); inlay = smoothstep(aa, -aa, da - 0.62 * (end - far) / (end - 4.4)) * step(4.4, far); inlay = max(inlay, smoothstep(0.16 + aa, 0.16 - aa, abs(far - 4.1))); inlay = max(inlay, smoothstep(0.12 + aa, 0.12 - aa, abs(far - 10.1))); }
		else { float k = 6.2832 / 8.0; float w = floor(an / k) * k + k * 0.5; vec2 c = q - vec2(cos(w), sin(w)) * 7.1; vec2 out_ = vec2(cos(w), sin(w)); inlay = smoothstep(aa, -aa, max(length(c) - 1.05, 0.86 - length(c - out_ * 0.45))); float da = abs(mod(an + k, k) - 0.0); da = min(da, k - da) * far; inlay = max(inlay, smoothstep(aa, -aa, da - 0.30 * (9.6 - far) / 5.0) * step(4.6, far) * step(far, 9.6)); inlay = max(inlay, smoothstep(0.12 + aa, 0.12 - aa, abs(far - 4.1))); inlay = max(inlay, smoothstep(0.12 + aa, 0.12 - aa, abs(far - 10.1))); }
		vec3 metal = mix(vec3(0.070, 0.280, 0.150), vec3(0.420, 0.110, 0.040), team); pv = mix(pv, metal * (0.75 + 0.5 * mid.r), inlay * 0.80); pv = mix(vec3(0.060, 0.052, 0.040), pv, mix(st.x, 1.0, inlay * 0.7));
		ra = mix(ra, pv, kept); road = max(road, kept); rn = mix(rn, vec3(0.5, 0.5, 1.0), kept * 0.8); ro = mix(ro, vec3(0.75 + 0.25 * st.x, mix(0.78, 0.45, inlay), 0.6), kept);
		vec3 fire = team < 0.5 ? vec3(0.10, 0.85, 0.42) : vec3(1.0, 0.24, 0.06); float alive = team < 0.5 ? hearth.x : hearth.y; glow = fire * kept * inlay * 0.10 * mix(0.3, 1.0, dusk) * alive;
		// the well where heroes come back: rings of light spreading over still water
		float well = distance(p, vec2(mix(well_at.x, 160.0 - well_at.x, team), well_at.y)); if (well < 3.4) { float rim = smoothstep(0.10 + aa, 0.10 - aa, abs(well - 2.75)) + smoothstep(0.32, 0.26, abs(well - 2.95)) * 0.0; float wave = pow(0.5 + 0.5 * sin(well * 5.0 - TIME * 1.6 + mid.r * 3.0), 3.0); float in_ = smoothstep(2.66 + aa, 2.66 - aa, well); ra = mix(ra, fire * 0.03, in_); ra = mix(ra, metal * 1.3, clamp(rim, 0.0, 1.0)); ro = mix(ro, vec3(1.0, 0.12, 0.5), in_); glow += fire * fire * in_ * (0.16 + 0.75 * wave) * (1.0 - well / 3.4 * 0.5) * mix(0.8, 1.4, dusk) * alive; road = max(road, max(in_, clamp(rim, 0.0, 1.0))); }
	}
	// Where The Mountain sleeps: black rock with fire in the joints.
	vec2 kq = (p - vec2(80.0, 30.0)) * 1.55; float kr = length(kq);
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
	kr = 99.0;
#endif
	if (kr < 9.0) {
		vec2 st = rings(kq, 1.45, 1.9); float kept = clamp((8.3 - kr + (mid.g - 0.5) * 1.2) * 1.5, 0.0, 1.0) * smoothstep(0.6, 0.1, land); float an = atan(kq.y, kq.x); float k = 6.2832 / 12.0; float da = abs(mod(an + k * 0.5, k) - k * 0.5) * kr;
		float sun = max(smoothstep(0.05, -0.05, da - 0.42 * (6.6 - kr) / 3.6) * step(3.0, kr), smoothstep(0.24, 0.16, abs(kr - 2.65))); vec3 pv = vec3(0.036, 0.042, 0.054) * (0.62 + 0.5 * st.y) * (0.75 + 0.45 * mid.g); pv = mix(pv, vec3(0.010, 0.011, 0.016), sun * 0.85); pv = mix(pv, vec3(0.008, 0.009, 0.013), smoothstep(2.45, 2.35, kr) * 0.8); pv = mix(vec3(0.014, 0.018, 0.020), pv, st.x);
		ra = mix(ra, pv * 1.7, kept); road = max(road, kept); glow += vec3(1.0, 0.075, 0.004) * kept * (sun * 2.2 + (1.0 - st.x) * 1.1) * (0.65 + 0.35 * sin(TIME * 0.9 + kr * 1.7 + mid.r * 6.0)) * mix(0.75, 1.2, dusk); rn = mix(rn, vec3(0.5, 0.5, 1.0), kept); ro = mix(ro, vec3(1.0, 0.7, 0.6), kept);
	}
#ifdef TOWN_KINSHASA
	// Where Old Number Seven sleeps: the turntable, which it turns itself
	vec2 tq = p - vec2(80.0, 72.0); float tr = length(tq);
	if (tr < 9.5) {
		float aa = fwidth(tr) + 0.01; vec2 ta = vec2(0.8776, 0.4794); float al = dot(tq, ta); float ac = dot(tq, vec2(-ta.y, ta.x)); vec3 pn = texture(noise_tex, p / 2.3).rgb; vec3 tt = vec3(0.140, 0.098, 0.070) * (0.70 + 0.55 * pn.g) * (0.8 + 0.4 * pn.r);      // cinders
		tt = mix(tt, vec3(0.190, 0.168, 0.140) * (0.68 + 0.5 * pn.g) * (0.86 + 0.22 * hash(vec2(floor(atan(tq.y, tq.x) / 0.196), 4.0))), smoothstep(5.05 - aa, 5.05, tr) * smoothstep(5.75, 5.75 - aa, tr));      // the stone ring
		tt = mix(tt, vec3(0.045, 0.036, 0.030), smoothstep(0.10 + aa, 0.10, abs(tr - 5.0)) * 0.8); tt = mix(tt, vec3(0.255, 0.225, 0.190), smoothstep(0.055 + aa, 0.055 - aa * 0.5, abs(tr - 4.45)));      // and the rail it turns on
		float k_ = al / 0.62; float px = fwidth(k_); float deck = smoothstep(1.42 + aa, 1.42 - aa, abs(ac)) * smoothstep(5.0 + aa, 5.0 - aa, tr); vec3 plank_ = vec3(0.150, 0.100, 0.064) * (0.66 + 0.6 * hash(vec2(floor(k_), 9.0))) * (0.72 + 0.55 * texture(noise_tex, vec2(ac * 0.3, k_ * 1.4)).g); plank_ *= 1.0 - 0.6 * smoothstep(0.08, 0.0, min(fract(k_), 1.0 - fract(k_))) * smoothstep(0.7, 0.2, px); tt = mix(tt, plank_, deck);
		float rl = smoothstep(0.055 + aa, 0.055 - aa * 0.5, abs(abs(ac) - 0.74)) * smoothstep(7.4, 7.2, tr); tt = mix(tt, vec3(0.045, 0.034, 0.028), smoothstep(0.13 + aa, 0.13 - aa, abs(abs(ac) - 0.74)) * smoothstep(7.4, 7.2, tr) * 0.7); tt = mix(tt, vec3(0.285, 0.250, 0.210), rl);
		float stay = smoothstep(7.6, 6.2, tr + (mid.r - 0.5) * 2.0); stay = max(stay, rl); stay *= smoothstep(0.30, 0.15, land); ra = mix(ra, tt, stay); road = max(road, stay); rn = mix(rn, vec3(0.5, 0.5, 1.0), stay); ro = mix(ro, vec3(1.0, 0.8, 0.5), stay);
	}
#endif
#ifdef TOWN_IQUITOS
	// Where Grandfather Island sleeps: mud dried in plates, and in it the damp print of him, head to the viewer
	vec2 gq = p - vec2(80.0, 36.0); float gr = length(gq);
	if (gr < 8.5) {
		vec2 vq = gq / 0.66 + (mid.rg - 0.5) * 0.35; vec2 vi = floor(vq); float f1 = 9.0; float f2 = 9.0; vec2 who = vi;
		for (int y_ = -1; y_ <= 1; y_++) for (int x_ = -1; x_ <= 1; x_++) { vec2 c_ = vi + vec2(float(x_), float(y_)); vec2 at_ = c_ + 0.15 + 0.7 * vec2(hash(c_), hash(c_ + 17.3)); float d_ = distance(vq, at_); if (d_ < f1) { f2 = f1; f1 = d_; who = c_; } else if (d_ < f2) { f2 = d_; } }
		float px = fwidth(vq.x) + 0.01; float crack = smoothstep(0.055 + px, 0.01, f2 - f1) * smoothstep(0.6, 0.15, px);
		vec3 gn = texture(noise_tex, p / 1.9).rgb; vec3 mud = vec3(0.172, 0.104, 0.058) * (0.76 + 0.34 * hash(who + 3.1)) * (0.66 + 0.62 * gn.g); mud *= 1.0 + 0.16 * smoothstep(0.30, 0.12, f2 - f1); mud = mix(mud, vec3(0.062, 0.040, 0.026), crack * 0.85);
		vec2 bq = (gq + vec2(0.0, 0.5)) / 0.88 + (gn.rg - 0.5) * 0.12; float ax = abs(bq.x);      // the print: distance to its edge, below 0 inside
		float body = (length(vec2(bq.x / 2.15, (bq.y + 0.5) / 2.75)) - 1.0) * 2.15; float head = max(ax - (0.62 + 0.62 * smoothstep(1.25, 0.0, abs(bq.y - 3.05)) + 0.16 * smoothstep(0.6, 0.0, abs(bq.y - 5.2))) * sqrt(clamp((5.75 - bq.y) / 0.6, 0.02, 1.0)), abs(bq.y - 3.7) - 2.05);
		float ty = clamp((-bq.y - 2.4) / 4.4, 0.0, 1.0); float tail = max(abs(bq.x - 1.7 * sin(ty * 2.6)) - mix(1.10, 0.10, ty), max(-bq.y - 6.8, bq.y + 2.4));
		float legs = 9.0; for (int k = 0; k < 2; k++) { vec2 foot = vec2(3.15, k == 0 ? 1.9 : -1.9); vec2 lq = vec2(ax, bq.y) - foot; legs = min(legs, length(lq * vec2(1.0, 1.25)) - 0.55); legs = min(legs, max(abs(lq.y + lq.x * 0.25) - 0.36, abs(lq.x + 0.9) - 0.9)); for (int j = -1; j <= 1; j++) { vec2 toe = lq - vec2(0.72, float(j) * 0.42); legs = min(legs, length(toe * vec2(0.6, 1.0)) - 0.14); } }
		float print_ = min(min(body, head), min(tail, legs)); float aa = fwidth(print_) + 0.02; float in_ = smoothstep(0.05 + aa, -0.05 - aa, print_);
		vec3 damp = vec3(0.064, 0.041, 0.026) * (0.72 + 0.6 * gn.g); float scale_ = smoothstep(0.30, 0.48, max(abs(fract(bq.x / 0.55) - 0.5), abs(fract(bq.y / 0.62) - 0.5))) * smoothstep(-0.25, -0.7, min(body, tail)); damp *= 1.0 - 0.32 * scale_;      // his back plates, pressed into it
		mud *= 1.0 + 0.30 * smoothstep(0.34, 0.10, print_) * (1.0 - in_);      // pushed up round the edge
		mud = mix(mud, damp, in_ * 0.92);
		float stay = smoothstep(8.2, 6.4, gr + (mid.r - 0.5) * 2.4) * smoothstep(0.30, 0.15, land); ra = mix(ra, mud, stay); road = max(road, stay); rn = mix(rn, vec3(0.5, 0.5, 1.0), stay); ro = mix(ro, vec3(1.0, mix(0.92, 0.50, in_), 0.5), stay);
	}
#endif
	// Four quarters: honey litter in the west, plum in the east
	float east = smoothstep(56.0, 104.0, p.x + (big.g - 0.5) * 26.0); ca *= mix(vec3(0.98, 1.02, 0.97), vec3(1.06, 0.98, 0.93), east);
	// Nobody walks here: thickets are darker and mossier than the paths, with a shadow along the foot of the bank
	// Off the streets: a pale kerb, then terracotta laid in herringbone, so you can see where nobody can walk
	float yard = smoothstep(0.52, 0.60, land) * inside; vec2 hq = p / 0.62; float hb = step(0.5, fract((floor(hq.x) + floor(hq.y)) * 0.5)); vec2 hc = hb > 0.5 ? vec2(hq.x, hq.y * 2.0) : vec2(hq.x * 2.0, hq.y); vec2 hf = abs(fract(hc) - 0.5); float hp = max(fwidth(hc.x), fwidth(hc.y)); float gap = smoothstep(0.44 - hp, 0.49, max(hf.x, hf.y)) * smoothstep(0.8, 0.2, hp);
	vec3 brick = vec3(0.300, 0.150, 0.085) * (0.72 + 0.50 * hash(floor(hc))) * (0.70 + 0.55 * mid.g); brick = mix(brick, vec3(0.105, 0.080, 0.058), gap * 0.8);
#ifdef TOWN_KINSHASA
	brick = mix(vec3(0.128, 0.122, 0.038), vec3(0.088, 0.106, 0.030), fine.g) * (0.55 + 0.85 * grit.g); brick = mix(brick, vec3(0.215, 0.132, 0.076) * (0.8 + 0.3 * grit.r), smoothstep(0.44, 0.60, mid.r * 0.6 + fine.b * 0.4) * 0.8);
#endif
#ifdef TOWN_IQUITOS
	brick = mix(vec3(0.062, 0.098, 0.026), vec3(0.110, 0.140, 0.040), fine.g) * (0.55 + 0.85 * grit.g) ; brick = mix(brick, vec3(0.165, 0.098, 0.056), smoothstep(0.56, 0.68, mid.r * 0.6 + fine.b * 0.4) * 0.7);
#endif
	ca = mix(ca, brick, yard); cn = mix(cn, vec3(0.5, 0.5, 1.0), yard * 0.7);
	float kerb_ = smoothstep(0.30, 0.36, land) * (1.0 - yard) * inside; 
#ifdef TOWN_KINSHASA
	vec3 rim = vec3(0.255, 0.225, 0.185) * (0.66 + 0.5 * mid.r) * (0.85 + 0.3 * grit.g);      // the edge of a concrete drain
#elif defined(TOWN_IQUITOS)
	vec3 rim = mix(vec3(0.205, 0.145, 0.092), vec3(0.260, 0.190, 0.120), mid.r) * (0.70 + 0.6 * grit.g);      // a bank of trodden earth
#else
	vec3 rim = vec3(0.300, 0.275, 0.235) * (0.75 + 0.5 * mid.r);
#endif
	ca = mix(ca, rim, kerb_ * 0.85); ca *= 1.0 - 0.35 * smoothstep(0.32, 0.20, land) * smoothstep(0.02, 0.20, land);
	// The quay's edge: long blocks of pale lava stone, worn by ropes
	float by = min(min(abs(p.y - 12.0), abs(p.y - 50.0)), abs(p.y - 88.0)); float quay = smoothstep(0.030, 0.045, wp.y) * smoothstep(0.12, 0.10, wp.y) * smoothstep(0.25, 0.15, land) * smoothstep(14.0, 12.0, abs(p.x - 80.0)) * smoothstep(3.0, 3.6, by) * inside;
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
	quay = 0.0;
#endif
	ca = mix(ca, vec3(0.330, 0.305, 0.265) * (0.62 + 0.7 * mid.r) * (0.80 + 0.4 * hash(floor(p / 1.7))), quay * 0.9);
	ra = mix(ra, vec3(0.060, 0.055, 0.050), gutter * edge * 0.6);
	vec3 a = mix(ca, ra * 1.25, road);
	vec3 o = mix(co, ro, road);
	vec3 n = bend(n0, mix(cn, rn, road), mix(0.75, firm, road));
	// Cliffs: rock projected from the side
	float cliff = smoothstep(0.86, 0.66, n0.y + (co.b - 0.5) * 0.18);
	if (cliff > 0.001) {
		vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z;
		vec2 ux = vec2(wp.z, -wp.y) / 5.0; vec2 uy = p / 5.0; vec2 uz = vec2(wp.x, -wp.y) / 5.0;
		vec3 ka = IN(texture(rock_a, ux).rgb) * w.x + IN(texture(rock_a, uy).rgb) * w.y + IN(texture(rock_a, uz).rgb) * w.z;
		vec3 ko = ROCK_O(ux, uy, uz, w);
		vec2 dx = texture(rock_n, ux).rg * 2.0 - 1.0; vec2 dz = texture(rock_n, uz).rg * 2.0 - 1.0;
		vec3 kn = normalize(n0 + vec3(0.0, dx.y, dx.x) * w.x * 0.9 + vec3(dz.x, dz.y, 0.0) * w.z * 0.9);
		ka *= mix(vec3(1.18, 1.0, 0.84), vec3(0.78, 0.92, 0.88), south);
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
		ka = mix(ka, vec3(0.175, 0.092, 0.050) * (0.5 + 1.6 * dot(ka, vec3(0.333))), 0.80);
#endif
		a = mix(a, ka, cliff); o = mix(o, ko, cliff); n = normalize(mix(n, kn, cliff));
	}
	// Damp banks and river bed
	float wet = smoothstep(0.10, -0.12, wp.y) * inside;
	float paved = road * smoothstep(8.6, 8.0, kr); a = mix(a, vec3(0.105, 0.095, 0.070) * (0.7 + 0.6 * mid.g), wet * 0.62 * (1.0 - paved));
	a *= mix(1.0, 0.50, wet * (1.0 - paved));
	float rough = mix(o.g, 0.22, wet * 0.8);
	a *= 0.72 + 0.36 * big.b;
	a = mix(vec3(dot(a, vec3(0.3, 0.55, 0.15))), a, 0.82) * vec3(0.94, 0.98, 1.06);
	// After rain: darker stone, and puddles in the hollows that show the sky
	vec3 sheen = vec3(0.0);
	if (rained > 0.0) {
		float hollow_ = textureLod(noise_tex, p / 17.0 + 0.21, 4.5).r * 0.75 + textureLod(noise_tex, p / 5.5, 4.5).g * 0.25;
		float pool = smoothstep(0.575, 0.625, hollow_ + (rained - 1.0) * 0.14) * smoothstep(0.93, 0.98, n0.y) * smoothstep(-0.05, 0.0, wp.y);
		float soak = rained * smoothstep(-0.12, 0.0, wp.y); a *= mix(1.0, 0.58, soak); rough = mix(rough, 0.30, soak * 0.8); rough = mix(rough, 0.06, pool); a *= mix(1.0, 0.62, pool); n = normalize(mix(n, vec3(0.0, 1.0, 0.0), pool * 0.92));
		vec3 look = normalize(CAMERA_POSITION_WORLD - wp); float graze = 0.10 + 0.9 * pow(1.0 - clamp(dot(look, n), 0.0, 1.0), 3.0); vec2 sky = p * 0.06 - look.xz * 0.8;
		sheen = mix(mix(vec3(0.26, 0.36, 0.52), vec3(0.64, 0.63, 0.64), smoothstep(0.44, 0.60, textureLod(noise_tex, sky, 5.0).r)), vec3(0.10, 0.14, 0.34), dusk) * (graze * pool * 0.85 + graze * soak * 0.10);
	}
	float fog = mix(0.35, texture(fog_tex, p / vec2(160.0, 100.0)).r, inside);
	ALBEDO = a * mix(vec3(0.20, 0.24, 0.36), vec3(1.0), fog) * mix(vec3(1.0), vec3(0.60, 0.64, 0.74), dusk); EMISSION = (glow + sheen + a * vec3(1.0, 0.56, 0.22) * texture(lamp_tex, p / vec2(160.0, 100.0)).r * inside * smoothstep(0.25, 0.85, dusk) * 9.0) * mix(0.4, 1.0, fog);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = o.r * hollow; AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = rough; SPECULAR = 0.4;
	OUT_ALBEDO OUT_EMISSION
}
