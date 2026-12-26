shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://view/screen.gdshaderinc"
// Ground markers: warning circles that fill as they arm, burning fields, range rings, sweeping cuts and shock rings.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float fill = 0.0;
uniform float wedge = 6.3;
uniform float edge = 0.05;
uniform float body = 0.18;
uniform float style = 0.0;     // 0 plain ring, 1 warning with marks, 2 living field, 3 sweeping cut, 4 shock ring, 5 burning oven floor, 6 soft light under a shot, 8 a puddle, 9 dizzy stripes, 7 what a hero has up: fill = shield left, body = the next blow is heavier
uniform float life = 1.0;
uniform float radius = 1.0;    // in metres
uniform bool drape = true;     // lie on the ground, up banks and over stones, instead of cutting through them
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
#include "res://view/chalk.gdshaderinc"
void vertex() {
	if (drape) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(textureLod(ground_tex, (w.xz + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, clamp(h, -1.0, 3.5) + 0.09 - w.y, 0.0);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x); float ang = abs(a);
	float cut = (1.0 - smoothstep(0.985, 1.0, r)) * (1.0 - smoothstep(wedge * 0.5 - 0.03, wedge * 0.5, ang));
	float rim = smoothstep(1.0 - edge * 2.2, 1.0 - edge, r) * (1.0 - smoothstep(1.0 - edge * 0.45, 1.0, r));
	float n = texture(noise_tex, p * 0.42 + vec2(TIME * 0.06, -TIME * 0.05)).r; float n2 = texture(noise_tex, p * 0.9 - vec2(TIME * 0.11, TIME * 0.04)).g;
	vec3 c = IN(color.rgb); float al = 0.0;
	if (style < 0.5) { al = clamp(body + rim * 0.85, 0.0, 1.0); c *= 1.0 + rim * 0.6; }
	else if (style < 1.5) {
		// Drawn in chalk: the edge twice round, and hatched from the middle outwards until it is full. Darker underneath, so that it shows on pale stone.
		vec2 m = p * radius; float d = r * radius; float g = grain(m); float reach = radius - 0.09; float px = fwidth(d);
		float line = max(stroke(d - reach + max(stray(m), 0.0), 0.16, px), stroke(d - reach + 0.13 + stray(m.yx + 5.0), 0.05, px) * 0.8);
		float in_ = 1.0 - smoothstep(fill * reach - 0.05, fill * reach + 0.05, d + stray(m) * 0.8); float lines = hatch(m, 0.40, 0.15) * in_ * step(d, reach);
		float front = stroke(d - fill * reach + stray(m), 0.10, px) * step(d, reach); float chalk = max(max(line, front * 0.9), lines * 0.85) * mix(0.30, 1.0, g);
		float under = (0.16 + 0.12 * in_ + 0.30 * smoothstep(0.42, 0.05, abs(d - reach + 0.05))) * step(d, radius);
		vec3 stick = c * (0.86 + 0.24 * g); al = max(chalk * 0.96, under); c = mix(c * 0.20, stick, smoothstep(0.0, 0.5, chalk));
	} else if (style < 2.5) {
		float v = smoothstep(0.42, 0.74, n * 0.6 + n2 * 0.55); al = clamp((body * 0.9 + v * 0.55) * smoothstep(1.0, 0.75, r + (n - 0.5) * 0.25), 0.0, 0.9) * 0.48; c *= 0.75 + v * 1.7;
		vec2 m = p * radius; float d = r * radius; float line = stroke(d - radius + 0.08 + max(stray(m), 0.0), 0.11, fwidth(d)) * mix(0.25, 1.0, grain(m)); al = max(al, line * 0.85); c = mix(c, IN(color.rgb) * 0.95, line);      // its edge in chalk
	} else if (style > 8.5) {       // an okapi without his coat: stripes that run round and inwards, wider towards the edge
		float way = a * 9.0 + r * 11.0 - TIME * 6.0; float g = grain(p * radius); float band = smoothstep(0.02, 0.34, sin(way) + 0.20 * sin(a * 3.0 + r * 21.0) + 0.35 * (n - 0.5));
		float in_ = 1.0 - smoothstep(fill - 0.03, fill, r); c = mix(vec3(0.115, 0.022, 0.012), c * 0.92, band); al = in_ * smoothstep(0.05, 0.30, r) * mix(0.34, 0.66 * mix(0.55, 1.0, g), band) * (1.0 - 0.45 * smoothstep(0.55, 1.0, r));
	} else if (style > 7.5) {       // a puddle: ragged, dark where it lies thick, a strip of sky running over it. `body` makes each one another shape
		vec2 on = vec2(cos(a), sin(a)); float ragged = 0.80 + 0.07 * sin(a * 2.0 + body * 5.0) + 0.05 * sin(a * 3.0 - body * 9.0) + 0.035 * sin(a * 5.0 + body * 3.0); float size = ragged * fill;
		float in_ = smoothstep(size, size - 0.035, r); float lip = in_ * smoothstep(size - 0.13, size - 0.03, r);
		vec2 m = p * radius; float w1 = texture(noise_tex, m * 0.16 + vec2(TIME * 0.035, TIME * 0.02)).r; float w2 = texture(noise_tex, m * 0.34 - vec2(TIME * 0.05, 0.0)).g;
		float sky = smoothstep(0.52, 0.60, w1 * 0.6 + w2 * 0.45 + 0.05 * p.y); float ring = 0.5 + 0.5 * sin(r * radius * 9.0 - TIME * 5.0); ring = pow(ring, 6.0) * (1.0 - smoothstep(0.1, 0.8, r)) * 0.5;
		c = mix(c * vec3(0.10, 0.11, 0.14), c * 0.80 + 0.05, clamp(sky * 0.40 + ring * 0.5 + lip * 0.28, 0.0, 1.0)); al = in_ * (0.60 + 0.12 * lip + 0.12 * sky);
	} else if (style > 6.5) {
		float d = r * radius; float g = mix(0.45, 1.0, grain(p * radius)); float px = fwidth(d);                     // three arcs that get shorter as the shield is used up
		float third = fract((a + TIME * 0.35) / 6.28318 * 3.0 + 0.5); float arcs = stroke(d - radius + 0.36, 0.11, px) * (1.0 - smoothstep(fill * 0.44, fill * 0.44 + 0.012, abs(third - 0.5)));
		float tick = abs(fract((a - TIME * 0.5) / 6.28318 * 10.0) - 0.5) * 2.0; float out_ = (d - radius + 0.27) / 0.25;    // ten thorns pointing outwards
		float thorns = body * step(0.0, out_) * step(out_, 1.0) * (1.0 - smoothstep(0.42 * (1.0 - out_), 0.42 * (1.0 - out_) + 0.10, tick));
		al = max(arcs * g * step(0.01, fill), thorns); c = mix(IN(vec3(0.96, 0.94, 0.86)), c, step(arcs, thorns));
	} else if (style > 5.5) { al = body * pow(1.0 - smoothstep(0.15, 1.0, r), 1.3); c *= 1.15;
	} else if (style > 4.5) {       // an oven floor: coals and tongues of flame, with the side's colour round the rim
		float v = n * 0.62 + n2 * 0.55; float hot = smoothstep(0.36, 0.86, v); float tongue = smoothstep(0.80, 1.0, r + (n2 - 0.5) * 0.34) * (1.0 - smoothstep(0.93, 1.0, r));
		vec3 fire = mix(vec3(0.55, 0.05, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.25, 0.6, v)); fire = mix(fire, vec3(1.0, 0.70, 0.22), smoothstep(0.66, 0.92, v)); c = mix(fire * vec3(1.0, 0.72, 0.60), IN(color.rgb) * 1.5, rim * 0.85);
		al = clamp(0.42 + hot * 0.36 + tongue * 0.30 + rim * 0.8, 0.0, 0.94);
	} else if (style < 3.5) {
		// One swing of a broad brush: bristles along the swing, each with a tail of its own length, a hard front, and the reach drawn round the outside.
		float sweep = mix(-wedge * 0.5, wedge * 0.5, clamp((1.0 - life) * 1.7, 0.0, 1.0)); float lag = sweep - a; float m = r * radius;
		float b1 = texture(noise_tex, vec2(m * 0.21, a * 0.035 + 0.3)).r; float b2 = texture(noise_tex, vec2(m * 0.55 + 0.4, a * 0.05)).g; float b = smoothstep(0.30, 0.70, b1 * 0.55 + b2 * 0.45);
		float tail = wedge * (0.12 + 1.0 * b) * smoothstep(0.16, 0.60, r); float on = smoothstep(0.0, 0.03, lag) * (1.0 - smoothstep(tail * 0.80, tail + 0.02, lag));
		float front = on * (1.0 - smoothstep(0.05, 0.05 + 0.22 * b, lag)); float reach = stroke(m - radius + 0.10, 0.10, fwidth(m)) * smoothstep(0.0, 0.03, lag);
		al = clamp(on * (0.50 + 0.38 * b) + front * 0.4 + reach * 0.85, 0.0, 0.96); c = mix(c * (0.92 + 0.30 * b), c * 0.6 + vec3(0.85, 0.78, 0.62), max(front * 0.75, reach * 0.35));
	} else {
		// A drawn bang: hard on the outside, torn into strokes of different length on the inside. Sampled on a circle, so that it has no seam.
		vec2 on = vec2(cos(a), sin(a)); float t1 = texture(noise_tex, on * 0.85 + 0.2).r; float t2 = texture(noise_tex, on * 1.25 + 0.6).g; float torn = smoothstep(0.28, 0.72, t1 * 0.45 + t2 * 0.55);
		float w = (0.07 + 0.34 * life) * (0.12 + 1.15 * torn); float ring = smoothstep(1.0 - w, 1.0 - w * 0.72, r) * (1.0 - smoothstep(0.985, 1.0, r)); float hot = smoothstep(1.0 - w * 0.45, 1.0 - w * 0.10, r) * ring;
		al = clamp(ring * 0.92 + body * life * life * (1.0 - r) * 1.2, 0.0, 1.0); c = mix(c * 1.12, c * 0.6 + vec3(0.85, 0.78, 0.62), hot * (0.2 + 0.6 * life));
	}
	ALBEDO = c; ALPHA = al * cut * color.a * (style > 2.5 && style < 4.5 ? min(1.0, life * 1.6) : 1.0);
	OUT_ALBEDO
}
