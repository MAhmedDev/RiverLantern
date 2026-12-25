shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Lily pads in the mire. They lie flat on the water and slide apart when someone wades through.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float clock = 0.0;
uniform float dusk = 0.0;
uniform vec4 walkers[10];
varying vec3 tint; varying float bloom; varying float fog;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 p = o.xz + vec2(sin(clock * 0.31 + INSTANCE_CUSTOM.x * 30.0), cos(clock * 0.27 + INSTANCE_CUSTOM.x * 17.0)) * 0.07;
	float dip = 0.0; for (int i = 0; i < 10; i++) { vec2 d = p - walkers[i].xy; float l = length(d); float k = smoothstep(1.7, 0.3, l) * walkers[i].z; p += d / max(l, 0.05) * k * 0.75; dip += k; }
	tint = COLOR.rgb; bloom = INSTANCE_CUSTOM.y; fog = textureLod(fog_tex, o.xz / vec2(160.0, 100.0), 0.0).r;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(p.x - o.x, -0.05 * min(dip, 1.0) + 0.006 * sin(clock * 1.3 + INSTANCE_CUSTOM.x * 40.0), p.y - o.z);
}
void fragment() {
	float r = length(UV); float a = atan(UV.y, UV.x); float vein = smoothstep(0.93, 1.0, abs(cos(a * 7.0))) * smoothstep(0.1, 0.4, r); float n = texture(noise_tex, UV * 0.4 + tint.xy).g;
	vec3 c = tint * (0.70 + 0.45 * n) * mix(1.0, 1.35, vein * 0.6) * mix(1.0, 1.25, smoothstep(0.86, 0.98, r));
	if (bloom > 0.5) { float pet = 0.42 + 0.13 * cos(a * 8.0); float pet2 = 0.24 + 0.08 * cos(a * 8.0 + 3.14); vec3 pink = mix(vec3(0.72, 0.22, 0.36), vec3(0.85, 0.52, 0.60), smoothstep(0.1, 0.5, r)); c = mix(c, pink * (0.75 + 0.5 * n), smoothstep(pet, pet - 0.04, r)); c = mix(c, vec3(0.92, 0.72, 0.70), smoothstep(pet2, pet2 - 0.04, r)); c = mix(c, vec3(0.95, 0.70, 0.22), smoothstep(0.10, 0.07, r)); }
	ALBEDO = c * 0.72 * mix(vec3(0.20, 0.24, 0.36), vec3(1.0), fog) * mix(1.0, 0.72, dusk); ROUGHNESS = 0.55; SPECULAR = 0.35;
}
