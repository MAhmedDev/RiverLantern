// Things in the air that stay where they are while the camera moves. Nothing is moved by the processor: each knows its number and works out from
// the time where it is.
uniform float amount = 1.0;       // how many of them are there, 0 to 1
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
// Where number `id` is born, somewhere in a box around `focus` (x, height from -1 to 1, z), and how far its life has got (w).
vec4 drift(float id, float life, float time, vec2 box, vec2 focus) {
	float beat = time / life * (0.9 + 0.2 * hash(id + 0.7)) + hash(id + 0.3); float turn = floor(beat);
	vec2 at = vec2(hash(id + turn * 0.37), hash(id * 1.7 + turn * 0.91)) * box; vec2 low = focus - box * 0.5;
	return vec4(low + mod(at - low, box), hash(id + turn * 0.53) * 2.0 - 1.0, fract(beat)).xzyw;
}
