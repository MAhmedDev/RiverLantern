shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://view/screen.gdshaderinc"
// Minions, monsters, ovens and coffee bars. No skeleton: every point knows its limb (CUSTOM1.w: channel + strength) and where that
// limb turns (CUSTOM1.xyz), so walking, striking, flickering and dying cost the processor two numbers per creature per frame.
uniform sampler2D cloth_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float hip = 0.3;          // height the body leans around
uniform float leg_swing = 0.6;
uniform float bob = 0.05;
uniform float melts = 0.0;        // candle-folk die by melting, others topple
uniform float beast = 0.0;        // strikes with the head instead of an arm
uniform float moss = 0.0;
uniform float building = 0.0;     // dims under fog of war like the ground does
uniform vec3 fires[6];            // x and z of the foot, height
uniform float grain = 1.0;        // texture size on the creature
instance uniform vec4 pose = vec4(0.0, 0.0, 1.0, 0.0);      // walk phase, stride 0-1, strike 0-1 (1 = resting), seed
instance uniform vec4 state = vec4(0.0, 0.0, 1.0, 0.0);     // hurt flash, death 0-1, flame strength, stun
instance uniform vec4 flame_tint : source_color = vec4(1.0);
varying vec3 rest; varying vec4 surf; varying float flame; varying vec2 fire;          // height in the flame 0-1, and how tall it is
varying vec3 base; varying float up_n;

