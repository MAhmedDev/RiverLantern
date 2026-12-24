shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Far mountains in the title scene: one flat silhouette per range, fading into mist at its foot.
uniform vec3 top : source_color = vec3(0.3, 0.2, 0.35);
uniform vec3 mist : source_color = vec3(0.9, 0.5, 0.35);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 5.0 + TIME * 0.004, UV.y * 0.7)).r;
	float m = smoothstep(0.95, 0.10, UV.y + (n - 0.5) * 0.35);
	ALBEDO = mix(top * (0.9 + 0.2 * n), mist, m);
}
