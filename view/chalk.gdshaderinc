// Chalk on paving: what a warning on the ground is drawn with. Lengths are in metres. Needs noise_tex.
// Grain: how much chalk has stuck here. Two sizes of speckle, so that a line has worn spots as well as crumbs.
float grain(vec2 m) { return smoothstep(0.36, 0.56, texture(noise_tex, m * vec2(0.95, 0.80)).b * 0.60 + texture(noise_tex, m * 0.27 + 0.37).g * 0.42); }
// The hand shakes a little: how far a line strays from where it should be.
float stray(vec2 m) { return (texture(noise_tex, m * 0.055).r - 0.5) * 0.16; }
// A stroke `w` wide, `d` metres from its middle.
float stroke(float d, float w, float px) { float soft = max(px, 0.012); return 1.0 - smoothstep(w * 0.5 - soft * 0.5, w * 0.5 + soft, abs(d)); }
// Strokes side by side, as somebody fills in a shape in a hurry: some pressed harder than others.
float hatch(vec2 m, float gap, float w) {
	float x = (m.x * 0.80 - m.y * 0.60) + stray(m * 1.7) * 0.9; float px = fwidth(x); float n = floor(x / gap + 0.5); float press = 0.55 + 0.45 * fract(sin(n * 12.9898) * 43758.5453);
	return stroke(x - n * gap, w * (0.7 + 0.5 * press), px) * press;
}
