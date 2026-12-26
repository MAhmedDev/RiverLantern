shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://view/screen.gdshaderinc"
// Paints the boxes of view/city.gd: windows with shutters, pantiles, terraces, washing, glazed domes, railings.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform vec4 walkers[10];
uniform sampler2D lamp_tex : filter_linear, repeat_disable, hint_default_black;
uniform float dusk = 0.0;
uniform bool use_fog = true;
varying vec3 wp; varying flat vec4 f; varying flat vec2 base; varying float near;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
global uniform float rained;          // rain on the roofs, 0 to 1
void vertex() {
	f = CUSTOM0; base = CUSTOM1.xy; wp = VERTEX; near = 0.0;
	if (CUSTOM1.z > 0.0) {      // washing in the wind; people brush it aside
		float gust = textureLod(noise_tex, wp.xz / 40.0 + vec2(TIME * 0.045, TIME * 0.018), 0.0).r;
		VERTEX.z += (sin(TIME * 2.3 + f.y * 40.0 + wp.x * 2.0) * 0.07 + (gust - 0.42) * 0.55) * CUSTOM1.z; VERTEX.x += sin(TIME * 1.7 + f.y * 60.0) * 0.03 * CUSTOM1.z;
	}
	if (f.x == 9.0) { for (int i = 0; i < 10; i++) { near = max(near, smoothstep(3.2, 1.0, distance(wp.xz, walkers[i].xy)) * walkers[i].z); } }
	if (f.x >= 100.0) {      // over the street: what is this high up covers whoever stands a little further back, since the camera looks down at a slant
		f.x -= 100.0; vec2 over = wp.xz - vec2(0.0, max(0.0, wp.y - 0.9) * 0.69); for (int i = 0; i < 10; i++) { near = max(near, smoothstep(2.2, 1.1, distance(over, walkers[i].xy)) * walkers[i].z * 1.2); }
	}
}
// The tone curve fades whatever is bright towards white, so red awnings in the sun turned pink. Strong colours are made deeper to begin with; white, grey, yellow and skin stay as they are.
vec3 deep(vec3 c) {
	float hi = max(c.r, max(c.g, c.b)); float s = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001); s = smoothstep(0.45, 0.95, s);
	float mid = c.r + c.g + c.b - hi - min(c.r, min(c.g, c.b)); s *= 1.0 - smoothstep(0.28, 0.60, mid / max(hi, 0.001));      // yellow, straw and wood would turn to mustard
	return max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.0 + 0.30 * s), vec3(0.0)) * (1.0 - 0.58 * s * smoothstep(0.12, 0.65, hi));
}
void fragment() {
	if (near > 0.0) { float gr = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))); if (near * 0.72 > gr) { discard; } }      // washing, lamps and parasols in front of a hero
	int kind = int(f.x + 0.5); vec3 paint = pow(COLOR.rgb, vec3(1.75)); vec3 c = paint; vec2 u = UV; float rough = 0.88; float metal = 0.0; vec3 e = vec3(0.0); float ao = 1.0; vec3 n = NORMAL; vec3 add = vec3(0.0);
	vec3 nz = texture(noise_tex, vec2(wp.x + wp.z * 0.7, wp.y + wp.z * 0.3) / 7.0).rgb; vec3 fine = texture(noise_tex, vec2(wp.x + wp.z, wp.y - wp.z) / 1.9).rgb;
	if (kind == 0) {      // plaster: sun-bleached, patched, stained below the sills
		float bays = max(1.0, floor(f.z / 1.05)); float bay = f.z / bays; float b = floor(u.x / bay); float lv = floor(u.y / 1.3); vec2 q = vec2((u.x / bay - b - 0.5) * bay, u.y - lv * 1.3); float id = hash(vec2(b + f.y * 17.0, lv + f.y * 31.0));
		c *= 0.80 + 0.36 * nz.r; c = mix(c, c * 1.18 + 0.03, smoothstep(0.55, 0.75, fine.g) * 0.35); float bare = smoothstep(0.63, 0.67, nz.b * 0.7 + fine.r * 0.3); c = mix(c, vec3(0.50, 0.38, 0.25) * (0.7 + 0.5 * fine.g), bare * 0.75);
		float band = smoothstep(0.38, 0.34, u.y); c = mix(c, vec3(0.24, 0.225, 0.22) * (0.8 + 0.4 * fine.r), band); c *= 1.0 - 0.28 * smoothstep(0.025, 0.0, abs(q.y - 0.03)) * step(0.5, lv);
		vec3 wood = id < 0.4 ? vec3(0.07, 0.20, 0.13) : (id < 0.7 ? vec3(0.19, 0.11, 0.065) : (id < 0.9 ? vec3(0.12, 0.23, 0.30) : vec3(0.32, 0.33, 0.31)));
		if (f.w > 0.9) {
			bool shop = lv < 0.5; float hw = shop ? min(0.34, bay * 0.36) : 0.17; float lo = shop ? 0.0 : 0.30; float hi = shop ? 0.86 : 0.98; float aa = fwidth(q.x) + 0.004;
			float frame = step(abs(q.x), hw + 0.055) * step(lo - 0.05, q.y) * step(q.y, hi + 0.06); float hole = step(abs(q.x), hw) * step(lo, q.y) * step(q.y, hi); float leafs = step(abs(abs(q.x) - hw - 0.10), 0.085) * step(lo, q.y) * step(q.y, hi) * (shop ? 0.0 : 1.0);
			c *= 1.0 - 0.30 * smoothstep(0.30, 0.0, abs(q.x)) * smoothstep(0.0, 0.26, q.y) * step(q.y, lo) * (shop ? 0.0 : 1.0) * nz.g * 1.6;
			c = mix(c, mix(paint, vec3(0.86, 0.79, 0.65), 0.72), frame); float open = step(0.24, hash(vec2(id, 3.0)));
			if (leafs > 0.5) { c = wood * (0.72 + 0.45 * smoothstep(0.35, 0.65, abs(fract(q.y * 17.0) - 0.5) * 2.0)); }
			if (shop && abs(q.x) < hw + 0.04 && q.y > 0.95 && q.y < 1.15 && hash(vec2(id, 11.0)) < 0.62) {      // a painted board with a name nobody can read from up here
				float k = hash(vec2(id, 12.0)); vec3 board = k < 0.3 ? vec3(0.05, 0.16, 0.10) : (k < 0.55 ? vec3(0.34, 0.045, 0.035) : (k < 0.8 ? vec3(0.05, 0.11, 0.24) : vec3(0.70, 0.62, 0.45))); vec2 l = vec2(q.x * 21.0, (q.y - 1.05) / 0.055); float cell = floor(l.x);
				float glyph = step(abs(l.y), 0.55 + 0.45 * step(0.6, hash(vec2(cell, id)))) * step(abs(fract(l.x) - 0.5), 0.34) * step(0.22, abs(fract(l.x * (1.0 + step(0.5, hash(vec2(cell, id + 2.0)))) + l.y * 0.2) - 0.5)) * step(0.16, hash(vec2(cell, id + 5.0))) * step(abs(q.x), hw - 0.03);
				c = mix(board, k < 0.8 ? vec3(0.86, 0.68, 0.34) : vec3(0.30, 0.05, 0.04), glyph * 0.9) * (0.85 + 0.3 * fine.g);
			}
			if (hole > 0.5) {
				if (shop) {
					float v = hash(vec2(id, 8.0)); float w = abs(q.x) / hw; float soft = smoothstep(0.030, 0.008, aa);
					if (v < 0.34) {          // open: a counter, shelves of things behind it, a lamp
						float row = q.y * 5.2; vec2 cell = vec2(floor(q.x * 17.0), floor(row)); float good = hash(cell + id * 9.0); float item = step(abs(fract(q.x * 17.0) - 0.5), 0.40) * step(0.08, fract(row)) * step(fract(row), 0.36 + 0.44 * hash(cell + 3.1)); vec3 g = 0.5 + 0.5 * cos(6.2832 * (good + vec3(0.0, 0.36, 0.70)));
						c = mix(vec3(0.10, 0.06, 0.035), g * vec3(0.42, 0.30, 0.18), item * soft); e = vec3(1.0, 0.56, 0.22) * (0.16 + 0.60 * q.y) * mix(0.55, 1.5, dusk) * mix(vec3(1.0), 0.25 + g, item * soft);
						if (q.y < 0.27) { c = wood * (1.6 + 0.5 * step(0.235, q.y)) * (0.8 + 0.3 * step(0.08, abs(fract(q.x * 7.0) - 0.5))); e = vec3(0.0); }
					} else if (v < 0.70) {   // a double door: panels, a gap, brass, a fanlight above
						float py = fract(q.y / 0.31); float panel = step(abs(w - 0.52), 0.30) * step(0.13, py) * step(py, 0.87); float lip = panel - step(abs(w - 0.52), 0.24) * step(0.19, py) * step(py, 0.81);
						c = wood * 1.55 * (1.0 - 0.26 * panel + 0.30 * lip) * (0.85 + 0.3 * fine.g) * mix(0.35, 1.0, step(0.035, w)); c = mix(c, vec3(0.80, 0.56, 0.20), smoothstep(0.024, 0.016, length(vec2(abs(q.x) - 0.035, q.y - 0.36))));
						if (q.y > 0.64) { vec2 o = vec2(q.x, q.y - 0.64); float fan = step(0.10, abs(fract(atan(o.y, o.x) / 3.1416 * 5.0) - 0.5) * 2.0 * length(o) * 5.0); c = mix(wood * 1.3, vec3(0.05, 0.07, 0.09), fan * step(0.66, q.y)); e = vec3(1.0, 0.62, 0.28) * fan * step(0.66, q.y) * mix(0.05, 1.3, dusk) * step(0.4, hash(vec2(id, 6.0))); }
					} else {                 // the roller is down, and somebody has been at it with a brush
						float rib = 0.5 + 0.5 * sin(q.y * 95.0); vec3 pt = hash(vec2(id, 7.0)) < 0.5 ? vec3(0.21, 0.27, 0.26) : vec3(0.30, 0.22, 0.17); c = pt * mix(0.95, 0.62 + 0.62 * rib, soft) * (0.75 + 0.5 * nz.g); vec3 ink = 0.5 + 0.5 * cos(6.2832 * (hash(vec2(id, 4.0)) + vec3(0.0, 0.33, 0.67)));
						float wave = q.y - 0.40 - 0.10 * sin(q.x * 21.0 + id * 40.0) - 0.05 * sin(q.x * 47.0); c = mix(c, ink * 0.55, smoothstep(0.034, 0.022, abs(wave)) * step(w, 0.82) * step(0.45, hash(vec2(id, 2.0)))); c *= mix(0.45, 1.0, step(0.05, q.y));
					}
				}
				else if (open < 0.5) { c = wood * (0.72 + 0.45 * smoothstep(0.35, 0.65, abs(fract(q.y * 17.0) - 0.5) * 2.0)) * step(0.012, abs(q.x)); }
				else { float bar = max(step(abs(q.x), 0.013), step(abs(q.y - 0.72), 0.013)); c = mix(vec3(0.045, 0.060, 0.075), vec3(0.86, 0.82, 0.74), bar); rough = 0.18; float lit = step(hash(vec2(id, 5.0)), mix(0.10, 0.72, dusk)); e = vec3(1.0, 0.62, 0.28) * lit * (1.0 - bar) * mix(0.35, 1.9, dusk) * (0.7 + 0.5 * fine.r); }
			}
		}
		ao = 0.72 + 0.28 * smoothstep(0.0, 1.0, u.y); vec3 t = texture(rock_n, vec2(wp.x + wp.z, wp.y) / 3.0).xyz * 2.0 - 1.0; add = t * 0.10;
	} else if (kind == 1) {   // pantiles: rounded rows running down the slope
		float r = u.x / 0.17; float x = fract(r) * 2.0 - 1.0; float course = u.y / 0.24 + 0.08 * hash(vec2(floor(r), f.y)); float id = hash(vec2(floor(r), floor(course))); float round_ = sqrt(max(0.0, 1.0 - x * x)); float px = fwidth(r);
		float soft = smoothstep(0.9, 0.35, px); c *= (0.72 + 0.50 * id * soft + 0.2 * (1.0 - soft)) * mix(0.80, 0.42 + 0.66 * round_, soft); c *= 1.0 - 0.35 * smoothstep(0.86, 1.0, fract(course)) * soft; c = mix(c, vec3(0.44, 0.42, 0.24) * 0.62, smoothstep(0.52, 0.64, textureLod(noise_tex, wp.xz / 9.0, 3.5).g + (id - 0.5) * 0.14 * soft) * 0.38); add = vec3(x * 0.55 * soft, 0.0, 0.0);
	} else if (kind == 2) {   // roof terrace
		vec2 g = u / 0.34; vec2 q = abs(fract(g) - 0.5); float px = max(fwidth(g.x), fwidth(g.y)); float joint = smoothstep(0.5 - 0.05 - px, 0.5, max(q.x, q.y)) * smoothstep(0.7, 0.2, px); c *= (0.80 + 0.26 * hash(floor(g) + f.y)) * (0.68 + 0.55 * nz.r); c = mix(c, c * 0.55, joint); vec2 edge = min(u, vec2(f.z, f.w) - u); ao = 0.55 + 0.45 * smoothstep(0.0, 0.7, min(edge.x, edge.y));
	} else if (kind == 3) { c *= 0.84 + 0.28 * fine.r;
	} else if (kind == 4 || kind == 9) {   // washing: hems, stripes on some, light coming through
#ifdef TOWN_KINSHASA
		// Printed cotton: every length its own pattern, in the cloth's colour, a second one and cream
		float wax = floor(fract(f.y * 7.0) * 5.0); vec3 other = vec3(1.0) - paint; other = mix(vec3(0.030, 0.040, 0.075), clamp(paint.brg * 1.1, 0.0, 1.0), step(0.5, fract(f.y * 31.0))); vec3 cream = vec3(0.86, 0.78, 0.60); float px_ = max(fwidth(u.x), fwidth(u.y)) * 3.4; float near_ = smoothstep(0.9, 0.3, px_);
		vec2 w = u * 3.4; w.x += 0.5 * mod(floor(w.y), 2.0); vec2 o = fract(w) - 0.5; float l = length(o); float an = atan(o.y, o.x); vec3 pat = c;
		if (wax < 1.0) { pat = mix(c, other, step(0.5, fract(l * 5.0)) * step(l, 0.48)); pat = mix(pat, cream, step(l, 0.10)); }
		else if (wax < 2.0) { pat = mix(c, other, step(l, 0.26 + 0.16 * cos(an * 5.0))); pat = mix(pat, cream, step(abs(l - 0.12), 0.045)); }
		else if (wax < 3.0) { float z = abs(fract(u.x * 3.0) - 0.5) * 0.5 + u.y * 2.4; pat = mix(c, other, step(0.55, fract(z * 1.5))); pat = mix(pat, cream, step(0.86, fract(z * 1.5))); }
		else if (wax < 4.0) { vec2 h = u * vec2(2.2, 1.7); h.y += 0.5 * mod(floor(h.x), 2.0); vec2 q_ = fract(h) - 0.5; float leaf_ = abs(q_.x) - 0.42 * cos(clamp(q_.y * 3.1416, -1.57, 1.57)) * 0.8; pat = mix(c, other, step(leaf_, 0.0) * step(0.22, abs(fract(q_.y * 7.0 + abs(q_.x) * 5.0) - 0.5) * 2.0)); pat = mix(pat, cream, step(abs(q_.x), 0.030)); }
		else { pat = mix(c, cream, step(0.72, fract(u.y * 4.0)) * 0.9); pat = mix(pat, other, step(0.86, fract(u.y * 4.0))); }
		c = mix(mix(c, other, 0.34), pat, near_);
#else
		float st = fract(f.y * 7.0); if (st < 0.30) { float s = step(0.5, fract(u.x * (3.0 + st * 14.0))); c = mix(c, vec3(0.95, 0.93, 0.88), s * 0.75); } else if (st < 0.42) { vec2 d = fract(u * 6.0) - 0.5; c = mix(c, vec3(0.86, 0.24, 0.22), smoothstep(0.22, 0.18, length(d)) * 0.8); }
#endif
		c *= 0.86 + 0.20 * sin(u.x * 24.0 + f.y * 20.0 + u.y * 2.0) * (1.0 - u.y / max(f.w, 0.1)) + 0.06; BACKLIGHT = c * 0.40; rough = 0.95;
	} else if (kind == 5) {   // glazed tiles on a dome, in a pattern of two colours
		vec2 g = vec2(u.x * 2.0, u.y * 2.6); float row = floor(g.y); g.x += 0.5 * mod(row, 2.0); vec2 id = floor(g); vec2 q = abs(fract(g) - 0.5); vec3 other = COLOR.r > 0.5 ? vec3(0.10, 0.40, 0.26) : vec3(0.94, 0.80, 0.42); c = mix(c, other, step(0.5, fract((id.x + id.y) * 0.25 + 0.1) * 1.0)); c *= 0.80 + 0.30 * hash(id); c = mix(c, vec3(0.22, 0.20, 0.17), smoothstep(0.42, 0.50, max(q.x, q.y)) * 0.7); rough = 0.16;
	} else if (kind == 6) { e = c * mix(0.8, 2.1, dusk); c *= 0.5;
	} else if (kind == 7) { float k = fine.r * 0.6 + texture(noise_tex, wp.xz * 1.7 + wp.y).g * 0.4; c *= 0.45 + 1.15 * k; add = (vec3(fine.g, fine.b, nz.r) - 0.5) * 1.1; BACKLIGHT = c * 0.25;
	} else if (kind == 8) { float x = fract(u.x / 0.085); float px = fwidth(u.x / 0.085); if (abs(x - 0.5) > 0.16 + px * 0.12 && u.y < 0.38 && u.y > 0.03) { discard; } rough = 0.5; metal = 0.6;
	} else if (kind == 10) { rough = 0.35; metal = 0.75; c *= 0.8 + 0.3 * fine.g; }
