shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://view/screen.gdshaderinc"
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
uniform vec4 ink : source_color = vec4(0.6, 0.1, 0.1, 1.0);
varying vec3 rest; varying vec4 surf; varying float print_;
void vertex() { rest = CUSTOM0.xyz; print_ = CUSTOM0.w; surf = vec4(UV, UV2); }
vec3 tri_n(sampler2D t, vec3 p, vec3 w) { return (texture(t, p.zy).xyz * w.x + texture(t, p.xz).xyz * w.y + texture(t, p.xy).xyz * w.z) * 2.0 - 1.0; }
// The tone curve fades whatever is bright towards white, so a red apron in the sun turned pink. Strong colours are made deeper to begin with; white, grey, yellow and skin stay as they are.
vec3 deep(vec3 c) {
	float hi = max(c.r, max(c.g, c.b)); float s = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001); s = smoothstep(0.45, 0.95, s);
	float mid = c.r + c.g + c.b - hi - min(c.r, min(c.g, c.b)); s *= 1.0 - smoothstep(0.28, 0.60, mid / max(hi, 0.001));      // yellow, straw and wood would turn to mustard
	return max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.0 + 0.30 * s), vec3(0.0)) * (1.0 - 0.58 * s * smoothstep(0.12, 0.65, hi));
}
void fragment() {
	float kind = floor(surf.z + 0.5); float glow = surf.w;
	vec3 fc = cross(dFdx(rest), dFdy(rest)); vec3 w = pow(abs(fc / max(length(fc), 1e-9)) + 0.02, vec3(3.0)); w /= w.x + w.y + w.z;
	vec3 c = COLOR.rgb; float rough = surf.x; float metal = surf.y;
	float nz = texture(noise_tex, rest.xy * 1.9 + rest.z).g; float grime = texture(noise_tex, rest.zy * 0.8 + rest.x * 0.5).r;
	if (print_ > 50.0) {             // sailor's stripes
		float f = fract(print_); float aa = clamp(fwidth(print_), 0.01, 0.5); float s = smoothstep(0.0, aa, f) * smoothstep(0.45 + aa, 0.45, f); s = mix(s, 0.45, smoothstep(0.35, 0.5, aa));
		c = mix(c, IN(ink.rgb) * (0.80 + 0.35 * nz), s);
	} else if (print_ < -2.5) {      // moons and stars, in gold thread
		vec2 q = vec2(atan(rest.z, rest.x) * 2.4, rest.y / 0.105); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 cell = floor(q); float h = fract(abs(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5)); float aa = clamp(fwidth(q.x) + fwidth(q.y), 0.02, 0.4);
		vec2 o = fract(q) - 0.5; o.x *= 1.15; float r = length(o); float a = atan(o.y, o.x) + h * 6.0; float star = r - 0.17 * (1.0 + 0.55 * cos(a * 5.0)); float moon = max(r - 0.27, 0.25 - length(o - vec2(0.13, 0.05)));
		float gold = smoothstep(aa * 0.4, -aa * 0.4, h < 0.68 ? star : moon); c = mix(c, vec3(0.90, 0.56, 0.12), gold); rough = mix(rough, 0.35, gold); metal = mix(metal, 0.5, gold);
	} else if (print_ < -1.5) {      // lemons, each with a leaf
		vec2 q = rest.yz / 0.105; q.x += 0.5 * mod(floor(q.y), 2.0); vec2 cell = floor(q); float h = fract(abs(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5)); float aa = clamp(fwidth(q.x) + fwidth(q.y), 0.02, 0.4);
		vec2 o = fract(q) - 0.5; float a = h * 2.4 - 1.2; o = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * o; float tip = length(o * vec2(1.0, 1.45)) - 0.05 * smoothstep(0.10, 0.0, abs(o.y)); vec2 l = o - vec2(0.25, 0.13); l = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * l;
		c = mix(c, vec3(0.03, 0.17, 0.03), smoothstep(0.13 + aa * 0.5, 0.13 - aa * 0.5, length(l * vec2(1.0, 2.6)))); c = mix(c, vec3(0.93, 0.60, 0.03) * (0.85 + 0.5 * smoothstep(0.1, -0.1, o.y - 0.05)), smoothstep(0.25 + aa * 0.5, 0.25 - aa * 0.5, tip));
	} else if (print_ < -0.5) {      // little flowers
		vec2 q = rest.yz / 0.062; vec2 cell = floor(q); float h = fract(abs(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5)); float aa = clamp(fwidth(q.x) + fwidth(q.y), 0.02, 0.4);
		vec2 o = fract(q) - 0.5 - vec2(cos(h * 6.28), sin(h * 6.28)) * 0.16; float r = length(o); float petal = 0.23 + 0.07 * cos(atan(o.y, o.x) * 5.0 + h * 20.0); float on = step(h, 0.72);
		c = mix(c, IN(ink.rgb), smoothstep(petal + aa * 0.5, petal - aa * 0.5, r) * on); c = mix(c, vec3(0.95, 0.58, 0.04), smoothstep(0.10 + aa * 0.5, 0.10 - aa * 0.5, r) * on);
	}
	vec3 d = vec3(0.0); float k = 0.0;
	float crease = 0.0;
	if (kind == 1.0) {               // cloth: a weave, and soft creases that hang and bunch
		d = tri_n(cloth_n, rest * 1.6, w); k = 0.30; c *= 0.86 + 0.26 * grime;
		vec3 q = rest + 0.035 * sin(rest.yzx * 9.0 + 1.3); float a_ = sin(q.y * 15.0 + q.x * 8.0 + 1.8 * sin(q.z * 9.0 + q.y * 4.0)); float b_ = sin(q.z * 21.0 - q.y * 10.0 + 1.5 * sin(q.x * 11.0 + q.y * 6.0));
		a_ = 0.5 + 0.5 * a_; b_ = 0.5 + 0.5 * b_; crease = 1.0 - a_ * a_ * a_ * 0.65 - b_ * b_ * b_ * 0.35;      // broad swells with narrower valleys between
		c *= 0.80 + 0.25 * crease;
	}
	else if (kind == 3.0) { d = tri_n(metal_n, rest * 1.3, w); k = 0.7; float o = texture(metal_o, rest.xy * 1.3).g; rough = clamp(rough * (0.62 + o * 0.95), 0.12, 0.9); c *= 0.78 + 0.34 * grime; }
	else if (kind == 2.0 || kind == 7.0) { d = tri_n(metal_n, rest * 2.2, w); k = 0.45; rough = clamp(rough + (nz - 0.5) * 0.3, 0.2, 1.0); }
	else if (kind == 4.0) {          // hair: strands that fall straight down and part at the crown, light catching some of them
		vec2 side = vec2(rest.z * w.x + rest.x * w.z, 0.0); vec2 crown = vec2(atan(rest.z, rest.x + 0.03) * 0.11, 0.0); float across = mix(side.x, crown.x, smoothstep(0.45, 0.75, w.y));
		float fine_ = texture(noise_tex, vec2(across * 9.0, rest.y * 0.55)).g; float lock_ = texture(noise_tex, vec2(across * 2.6 + 0.3, rest.y * 0.35)).r; float strand = fine_ * 0.55 + lock_ * 0.45;
		float far = clamp(fwidth(across) * 60.0, 0.0, 1.0); strand = mix(strand, 0.5, far * 0.7);
		c *= 0.50 + 1.05 * strand; c += vec3(0.10, 0.075, 0.055) * smoothstep(0.52, 0.80, strand) * (1.0 - rough) * 1.8 * (0.3 + dot(c, vec3(0.6))); rough = clamp(rough + (0.5 - strand) * 0.6, 0.26, 0.95); d = vec3((fine_ - 0.5) * 2.2, 0.0, 0.0); k = 0.8;
	}
	else if (kind == 10.0) {         // fur: short strands that run downhill and wander; print_ says how much this spot looks forwards or back instead of sideways
		float turn = smoothstep(0.30, 0.70, print_); float wander = (texture(noise_tex, rest.zy * 1.1 + rest.x * 0.7).r - 0.5) * 0.10; vec2 a = vec2(rest.z + wander, rest.y), b = vec2(rest.x + wander + 0.37, rest.y);
		float fine_ = mix(texture(noise_tex, b * vec2(7.5, 1.7)).g, texture(noise_tex, a * vec2(7.5, 1.7)).g, turn); float lock_ = mix(texture(noise_tex, b * vec2(2.4, 0.8)).r, texture(noise_tex, a * vec2(2.4, 0.8)).r, turn);
		float far = clamp(fwidth(rest.y) * 60.0, 0.0, 1.0); float strand = mix(fine_ * 0.6 + lock_ * 0.4, 0.5, far * 0.6); c *= 0.56 + 0.92 * strand; rough = clamp(rough + (0.5 - strand) * 0.4, 0.5, 0.98); d = vec3((fine_ - 0.5) * 1.8, 0.0, 0.0); k = 0.7;
	}
	else if (kind == 0.0) { SSS_STRENGTH = 0.35; rough = clamp(rough + (nz - 0.5) * 0.12, 0.3, 0.8); c *= 0.95 + 0.10 * nz; }
	if (!(dot(NORMAL, NORMAL) > 0.5)) { NORMAL = vec3(0.0, 0.0, 1.0); }   // a broken normal would bloom into a white blob
	NORMAL = normalize(NORMAL + d * vec3(1.0, 1.0, 0.0) * k * 0.5);
	if (kind == 1.0) {               // the creases lean the surface: slope of the crease height across the screen, turned into a tilt
		vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX); vec3 r1 = cross(py, NORMAL); vec3 r2 = cross(NORMAL, px); float det = dot(px, r1);
		vec3 g = sign(det) * (dFdx(crease) * r1 + dFdy(crease) * r2); NORMAL = normalize(max(abs(det), 1e-9) * NORMAL - g * 0.028);
	}
	if (kind == 8.0) { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); EMISSION = c * (0.18 + f * 1.5) * glow; c *= 0.55; rough = 0.06; SPECULAR = 0.8; }
	if (kind == 6.0) { float fl = 0.85 + 0.15 * sin(TIME * 7.0 + rest.y * 9.0) * sin(TIME * 4.3 + rest.x * 5.0); EMISSION = c * glow * fl; }
	if (kind == 9.0) { CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.05; }
	if (kind != 0.0) { c = deep(c); }
	c *= 1.14; ALBEDO = min(c, 0.62 + (c - 0.62) * 0.35);       // white cloth keeps its shape in the sun
	ROUGHNESS = rough; METALLIC = metal;
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.65;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	EMISSION += IN(rim.rgb) * edge * rim_power * (0.35 + 0.65 * COLOR.a) * (0.25 + c) + IN(flash.rgb) * flash.a * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * 2.6;   // a hit lights the outline and leaves the sculpt readable
	if (dissolve > 0.0) { float q = texture(noise_tex, rest.xy * 1.4 + rest.z * 0.6).g; if (q < dissolve) { discard; } EMISSION += vec3(1.0, 0.6, 0.2) * smoothstep(dissolve + 0.09, dissolve, q) * 4.0; }
	OUT_ALBEDO OUT_EMISSION
}
