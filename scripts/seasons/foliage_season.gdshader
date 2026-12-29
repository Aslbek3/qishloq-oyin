shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Daraxt: bargli daraxtda har bir barg bo'lagi o'z markaziga kichrayib to'kiladi (leaf_amount), tana va shoxlar qoladi;
// ignabargli daraxtda yuqoridan qor qatlami. Vertex alpha: 1 = barg, 0 = tana.

uniform float leaf_amount = 1.0;
uniform float is_round = 0.0;
uniform float snow = 0.0;
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);
uniform vec3 bark_col : source_color = vec3(0.1, 0.07, 0.05);

varying vec3 v_col;
varying float v_snow_w;

vec3 srgb_to_lin(vec3 c) {
	c = max(c, vec3(0.0));                        // qirrada manfiy chiqsa pow() buzilib, oq porlash berardi
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	float leaf = COLOR.a;
	vec3 center = vec3(UV, UV2.x);
	vec3 o = MODEL_MATRIX[3].xyz;
	if (is_round > 0.5 && leaf > 0.5) {
		float th = fract(sin(dot(center.xy + o.xz, vec2(12.9898, 78.233))) * 43758.5453) * 0.6;
		VERTEX = center + (VERTEX - center) * smoothstep(th, th + 0.4, leaf_amount);
	}
	float sway = smoothstep(0.8, 4.0, VERTEX.y) * 0.05;
	VERTEX.xz += sway * vec2(sin(TIME * 1.1 + o.x * 0.2 + VERTEX.y), cos(TIME * 0.9 + o.z * 0.2 + VERTEX.x));
	v_col = mix(bark_col, srgb_to_lin(COLOR.rgb), step(0.5, leaf));
	v_snow_w = smoothstep(0.15, 0.6, NORMAL.y) * mix(0.35, smoothstep(0.55, 1.0, COLOR.g / max(COLOR.g, 0.35)), leaf);
}

void fragment() {
	// orqa yuzada ham tashqariga qaragan normal: barg to'plami yumshoq yoritiladi
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = mix(v_col, snow_col, clamp(snow * v_snow_w * 1.1, 0.0, 0.92));
	ROUGHNESS = 1.0;
}