#if defined(TOWN_IQUITOS) || defined(TOWN_KINSHASA)
	else if (kind == 12) {        // corrugated iron: sheets of different age, rust running down from the nails
		float r = u.x / 0.115; float px = fwidth(r); float soft = smoothstep(0.8, 0.25, px); float w = sin(r * 6.2832); vec2 sheet = vec2(floor(u.x / 0.92 + f.y * 7.0), floor(u.y / 1.25 + f.y * 3.0)); float id = hash(sheet + f.y * 13.0);
		c *= (0.80 + 0.36 * id) * (1.0 + 0.24 * w * soft); float rust = smoothstep(0.50, 0.68, nz.r * 0.55 + fine.g * 0.45 + (id - 0.5) * 0.34); c = mix(c, vec3(0.270, 0.105, 0.042) * (0.65 + 0.8 * fine.r), rust * 0.82);
		float lap = fract(u.y / 1.25 + f.y * 3.0); c *= 1.0 - 0.42 * smoothstep(0.045, 0.0, lap) * soft; c *= 1.0 - 0.30 * smoothstep(0.03, 0.0, fract(u.x / 0.92 + f.y * 7.0)) * soft; add = vec3(w * 0.60 * soft, 0.0, 0.0); rough = mix(0.42, 0.92, rust); metal = 0.30 * (1.0 - rust);
	}