mat3 rz(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0)); }
mat3 ry(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)); }
void vertex() {
	rest = VERTEX; surf = vec4(UV, UV2);
	vec3 v = VERTEX; vec3 n = NORMAL; vec3 piv = CUSTOM1.xyz; float ch = floor(CUSTOM1.w + 0.005); float w = clamp((CUSTOM1.w - ch) / 0.98, 0.0, 1.0);
	float t = TIME + pose.w * 7.0; float ph = pose.x; float st = pose.y; float k = pose.z;
	float raise = smoothstep(0.0, 0.32, k) * (1.0 - smoothstep(0.34, 0.46, k)); float hit = smoothstep(0.34, 0.46, k) * (1.0 - smoothstep(0.55, 1.0, k));
	flame = 0.0; fire = vec2(0.0); mat3 m = mat3(1.0);
	if (ch == 2.0) { m = rz((raise * 1.75 - hit * 0.75 - sin(ph) * 0.28 * st + sin(t * 1.6) * 0.04) * w); }
	else if (ch == 3.0) { m = rz((sin(ph) * 0.28 * st + raise * 0.25 - hit * 0.35 + sin(t * 1.6 + 1.0) * 0.04) * w); }
	else if (ch == 4.0) { m = rz(sin(ph) * leg_swing * st * w); }
	else if (ch == 5.0) { m = rz(-sin(ph) * leg_swing * st * w); }
	else if (ch == 6.0) { m = rz((beast * (raise * 0.55 - hit * 0.75) + sin(t * 1.1) * 0.05 + sin(ph * 2.0) * 0.05 * st) * w) * ry(sin(t * 0.47) * 0.18 * (1.0 - st) * w); }
	else if (ch == 8.0) { float d = length(v - piv); m = rz((-0.55 * st + sin(t * 2.1 + d * 5.0) * 0.07 + sin(t * 7.0 + d * 9.0) * 0.05 * st) * w); }
	else if (ch == 9.0) { m = ry(t * 0.6 * w); }
	else if (ch == 10.0) { m = rz(-ph * 0.55); }
	else if (ch == 11.0) { m = rz((sin(t * 0.9 + piv.z) * 0.10 + raise * 0.95 - hit * 0.55) * w) * ry(sin(t * 0.7 + piv.z * 2.0) * 0.12 * w); }
	if (ch > 1.5 && ch != 7.0 && ch != 12.0) { v = piv + m * (v - piv); n = m * n; }
	if (ch == 12.0) { v.x -= hit * 0.16; v += vec3(0.0, sin(ph * 2.0) * 0.012 * st, 0.0); }
	if (ch == 7.0) {
		vec3 d = v - piv; float h = max(d.y, 0.0); float tall = 0.2;
		for (int i = 0; i < 6; i++) { if (fires[i].z > 0.0 && abs(fires[i].x - piv.x) + abs(fires[i].y - piv.z) < 0.01) { tall = max(fires[i].z, 0.02); } }
		float fh = h / tall; fire = vec2(fh, tall);
		vec2 q = vec2((d.x * 0.9 + d.z * 0.7) / tall * 0.10 + pose.w, fh * 0.13 - t * 0.17);          // it boils upwards
		float boil = textureLod(noise_tex, q, 4.0).r - 0.5; float leap = textureLod(noise_tex, vec2(q.x * 1.7 + 0.4, t * 0.21), 4.0).g - 0.45;
		vec2 way = textureLod(noise_tex, vec2(q.x * 0.6 + 0.2, fh * 0.16 - t * 0.20), 3.0).rg - 0.5;          // the tongues sway, each a little on its own
		d.xz += normalize(n.xz + vec2(0.0001)) * boil * tall * 0.09 * smoothstep(0.05, 0.5, fh) + way * tall * 0.34 * fh; d.y += tall * leap * 0.6 * fh * fh;
		float lick = sin(t * 11.0 + h * 9.0) * 0.5 + sin(t * 17.3 + h * 14.0) * 0.3 + sin(t * 5.1) * 0.4;
		d.y *= (1.0 + 0.10 * sin(t * 13.0) + 0.07 * sin(t * 7.7)) * mix(0.05, 1.0, state.z);
		d.xz *= (1.0 + 0.06 * sin(t * 9.0)) * mix(0.05, 1.0, state.z);
		d.x += (lick * 0.10 - st * 0.55) * h; d.z += (sin(t * 8.3 + h * 7.0) * 0.09) * h;
		v = piv + d; flame = 1.0;
	}
	if (ch > 0.5 && ch != 4.0 && ch != 5.0 && ch != 10.0) {        // the body leans into walking and striking, breathes and sways
		mat3 b = rz(-0.10 * st + raise * 0.10 - hit * 0.22 * (1.0 - beast * 0.5) - state.w * 0.12 * sin(t * 3.0)); vec3 c = vec3(0.0, hip, 0.0);
		v = c + b * (v - c); n = b * n; v.y += (abs(sin(ph)) * bob * st) + sin(t * 1.9) * 0.006 * v.y; v.z += sin(ph) * bob * 0.5 * st * (v.y - hip); v.x += hit * bob * 1.2;
	}
	float dead = state.y;
	if (dead > 0.0) {
		float me = smoothstep(0.0, 0.85, dead);
		if (melts > 0.5) { float sag = 1.0 - me * 0.93; v.y = v.y * sag; v.xz *= 1.0 + me * (0.75 + 0.35 * sin(atan(v.z, v.x) * 5.0)); }
		else { float f = smoothstep(0.0, 0.45, dead); float a = f * f * 1.35; v = vec3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a)); n = vec3(n.x, n.y * cos(a) - n.z * sin(a), n.y * sin(a) + n.z * cos(a)); v.y = max(v.y, 0.0) + 0.12 * f; }
	}
	VERTEX = v; NORMAL = n; base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; up_n = n.y;
}
vec3 tri_n(sampler2D s, vec3 p, vec3 w) { return (texture(s, p.zy).xyz * w.x + texture(s, p.xz).xyz * w.y + texture(s, p.xy).xyz * w.z) * 2.0 - 1.0; }
// The tone curve fades whatever is bright towards white, so a red apron in the sun turned pink. Strong colours are made deeper to begin with; white, grey, yellow and skin stay as they are.
vec3 deep(vec3 c) {
	float hi = max(c.r, max(c.g, c.b)); float s = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001); s = smoothstep(0.45, 0.95, s);
	float mid = c.r + c.g + c.b - hi - min(c.r, min(c.g, c.b)); s *= 1.0 - smoothstep(0.28, 0.60, mid / max(hi, 0.001));      // yellow, straw and wood would turn to mustard
	return max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.0 + 0.30 * s), vec3(0.0)) * (1.0 - 0.58 * s * smoothstep(0.12, 0.65, hi));
}
void fragment() {
	float kind = floor(surf.z + 0.5); float glow = surf.w; vec3 p = rest * grain;
	vec3 fc = cross(dFdx(rest), dFdy(rest)); vec3 w = pow(abs(fc / max(length(fc), 1e-9)) + 0.02, vec3(3.0)); w /= w.x + w.y + w.z;
	vec3 c = COLOR.rgb; float rough = surf.x; float metal = surf.y; float ao = COLOR.a;
	float grime = texture(noise_tex, p.zy * 0.8 + p.x * 0.5).r; float nz = texture(noise_tex, p.xy * 1.9 + p.z).g;
	vec3 d = vec3(0.0); float k = 0.0;
	if (kind == 5.0) {
		vec3 r = IN(texture(rock_a, p.zy * 0.45).rgb) * w.x + IN(texture(rock_a, p.xz * 0.45).rgb) * w.y + IN(texture(rock_a, p.xy * 0.45).rgb) * w.z;
		c *= 0.45 + r * 1.55; d = tri_n(rock_n, p * 0.45, w); k = 0.9; rough = clamp(rough + (nz - 0.5) * 0.2, 0.3, 1.0);
	}
	else if (kind == 1.0) { d = tri_n(cloth_n, p * 1.6, w); k = 0.30; c *= 0.84 + 0.30 * grime; }
	else if (kind == 3.0) { d = tri_n(metal_n, p * 1.3, w); k = 0.7; rough = clamp(rough * (0.62 + texture(metal_o, p.xy * 1.3).g * 0.95), 0.12, 0.9); c *= 0.76 + 0.38 * grime; }
	else if (kind == 2.0 || kind == 7.0) { d = tri_n(metal_n, p * 2.2, w); k = 0.35; rough = clamp(rough + (nz - 0.5) * 0.3, 0.2, 1.0); c *= 0.86 + 0.26 * nz; }
	else if (kind == 4.0) {          // hair and fur: strands, as on the heroes
		float across = rest.z * w.x + rest.x * (w.z + w.y); float strand = texture(noise_tex, vec2(across * 6.0, rest.y * 0.5)).g * 0.6 + texture(noise_tex, vec2(across * 2.0 + 0.3, rest.y * 0.3)).r * 0.4;
		strand = mix(strand, 0.5, clamp(fwidth(across) * 40.0, 0.0, 1.0) * 0.7); c *= 0.62 + 0.80 * strand; rough = clamp(rough + (0.5 - strand) * 0.5, 0.3, 0.95);
	}
	else if (kind == 10.0) { rough = clamp(rough + (nz - 0.5) * 0.25, 0.2, 0.8); c *= 0.94 + 0.12 * grime; }
	if (!(dot(NORMAL, NORMAL) > 0.5)) { NORMAL = vec3(0.0, 0.0, 1.0); }
	NORMAL = normalize(NORMAL + d * vec3(1.0, 1.0, 0.0) * k * 0.5);
	if (moss > 0.0 && kind == 5.0) { float mo = smoothstep(0.62, 0.95, up_n + (grime - 0.5) * 0.9) * moss; c = mix(c, vec3(0.085, 0.13, 0.035) * (0.6 + nz), mo); rough = mix(rough, 0.95, mo); }
	vec3 e = vec3(0.0);
	if (kind == 6.0) {
		float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
		bool mouth = building > 0.5 && glow > 3.5;          // the fire seen through an oven's door
		if (flame > 0.5 || mouth) {
			float big = flame > 0.5 ? max(fire.y, 0.05) : 1.2; vec2 q = vec2((rest.x * 0.9 + rest.z * 0.7) / big * 0.34, rest.y / big * 0.20 - (TIME + pose.w * 7.0) * 0.30);
			float n1 = texture(noise_tex, q).r; float n2 = texture(noise_tex, q * vec2(2.3, 1.9) + 0.37).g; float n = n1 * 0.6 + n2 * 0.4;
			float fh = flame > 0.5 ? fire.x : 0.30; float heat = 0.49 + core * 0.40 - fh * 0.84 + (n - 0.5) * 1.7;
			float rag = texture(noise_tex, q * vec2(4.6, 2.2) + 0.13).b * 0.7 + n1 * 0.3; if (flame > 0.5 && big > 0.2 && rag < (fh - 0.62) * 1.15) { discard; }          // tips tear into rags
			if (flame > 0.5 && dot(NORMAL, VIEW) < 0.05) { heat = max(heat, 0.46 + 0.4 * n2); }          // and glow inside
			vec3 b = c * IN(flame_tint.rgb); if (mouth) { b = mix(b, vec3(1.0, 0.72, 0.32), 0.8); }
			b = mix(b, IN(flame_tint.rgb), 0.4); vec3 deep_ = b * vec3(0.44, 0.055, 0.008); vec3 mid = b * vec3(0.90, 0.25, 0.018); vec3 hot = b * vec3(1.15, 0.66, 0.08);          // the tone curve bleaches whatever is bright, so these are darker and redder than they look
			SPECULAR = 0.0;          // fire reflects nothing; with the sky on it, it looked like paper
			e = mix(mix(deep_, mid, smoothstep(0.10, 0.34, heat)), hot, smoothstep(0.55, 0.85, heat)) * state.z; c = vec3(0.0);
		}
		else { e = c * glow * (0.85 + 0.15 * sin(TIME * 5.0 + rest.y * 9.0)) * mix(0.15, 1.0, state.z); }
	} else if (glow > 0.0) { e = c * c * glow * 1.7 * IN(flame_tint.rgb) * state.z * (0.9 + 0.1 * sin(TIME * 11.0 + pose.w * 20.0)); }
	if (building > 0.5) {
		vec2 uv = base.xz / vec2(160.0, 100.0); float fog = texture(fog_tex, clamp(uv, vec2(0.0), vec2(1.0))).r; c *= mix(vec3(0.30, 0.34, 0.46), vec3(1.0), fog); e *= mix(0.6, 1.0, fog);
	}
	if (state.y > 0.35) {
		float q = texture(noise_tex, rest.xy * 1.4 + rest.z * 0.6).g; float g = (state.y - 0.35) / 0.65;
		if (q < g) { discard; }
		if (melts < 0.5) { e += vec3(1.0, 0.6, 0.2) * smoothstep(g + 0.08, g, q) * 3.0; }
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (kind != 0.0 && kind != 5.0) { c = deep(c); }
	ALBEDO = min(c * mix(1.12, 1.0, building), vec3(1.0)); ROUGHNESS = rough; METALLIC = metal; AO = ao; AO_LIGHT_AFFECT = 0.55;
	EMISSION = e + vec3(0.75, 0.85, 1.0) * edge * 0.36 * (0.35 + 0.65 * ao) * (0.25 + c) * (1.0 - building) + vec3(1.0, 0.55, 0.42) * state.x * (0.18 + edge * 0.6);
	OUT_ALBEDO OUT_EMISSION
}
