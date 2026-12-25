shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://view/screen.gdshaderinc"
// Leaves, ferns, grass and reeds. Vertex colour alpha says how far a point may sway; heroes push plants aside.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool blades = false;
uniform float wind = 0.16;
uniform float glow_through = 0.30;
uniform vec4 walkers[10];
uniform bool use_fog = true;
uniform float dusk = 0.0;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
varying vec3 base;
varying vec3 tint;
varying float tip;
varying flat float card;
varying float veil;      // how much this leaf stands between the camera and a hero
void vertex() {
	base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tip = COLOR.a; tint = COLOR.rgb;
	float gust = textureLod(noise_tex, w.xz / 46.0 + vec2(TIME * 0.045, TIME * 0.018), 0.0).r;
	float flut = sin(TIME * 3.1 + w.x * 2.3 + w.z * 1.9 + w.y) * 0.25;
	vec3 push = vec3(1.0, -0.15, 0.35) * (gust * 1.7 - 0.45 + flut * 0.45) * wind * tip;
	if (blades) {
		for (int i = 0; i < 10; i++) {
			vec2 d = base.xz - walkers[i].xy; float l = length(d);
			float k = smoothstep(1.15, 0.2, l) * walkers[i].z * tip;
			push += vec3(d.x / max(l, 0.05) * 0.5, -0.32, d.y / max(l, 0.05) * 0.5) * k;
		}
	}
	card = UV2.x;
	veil = 0.0;
	if (!blades) {
		for (int i = 0; i < 10; i++) {
			if (walkers[i].z < 0.5) { continue; }
			vec3 h = vec3(walkers[i].x, 0.9, walkers[i].y); vec3 ray = normalize(CAMERA_POSITION_WORLD - h); vec3 d = w - h; float along = dot(d, ray);
			veil = max(veil, smoothstep(0.8, 2.0, along) * smoothstep(3.6, 1.7, length(d - ray * along)));
		}
	}
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push);
}
void fragment() {
	vec3 c = tint;
	if (!blades) {
		// Small copies of the picture blur leaf and gap together, so a fixed cut-off turns far sprays into solid paddles. Read a little
		// sharper (much sharper shimmers when the camera moves: tools/stroll.sh measures it),
		// and raise the cut-off with distance by what keeps the same share of the card covered (measured per cell).
		vec2 du = dFdx(UV) * vec2(1536.0, 512.0); vec2 dv = dFdy(UV) * vec2(1536.0, 512.0); float lod = clamp(0.5 * log2(max(max(dot(du, du), dot(dv, dv)), 1.0)) - 0.3, 0.0, 5.0);
		vec4 t = textureLod(atlas, UV, lod); t.rgb = IN(t.rgb); float cell = floor(UV.x * 3.0);
		ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42 + min(lod, 4.0) * (cell < 0.5 ? 0.036 : (cell < 1.5 ? 0.024 : 0.046));
		c *= t.rgb * 1.25;
	} else { c *= mix(0.42, 1.18, UV.y); }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (!blades) {      // a card seen from its edge is a smear, not a leaf: let it go
		vec3 gn = cross(dFdx(VERTEX), dFdy(VERTEX));
		float face = abs(dot(gn / max(length(gn), 1e-9), VIEW));
		float gr = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (face < 0.20 + 0.22 * gr) { discard; }
	}
	if (veil * 0.93 > card) { discard; }      // whole sprays drop away one by one, so no dot pattern; shadows are untouched
	vec2 uv = base.xz / vec2(160.0, 100.0);
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float fog = use_fog ? mix(0.35, texture(fog_tex, uv).r, inside) : 1.0;
	vec3 shade = mix(vec3(0.20, 0.24, 0.36), vec3(1.0), fog) * mix(vec3(1.0), vec3(0.62, 0.64, 0.68), dusk);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 1.12) * 0.74;
	ALBEDO = max(c, vec3(0.0)) * shade;
	BACKLIGHT = c * shade * glow_through;
	ROUGHNESS = 0.72; SPECULAR = 0.25;
	OUT_ALBEDO
}