#endif
#ifdef TOWN_IQUITOS
	else if (kind == 13) {        // palm thatch: long straws down the slope, laid in rows
		float a = texture(noise_tex, vec2(u.x * 1.7, u.y * 0.16) + f.y * 5.0).g; float b = texture(noise_tex, vec2(u.x * 0.6 + f.y, 0.3)).r; float row = u.y / 0.30 + b * 0.9 + a * 0.25; float lip = fract(row); float soft = smoothstep(0.7, 0.2, fwidth(row));
		c *= 0.34 + 1.24 * a; c *= mix(0.88, 0.50 + 0.70 * lip, soft); c = mix(c, vec3(0.150, 0.170, 0.055) * (0.6 + 0.7 * fine.g), smoothstep(0.56, 0.74, nz.g) * 0.45); add = vec3((a - 0.5) * 1.1, 0.0, 0.0); rough = 1.0;
	} else if (kind == 11) {      // painted boards, the paint long past its best; openings without glass
		bool flat_ = hash(vec2(f.y, 5.0)) < 0.55; float bd = (flat_ ? u.y : u.x) / 0.155; float n_ = floor(bd); float px = fwidth(bd); float soft = smoothstep(0.7, 0.2, px); float id = hash(vec2(n_, f.y * 31.0));
		c *= mix(0.97, 0.80 + 0.34 * id, soft); float bare = smoothstep(0.52, 0.66, fine.g * 0.55 + nz.b * 0.45 + (id - 0.5) * 0.18); c = mix(c, vec3(0.265, 0.165, 0.090) * (0.6 + 0.8 * texture(noise_tex, flat_ ? vec2(u.x * 0.3, u.y * 3.0) : vec2(u.x * 3.0, u.y * 0.3)).g), bare * 0.80); c *= 1.0 - 0.55 * smoothstep(0.10, 0.0, min(fract(bd), 1.0 - fract(bd))) * soft;
		if (f.w > 0.7 && f.z > 0.8) {
			float bays = max(1.0, floor(f.z / 1.15)); float bay = f.z / bays; float b = floor(u.x / bay); float lv = floor(u.y / 1.2); vec2 q = vec2((u.x / bay - b - 0.5) * bay, u.y - lv * 1.2); float k = hash(vec2(b + f.y * 17.0, lv + f.y * 23.0)); bool door = lv < 0.5 && k < 0.42;
			float hw = door ? 0.21 : 0.25; float lo = door ? 0.0 : 0.38; float hi = door ? 0.88 : 0.86; float hole = step(abs(q.x), hw) * step(lo, q.y) * step(q.y, hi); float frame = step(abs(q.x), hw + 0.045) * step(lo - 0.045, q.y) * step(q.y, hi + 0.045);
			vec3 trim = k < 0.5 ? vec3(0.62, 0.60, 0.50) : (k < 0.75 ? vec3(0.06, 0.24, 0.30) : vec3(0.42, 0.10, 0.05)); c = mix(c, trim * (0.8 + 0.3 * fine.r), frame);
			if (hole > 0.5) { float slat = step(0.30, abs(fract(q.y * 13.0) - 0.5) * 2.0); float shut = step(hash(vec2(k, 2.0)), 0.40); float side = step(q.x, mix(-hw, hw, shut) * 0.2); c = mix(vec3(0.030, 0.024, 0.020), trim * (0.55 + 0.5 * slat), (1.0 - side) * step(0.3, hash(vec2(k, 9.0)))); float lit = step(hash(vec2(k, 5.0)), mix(0.06, 0.78, dusk)) * side; e = vec3(1.0, 0.60, 0.24) * lit * mix(0.25, 1.7, dusk) * (0.5 + 0.7 * fine.r); }
		}
		ao = 0.70 + 0.30 * smoothstep(0.0, 0.8, u.y); rough = 0.92;
	} else if (kind == 14) {      // a merchant's house: glazed tiles from overseas, an arcade below, tall windows above
		float bays = max(1.0, floor(f.z / 1.15)); float bay = f.z / bays; float b = floor(u.x / bay); float lv = floor(u.y / 1.3); vec2 q = vec2((u.x / bay - b - 0.5) * bay, u.y - lv * 1.3); float id = hash(vec2(b + f.y * 17.0, lv + f.y * 31.0));
		vec2 g = u / 0.215; float px = max(fwidth(g.x), fwidth(g.y)); float soft = smoothstep(0.55, 0.15, px); vec2 t = fract(g) - 0.5; float r = length(t); float d = abs(t.x) + abs(t.y); float sty = floor(hash(vec2(f.y, 8.0)) * 3.0);
		float mark = sty < 0.5 ? max(step(abs(r - 0.36), 0.07), step(d, 0.17)) : (sty < 1.5 ? max(step(abs(d - 0.44), 0.07), step(r, 0.13)) : step(0.5, fract((floor(g.x) + floor(g.y)) * 0.5)) * step(max(abs(t.x), abs(t.y)), 0.44));
		vec3 pale = vec3(0.70, 0.66, 0.54); vec3 tone = mix(pale, paint * 0.95, mark); vec3 mean = mix(pale, paint * 0.95, 0.36); c = mix(mean, tone, soft) * (0.86 + 0.24 * hash(floor(g))) * (0.86 + 0.28 * nz.r); c = mix(c, vec3(0.36, 0.30, 0.22) * (0.8 + 0.4 * fine.r), smoothstep(0.65, 0.70, nz.b * 0.6 + fine.g * 0.4) * 0.8); rough = 0.34;
		vec3 stone = vec3(0.62, 0.55, 0.42) * (0.85 + 0.25 * fine.r); bool low = lv < 0.5;
		if (f.w > 0.9) {
			float hw = low ? min(0.40, bay * 0.37) : 0.20; float top = low ? 0.62 : 0.72; float arch = low ? hw : 0.20; float above = q.y - top; float hole = (q.y < top ? step(abs(q.x), hw) : step(length(vec2(q.x, above * (low ? 1.25 : 1.0))), arch)) * step(low ? -1.0 : 0.02, q.y);
			float rim = (q.y < top ? step(abs(q.x), hw + 0.075) : step(length(vec2(q.x, above * (low ? 1.25 : 1.0))), arch + 0.075)); c = mix(c, stone, max(rim, low ? step(u.y, 0.10) : 0.0));
			if (hole > 0.5) { vec3 wood = id < 0.5 ? vec3(0.05, 0.20, 0.16) : vec3(0.15, 0.08, 0.04); if (low) { float w = abs(q.x) / hw; c = q.y < 0.70 ? wood * (0.9 + 0.5 * step(0.2, abs(fract(q.y * 3.1) - 0.5))) * step(0.03, w) : vec3(0.03); e = vec3(1.0, 0.60, 0.26) * step(0.70, q.y) * mix(0.10, 1.3, dusk); }
				else { float slat = 0.6 + 0.5 * step(0.35, abs(fract(q.y * 15.0) - 0.5) * 2.0); float open = step(0.45, id); c = mix(wood * slat * 1.4, vec3(0.05, 0.05, 0.05), open * step(abs(q.x), 0.12)); e = vec3(1.0, 0.62, 0.28) * open * step(abs(q.x), 0.12) * mix(0.10, 1.6, dusk) * step(0.3, hash(vec2(id, 4.0))); } rough = 0.8; }
		}
		c = mix(c, stone * 0.95, smoothstep(0.05, 0.03, abs(q.y - 1.22)) * step(0.0, u.y - 0.5)); ao = 0.74 + 0.26 * smoothstep(0.0, 1.0, u.y);
	}
