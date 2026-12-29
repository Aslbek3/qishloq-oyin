shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// O't tuplari: yer xaritasida "o't yo'q" joyda yo'qoladi, kameradan uzoqda kichrayib so'nadi, shamolda chayqaladi.

uniform sampler2D ground_tex : filter_linear_mipmap, repeat_disable;
uniform float ground_size = 256.0;
uniform float fade_from = 40.0;
uniform float fade_to = 65.0;
uniform vec3 season_col : source_color = vec3(0.3, 0.4, 0.2);
uniform float season_k = 0.0;
uniform float snow = 0.0;
uniform float wet_mul = 1.0;
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);

varying vec3 v_col;

vec3 srgb_to_lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec4 g = textureLod(ground_tex, o.xz / ground_size + 0.5, 0.0);
	float keep = (1.0 - smoothstep(0.25, 0.55, g.a)) * (1.0 - 0.65 * g.b);
	keep *= 1.0 - smoothstep(fade_from, fade_to, distance(o, CAMERA_POSITION_WORLD));
	keep *= 1.0 - 0.6 * snow;
	float tip = VERTEX.y;
	VERTEX *= keep;
	VERTEX.xz += tip * tip * 0.35 * keep * vec2(sin(TIME * 1.6 + o.x * 0.35 + o.z * 0.2), cos(TIME * 1.2 + o.z * 0.3)) * 0.35;
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 base = srgb_to_lin(COLOR.rgb);
	float green = step(COLOR.r, COLOR.g * 1.02);              // gul rangi faslga bo'yalmaydi
	vec3 c = mix(base, season_col * 1.15, season_k * green * 0.85);
	c *= (0.55 + 0.5 * tip) * pow(wet_mul, 2.2);
	v_col = mix(c, snow_col, clamp(snow * 1.2 * tip, 0.0, 0.85));
}

void fragment() {
	ALBEDO = v_col;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
