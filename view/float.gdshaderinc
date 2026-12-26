// How things ride the channel. Shared by the lamp-fishing boats and their light on the water.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float clock = 0.0;
uniform float dusk = 0.0;
uniform vec4 walkers[10];
uniform vec4 taxis[4];        // the water taxis: everything small makes way for them
#ifdef TOWN_IQUITOS
const float FIRST = 2.0;
// How far each arm of the river lies from the middle of the map
float arm(float y) { return 20.0 * smoothstep(21.0, 46.0, y) * smoothstep(72.0, 53.0, y) + 5.0 * exp(-pow((y - 29.0) / 5.0, 2.0)) + 3.0 * exp(-pow((y - 66.0) / 3.5, 2.0)); }
#elif defined(TOWN_KINSHASA)
const float FIRST = 3.0;      // here the river runs from west to east
// The middle of the river at a distance d from the middle of the map
float stream(float d) { return 32.0 + smoothstep(4.0, 18.0, d) - smoothstep(20.0, 38.0, d) - 4.0 * smoothstep(36.0, 57.0, d) - 2.5 * smoothstep(57.0, 72.0, d); }
#else
const float FIRST = 7.2;      // y where the river leaves the aqueduct
#endif
#ifdef TOWN_KINSHASA
const float LAST = 157.0;
#else
const float LAST = 97.0;      // y where it opens into the bay
#endif

// Where a boat floats now (xz), and how much of it shows: it slips under the bridges and fades in and out at the river's ends.
// data: time it was set down (negative = moored in the lake), start, place across, random
vec3 drift(vec3 home, vec4 data) {
	float show = 1.0; vec2 p = home.xz; float sway = clock * 0.35 + data.w * 40.0;
	if (data.x >= 0.0) {
		float len = LAST - FIRST; float along = mod(data.y - FIRST + (clock - data.x) * (0.50 + 0.22 * data.w), len); p.y = FIRST + along;
		float wide = 2.3 + 2.6 * (exp(-pow((p.y - 30.0) / 5.5, 2.0)) + exp(-pow((p.y - 70.0) / 5.5, 2.0)));
		p.x = 80.0 + data.z * wide + sin(p.y * 0.21 + data.w * 6.0) * 0.9 + sin(sway) * 0.15;
#ifdef TOWN_IQUITOS
		float way = data.z < 0.0 ? -1.0 : 1.0; p.x = 80.0 + way * arm(p.y) + (abs(data.z) - 0.5) * 3.4 + sin(sway) * 0.15;
#endif
#ifdef TOWN_KINSHASA
		float mid_ = abs(FIRST + along - 80.0); p = vec2(FIRST + along, stream(mid_) + data.z * 2.6 + sin(sway) * 0.15);
#endif
		show = smoothstep(0.0, 3.0, along) * smoothstep(len, len - 4.0, along);
#ifdef TOWN_KINSHASA
		show *= smoothstep(5.0, 8.0, abs(mid_ - 57.0)) * smoothstep(8.5, 11.5, mid_);      // not under the bridges, nor in the rapids
#else
#ifdef TOWN_IQUITOS
		vec3 spans = vec3(14.0, 50.0, 85.0);
#else
		vec3 spans = vec3(12.0, 50.0, 88.0);
#endif
		for (int i = 0; i < 3; i++) { float y = spans[i]; show *= smoothstep(6.4, 8.2, abs(p.y - y)); }      // not under the bridges, on their steps or where the taxis lie
#endif
		show *= smoothstep(0.0, 1.5, clock - data.x);
	} else { p += vec2(sin(sway * 0.7), cos(sway * 0.5)) * 0.5; }
	for (int i = 0; i < 10; i++) { vec2 d = p - walkers[i].xy; float l = length(d); p += d / max(l, 0.05) * smoothstep(1.5, 0.2, l) * 0.9 * walkers[i].z; }      // people wading through push them aside
#if !defined(TOWN_IQUITOS) && !defined(TOWN_KINSHASA)
	vec2 isle = p - vec2(80.0, 30.0); float far = length(isle); if (far < 7.0) { p = vec2(80.0, 30.0) + vec2(isle.x + (data.z < 0.0 ? -1.0 : 1.0) * 2.0, isle.y) / max(length(vec2(abs(isle.x) + 2.0, isle.y)), 0.1) * mix(6.5, 7.0, far / 7.0); }      // round The Mountain's island
#endif
	for (int i = 0; i < 4; i++) { vec2 d = p - taxis[i].xy; float l = length(d); p +=
#ifdef TOWN_KINSHASA
		vec2(0.0, d.y < 0.0 ? -1.0 : 1.0)
#else
		vec2(d.x < 0.0 ? -1.0 : 1.0, 0.0)
#endif
		* smoothstep(3.6, 1.2, l) * 2.2 * taxis[i].z; }
	return vec3(p, show);
}
float seen_at(vec2 p) { return p.y > 100.0 ? 0.7 : mix(0.35, 1.0, textureLod(fog_tex, p / vec2(160.0, 100.0), 0.0).r); }