#endif
#ifdef TOWN_KINSHASA
	else if (kind == 16) {        // painted plaster, a second colour up to the knee, red dust thrown up by the rain
		float bays = max(1.0, floor(f.z / 1.10)); float bay = f.z / bays; float b = floor(u.x / bay); vec2 q = vec2((u.x / bay - b - 0.5) * bay, u.y); float id = hash(vec2(b + f.y * 17.0, f.y * 31.0)); float who = hash(vec2(f.y, 4.0));
		c *= 0.82 + 0.32 * nz.r; c = mix(c, c * 1.15 + 0.03, smoothstep(0.55, 0.75, fine.g) * 0.4); vec3 dado = who < 0.30 ? vec3(0.030, 0.135, 0.300) : (who < 0.55 ? vec3(0.300, 0.060, 0.035) : (who < 0.78 ? vec3(0.045, 0.190, 0.130) : vec3(0.150, 0.105, 0.070)));
		c = mix(c, dado * (0.75 + 0.45 * fine.r), smoothstep(0.42, 0.41, u.y)); c = mix(c, vec3(0.80, 0.74, 0.60), smoothstep(0.018, 0.012, abs(q.y - 0.44)) * 0.8); c = mix(c, vec3(0.260, 0.120, 0.060), smoothstep(0.42 * (0.4 + nz.b), 0.0, u.y) * 0.65);
		if (f.w > 0.9) {
			bool door = id < 0.46; float hw = door ? 0.21 : 0.24; float lo = door ? 0.0 : 0.46; float hi = door ? 0.94 : 0.90; vec3 iron = hash(vec2(id, 2.0)) < 0.5 ? vec3(0.040, 0.200, 0.290) : vec3(0.330, 0.085, 0.045); float trim = step(abs(q.x), hw + 0.05) * step(lo - 0.05, q.y) * step(q.y, hi + 0.05); float hole = step(abs(q.x), hw) * step(lo, q.y) * step(q.y, hi);
			c = mix(c, vec3(0.78, 0.72, 0.58) * (0.85 + 0.3 * fine.r), trim);
			if (hole > 0.5) {
				float open = step(0.52, hash(vec2(id, 3.0))); vec3 room = vec3(0.040, 0.030, 0.026); float lit = step(hash(vec2(id, 5.0)), mix(0.10, 0.75, dusk));
				if (door) { float panel = step(abs(abs(q.x) - hw * 0.5), hw * 0.34) * step(0.10, fract(q.y / 0.47)) * step(fract(q.y / 0.47), 0.90); c = mix(iron * (1.15 - 0.30 * panel), room, open * step(-hw * 0.55, q.x)); e = vec3(1.0, 0.62, 0.28) * open * step(-hw * 0.55, q.x) * lit * mix(0.25, 1.5, dusk); }
				else { vec2 g = vec2(q.x + 0.5, q.y) / 0.115; vec2 t = abs(fract(g) - 0.5); float bars = who < 0.5 ? step(0.38, max(t.x, t.y)) : step(abs(t.x - t.y), 0.10); c = mix(room, vec3(0.70, 0.66, 0.55), bars); e = vec3(1.0, 0.62, 0.28) * (1.0 - bars) * lit * mix(0.30, 1.8, dusk) * (0.6 + 0.6 * fine.r); }
			} else if (trim < 0.5 && bay > 0.95 && hash(vec2(id, 9.0)) < 0.45) {      // what they sell, painted beside the door: fish, a comb, a bottle, a slice
				vec2 o = vec2(abs(q.x) - (hw + 0.05 + (bay * 0.5 - hw - 0.05) * 0.5), q.y - 0.68) / 0.13; float w_ = floor(hash(vec2(id, 10.0)) * 4.0); float m = 0.0; vec3 ink = vec3(0.060, 0.160, 0.260);
				if (w_ < 1.0) { m = max(step(length(o * vec2(1.0, 1.8)), 0.75), step(abs(o.y), (o.x - 0.55) * 1.2) * step(o.x, 1.1)); } else if (w_ < 2.0) { m = step(max(abs(o.x), abs(o.y - 0.45)), 0.75) * step(-0.30, o.y - 0.45 + 0.2) + step(abs(fract(o.x * 3.0) - 0.5), 0.25) * step(abs(o.x), 0.75) * step(abs(o.y + 0.2), 0.55); ink = vec3(0.080, 0.050, 0.040); } else if (w_ < 3.0) { m = step(abs(o.x), o.y < 0.3 ? 0.36 : 0.15) * step(abs(o.y), 1.0); ink = vec3(0.060, 0.240, 0.100); } else { m = step(abs(o.x), (0.9 - o.y) * 0.42) * step(-0.7, o.y) * step(o.y, 0.9); ink = o.y < -0.45 ? vec3(0.40, 0.20, 0.06) : vec3(0.52, 0.12, 0.05); }
				c = mix(c, ink, clamp(m, 0.0, 1.0) * 0.85);
			}
		}
		ao = 0.74 + 0.26 * smoothstep(0.0, 0.9, u.y); rough = 0.90;
	} else if (kind == 15) {      // concrete from the sixties: screens against the sun in every storey, shops below
		float bays = max(1.0, floor(f.z / 1.15)); float bay = f.z / bays; float b = floor(u.x / bay); float lv = floor(u.y / 1.3); vec2 q = vec2((u.x / bay - b - 0.5) * bay, u.y - lv * 1.3); float id = hash(vec2(b + f.y * 17.0, lv + f.y * 31.0)); float sty = floor(hash(vec2(f.y, 8.0)) * 3.0);
		vec3 wall = c * (0.80 + 0.34 * nz.r); wall *= 1.0 - 0.32 * smoothstep(0.50, 0.72, texture(noise_tex, vec2(u.x * 0.9 + f.y * 3.0, u.y * 0.10)).g) * step(0.3, u.y); c = wall; float grey = step(abs(q.y - 1.24), 0.055); c = mix(c, vec3(0.44, 0.41, 0.35) * (0.8 + 0.4 * fine.r), grey);
		float lit = step(hash(vec2(id, 5.0)), mix(0.10, 0.72, dusk)); vec3 lamp = vec3(1.0, 0.62, 0.28);
		if (f.w > 0.9 && f.z > 0.9) {
			if (lv < 0.5) {
				float hw = min(0.42, bay * 0.39); float hole = step(abs(q.x), hw) * step(q.y, 0.88); c = mix(c, vec3(0.260, 0.120, 0.060), smoothstep(0.30, 0.0, u.y) * 0.5);
				if (hole > 0.5) { float open = step(0.45, id); float row = q.y * 5.0; vec2 cell = vec2(floor(q.x * 15.0), floor(row)); vec3 g = 0.5 + 0.5 * cos(6.2832 * (hash(cell + id * 9.0) + vec3(0.0, 0.36, 0.70))); float item = step(abs(fract(q.x * 15.0) - 0.5), 0.38) * step(fract(row), 0.70); vec3 shut = (id < 0.2 ? vec3(0.05, 0.18, 0.28) : vec3(0.07, 0.20, 0.12)) * (0.75 + 0.45 * step(0.5, fract(q.y * 14.0)));
					c = mix(shut, mix(vec3(0.050, 0.035, 0.028), g * vec3(0.36, 0.28, 0.18), item), open); e = lamp * open * (0.10 + 0.5 * q.y) * mix(0.5, 1.5, dusk) * mix(vec3(1.0), 0.25 + g, item); if (q.y < 0.28 && open > 0.5) { c = vec3(0.24, 0.13, 0.07); e = vec3(0.0); } }
			} else if (sty < 0.5) {   // boxes of concrete, one for each pane
				vec2 g = vec2(q.x / 0.24 + 0.5, (q.y - 0.12) / 0.265); vec2 t = fract(g); float in_ = step(abs(q.x), bay * 0.5 - 0.07) * step(0.12, q.y) * step(q.y, 1.18); float rib = 1.0 - step(0.13, t.x) * step(t.x, 0.87) * step(0.13, t.y) * step(t.y, 0.87); vec3 deep_ = mix(vec3(0.050, 0.062, 0.066), paint * 0.42, step(0.62, t.y)); c = mix(c, mix(deep_, vec3(0.62, 0.58, 0.48) * (0.85 + 0.3 * fine.r), rib), in_); e = lamp * in_ * (1.0 - rib) * lit * mix(0.20, 1.5, dusk);
			} else if (sty < 1.5) {   // upright fins, glass slats between them
				float in_ = step(abs(q.x), bay * 0.5 - 0.06) * step(0.32, q.y) * step(q.y, 1.12); float fin = step(0.32, abs(fract(q.x / 0.20) - 0.5) * 2.0 - 0.36); float slat = 0.7 + 0.5 * step(0.4, fract(q.y / 0.075)); vec3 glass = vec3(0.100, 0.135, 0.130) * slat; c = mix(c, mix(glass, vec3(0.62, 0.58, 0.48), fin), in_); e = lamp * in_ * (1.0 - fin) * lit * mix(0.22, 1.5, dusk) * slat;
			} else {                  // a loggia: a parapet in another colour, the door behind it, and shade
				float in_ = step(abs(q.x), bay * 0.5 - 0.07) * step(0.06, q.y) * step(q.y, 1.14); float low = step(q.y, 0.42); vec3 pa = hash(vec2(f.y, 6.0)) < 0.5 ? vec3(0.42, 0.20, 0.06) : vec3(0.06, 0.24, 0.28); vec2 h = fract(vec2(q.x, q.y) / 0.14) - 0.5; float holes = step(length(h), 0.30); vec3 back = mix(paint * 0.36, vec3(0.045, 0.040, 0.036), step(abs(q.x + 0.12), 0.15) * step(q.y, 0.98)); c = mix(c, mix(back, mix(pa, vec3(0.05), holes * 0.8), low), in_); e = lamp * in_ * (1.0 - low) * lit * step(abs(q.x + 0.12), 0.15) * step(q.y, 0.98) * mix(0.22, 1.6, dusk);
			}
		}
		ao = 0.72 + 0.28 * smoothstep(0.0, 1.0, u.y); rough = 0.90;
	}
