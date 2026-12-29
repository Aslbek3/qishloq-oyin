shader_type spatial;
// Daraxt bargi: bargli daraxtda barglar har bir daraxt uchun turli vaqtda kichrayib to'kiladi
// (leaf_amount), ignabargli daraxtda yuqoridan qor qatlami (snow).

uniform float leaf_amount = 1.0;
uniform float is_round = 0.0;
uniform float snow = 0.0;
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);

varying vec3 v_col;
varying float v_snow_w;

vec3 srgb_to_lin(vec3 c) {
	c = max(c, vec3(0.0));                        // qirrada manfiy chiqsa pow() buzilib, oq porlash berardi
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	if (is_round > 0.5) {
		float th = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453) * 0.6;
		float k = smoothstep(th, th + 0.4, leaf_amount);
		vec3 ctr = vec3(0.0, 2.6, 0.0);
		VERTEX = ctr + (VERTEX - ctr) * k;
	}
	v_col = COLOR.rgb;
	v_snow_w = smoothstep(0.05, 0.4, NORMAL.y) * (0.65 + 0.35 * smoothstep(1.0, 3.5, VERTEX.y));
}

void fragment() {
	vec3 base = srgb_to_lin(v_col);
	float cov = clamp(snow * v_snow_w * 1.25, 0.0, 1.0);
	ALBEDO = mix(base, snow_col, cov);
	ROUGHNESS = 1.0;
}
