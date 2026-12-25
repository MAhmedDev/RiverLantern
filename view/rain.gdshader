shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://view/screen.gdshaderinc"
// A shower. One mesh of many small quads: some fall as streaks, the others lie flat where drops land and spread as rings. Nothing here is moved by the
// processor: every quad knows its number, and works out from the time where it is.
global uniform sampler2D ground_tex : filter_linear, repeat_disable;
uniform float amount = 0.0;       // 0 dry, 1 pouring
uniform vec2 focus = vec2(80.0, 50.0);
uniform float dusk = 0.0;
uniform float rings = 0.0;        // 1 for the mesh of rings
const vec2 BOX = vec2(46.0, 40.0);
varying float show;
varying float life;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID); float beat = TIME * mix(1.25, 2.1, rings) * (0.9 + 0.2 * hash(id + 0.7)) + hash(id + 0.3); float turn = floor(beat); life = fract(beat);
	vec2 at = vec2(hash(id + turn * 0.37), hash(id * 1.7 + turn * 0.91)) * BOX; vec2 low = focus - BOX * 0.5; at = low + mod(at - low, BOX);          // stays put in the street while the camera moves
	float h = max(textureLod(ground_tex, (at + vec2(40.0)) / vec2(240.0, 180.0), 0.0).r, -0.16);
	show = step(hash(id + 0.11), amount); vec3 p;
	if (rings > 0.5) { p = vec3(at.x + VERTEX.x * (0.08 + 0.42 * life), h + 0.05, at.y + VERTEX.y * (0.08 + 0.42 * life)); }
	else {
		vec3 fall = normalize(vec3(0.10, -1.0, 0.04)); vec3 top = vec3(at.x, h, at.y) - fall * 13.0 * (1.0 - life); vec3 side = normalize(cross(fall, CAMERA_POSITION_WORLD - top));
		p = top + side * VERTEX.x * 0.034 - fall * (VERTEX.y + 0.5) * 1.25;
	}
	VERTEX = p * show;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	if (show < 0.5) { discard; }
	vec3 c = mix(vec3(0.78, 0.86, 0.95), vec3(0.50, 0.60, 0.86), dusk);
	if (rings > 0.5) { float r = length(UV * 2.0 - 1.0); ALPHA = smoothstep(0.62, 0.80, r) * smoothstep(1.0, 0.86, r) * (1.0 - life) * 0.55; }
	else { ALPHA = 0.42 * sin(UV.y * 3.1416) * smoothstep(0.0, 0.06, life); }
	ALBEDO = c;
	OUT_ALBEDO
}
