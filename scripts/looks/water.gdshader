shader_type spatial;
render_mode cull_disabled;
// Soy suvi: oqim bo'ylab siljiydigan to'lqincha, chetida och hoshiya, qishda muz.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep_col : source_color;
uniform vec3 shallow_col : source_color;
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);
uniform float snow = 0.0;
uniform float flow = 0.25;

void fragment() {
	vec2 p = vec2(UV.x * 0.22, UV.y * 0.09 - TIME * flow * 0.09);
	vec4 a = texture(noise_tex, p);
	vec4 b = texture(noise_tex, p * 2.3 + vec2(0.37, -TIME * flow * 0.11));
	float side = abs(UV.x);
	float ripple = a.b * 0.6 + b.b * 0.4;
	vec3 c = mix(deep_col, shallow_col, smoothstep(0.35, 1.0, side) * 0.8 + (ripple - 0.5) * 0.5);
	c = mix(c, vec3(0.75), smoothstep(0.66, 0.78, ripple) * 0.18);
	float ice = smoothstep(0.55, 0.85, snow);
	ALBEDO = mix(c, snow_col * (0.75 + 0.25 * a.g), ice * 0.9);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a.g - 0.5) * 0.5, 0.0, (b.g - 0.5) * 0.5, 0.0)).xyz * (1.0 - ice));
	ROUGHNESS = mix(0.12, 0.8, ice);
	SPECULAR = 0.5;
	ALPHA = mix(0.88, 1.0, ice);
}