#endif
	if (kind == 3 || kind == 4 || kind == 9) { c = deep(c); }
	vec2 uv = base / vec2(160.0, 100.0); float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0); float fog = use_fog ? mix(0.55, texture(fog_tex, uv).r, inside) : 1.0;
	float open_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y; c *= 1.0 - 0.26 * rained * smoothstep(-0.2, 0.7, open_); rough = mix(rough, 0.28, rained * 0.7 * smoothstep(0.1, 0.8, open_));
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0)) * 0.86 * mix(vec3(0.34, 0.38, 0.50), vec3(1.0), fog) * mix(vec3(1.0), vec3(0.62, 0.65, 0.76), use_fog ? dusk : 0.0);
	float lamp = texture(lamp_tex, wp.xz / vec2(160.0, 100.0)).r * smoothstep(5.0, 0.8, wp.y) * smoothstep(0.25, 0.85, dusk); e += ALBEDO * vec3(1.0, 0.56, 0.22) * lamp * 3.2;
	EMISSION = e * mix(0.5, 1.0, fog); NORMAL = normalize(n + add * 0.5); ROUGHNESS = rough; METALLIC = metal; AO = ao; AO_LIGHT_AFFECT = 0.4; SPECULAR = 0.35;
	OUT_ALBEDO OUT_EMISSION
}
