shader_type spatial;
render_mode cull_disabled, diffuse_burley, shadows_disabled;
#include "res://view/screen.gdshaderinc"
#include "res://view/drift.gdshaderinc"
// Bougainvillea petals on the wind, for the browser: the engine's own particles take a graphics card on Windows half a minute to get ready.
varying vec3 tint;
void vertex() {
	float id = float(INSTANCE_ID); vec4 d = drift(id, 9.0, TIME, vec2(48.0, 34.0), MODEL_MATRIX[3].xz); float t = d.w * 9.0; float pace = mix(0.5, 1.3, hash(id + 0.5));
	vec3 at = vec3(d.x, MODEL_MATRIX[3].y + d.y - 0.42 * pace * t - 0.11 * t * t, d.z) + vec3(0.85, 0.0, 0.25) * pace * (t - 4.5) + vec3(sin(t * 1.3 + id), 0.35 * sin(t * 2.1 + id * 2.0), cos(t * 1.1 + id * 3.0)) * 0.55;
	float a = (hash(id + 0.21) - 0.5) * 6.28 + t * (hash(id + 0.43) - 0.5) * 5.6; float b = sin(t * 2.3 + id) * 0.8;
	vec3 side = vec3(cos(a), 0.0, sin(a)); vec3 ahead = vec3(-sin(a) * cos(b), sin(b), cos(a) * cos(b));
	float size = mix(0.6, 1.3, hash(id + 0.77)) * smoothstep(0.0, 0.05, d.w) * smoothstep(1.0, 0.95, d.w) * step(hash(id + 0.11), amount);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (side * VERTEX.x + ahead * VERTEX.y) * size, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(cross(side, ahead), 0.0)).xyz);
	tint = mix(vec3(0.78, 0.10, 0.34), vec3(0.92, 0.36, 0.50), d.w);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float w = 0.62 * pow(max(1.0 - p.x * p.x, 0.0), 0.8) * (1.0 - 0.22 * p.x);
	if (abs(p.y) > w) { discard; }
	float rib = smoothstep(0.10, 0.02, abs(p.y)) * 0.25; vec3 c = tint * (0.85 + 0.35 * abs(p.y) - rib);
	ALBEDO = c; BACKLIGHT = c * 0.5; ROUGHNESS = 0.75;
	OUT_ALBEDO
}
