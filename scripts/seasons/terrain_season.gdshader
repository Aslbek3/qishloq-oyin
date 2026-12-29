shader_type spatial;
render_mode cull_disabled;
// Yer: vertex rang + fasl tinti + qor. Faqat uniformlar o'zgaradi (arzon).

uniform vec3 season_col : source_color = vec3(0.3, 0.4, 0.2);
uniform float season_k = 0.0;
uniform float snow = 0.0;
uniform float wet_mul = 1.0;   // ho'l yer qorayadi (sRGB da, yo'l bilan bir xil)
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);

varying vec3 v_col;
varying vec3 v_wpos;

vec3 srgb_to_lin(vec3 c) {
	c = max(c, vec3(0.0));                        // qirrada manfiy chiqsa pow() buzilib, oq porlash berardi
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_col = COLOR.rgb;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = srgb_to_lin(v_col);
	float lum = dot(base, vec3(0.2126, 0.7152, 0.0722));
	float vr = clamp(pow(lum / 0.09, 0.7), 0.45, 1.6);
	vec3 c = mix(base, season_col * vr, season_k) * pow(wet_mul, 2.2);
	float n = vnoise(v_wpos.xz * 0.09) * 0.6 + vnoise(v_wpos.xz * 0.37) * 0.4;
	float cov = clamp((snow * 1.35 - n) * 5.0, 0.0, 1.0);
	vec3 sc = snow_col * (0.94 + 0.06 * vr);
	ALBEDO = mix(c, sc, cov);
	ROUGHNESS = 1.0;
}
