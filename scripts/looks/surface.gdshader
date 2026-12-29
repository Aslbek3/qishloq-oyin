shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Bino sirtlari: vertex rang = asosiy rang, alpha = sirt turi (Surfaces.Kind / 16).
// Naqsh bino ichki koordinatasidan chiziladi, shuning uchun bino burilsa ham joyida turadi.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float snow = 0.0;
uniform float wet_mul = 1.0;
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);

varying vec3 v_pos;
varying vec3 v_nrm;
varying vec4 v_col;
varying flat int v_kind;
varying float v_up;

vec3 srgb_to_lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

// Qatorma-qator bo'laklar: xy = bo'lak ichidagi joy (0..1), z = shu bo'lakning tasodifiy soni
vec3 cells(vec2 p, vec2 size) {
	float row = floor(p.y / size.y);
	float shift = fract(sin(row * 12.7) * 437.5);
	vec2 q = vec2(p.x / size.x + shift, p.y / size.y);
	float id = fract(sin(dot(vec2(floor(q.x), row), vec2(127.1, 311.7))) * 43758.5453);
	return vec3(fract(q), id);
}

void vertex() {
	v_pos = VERTEX;
	v_nrm = NORMAL;
	v_col = COLOR;
	v_kind = int(COLOR.a * 16.0 + 0.5);
	v_up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 base = srgb_to_lin(v_col.rgb);
	vec3 n = normalize(v_nrm);
	vec3 an = abs(n);
	// devor bo'ylab (u) va tik (v) koordinata; tomda v qiyalik bo'ylab
	vec2 uv = vec2(an.x > an.z ? v_pos.z : v_pos.x, v_pos.y);
	if (an.y > 0.9) {
		uv = v_pos.xz;
	} else {
		uv.y = v_pos.y / max(sqrt(1.0 - n.y * n.y), 0.3);
	}
	vec4 big = texture(noise_tex, uv * 0.13 + v_pos.z * 0.03);
	float near = 1.0 - smoothstep(35.0, 90.0, -VERTEX.z);      // uzoqda mayda chiziqlar miltillamasin
	vec3 c = base * (0.78 + 0.44 * big.g);

	if (v_kind == 1 || v_kind == 2) {          // taxta (tik) yoki xoda (yotiq)
		vec2 p = v_kind == 1 ? uv.yx : uv;
		float w = v_kind == 1 ? 0.24 : 0.34;
		vec3 q = cells(p, vec2(3.1, w));
		float grain = texture(noise_tex, vec2(p.x * 0.12, p.y * 2.4) + q.z).b;
		float gap = smoothstep(0.0, 0.13, q.y) * smoothstep(1.0, 0.87, q.y);
		c = base * (0.72 + 0.45 * q.z) * mix(1.0, 0.7 + 0.6 * grain, near) * mix(0.42, 1.0, gap);
		if (v_kind == 2) c *= 0.72 + 0.5 * sin(q.y * 3.14159);
	} else if (v_kind == 3) {                  // tosh terilgan devor
		vec2 p = uv + (big.rg - 0.5) * 0.5;
		vec3 q = cells(p, vec2(0.62, 0.33));
		float e = min(min(q.x, 1.0 - q.x) * 0.62, min(q.y, 1.0 - q.y) * 0.33);
		float joint = smoothstep(0.012, 0.05, e);
		vec3 stone = base * (0.66 + 0.62 * q.z) * mix(vec3(1.07, 1.0, 0.9), vec3(0.94, 1.0, 1.05), fract(q.z * 7.3));
		c = mix(base * 0.5, stone * (0.8 + 0.4 * texture(noise_tex, uv * 0.9).b), joint);
	} else if (v_kind == 4) {                  // loy suvoq: dog'lar va yoriqlar
		vec4 m = texture(noise_tex, uv * 0.42);
		c = base * (0.74 + 0.5 * m.g) * mix(1.0, 0.86 + 0.28 * m.b, near);
		c = mix(c, base * vec3(0.55, 0.47, 0.38), smoothstep(0.62, 0.75, big.r) * 0.55);
	} else if (v_kind == 5) {                  // somon tom
		float straw = texture(noise_tex, vec2(uv.x * 1.9, uv.y * 0.16)).b;
		float strand = texture(noise_tex, vec2(uv.x * 5.0, uv.y * 0.3)).b;
		float layer = fract(uv.y / 0.95 + straw * 0.35);
		c = base * (0.3 + 0.85 * straw + 0.5 * mix(0.5, strand, near)) * (0.84 + 0.2 * layer) * (0.78 + 0.4 * big.r);
		c = mix(c, vec3(0.055, 0.075, 0.025), smoothstep(0.58, 0.8, big.r) * 0.35);      // mox
	} else if (v_kind == 6) {                  // yog'och cherepitsa
		vec3 q = cells(uv, vec2(0.3, 0.36));
		float edge = smoothstep(0.0, 0.16, q.y) * smoothstep(0.0, 0.08, q.x) * smoothstep(1.0, 0.92, q.x);
		c = base * (0.62 + 0.62 * q.z) * mix(0.75, mix(0.38, 1.05, edge), 0.4 + 0.6 * near) * (0.75 + 0.5 * big.r);
	} else if (v_kind == 7) {                  // chim, o't
		c = base * (0.55 + 0.9 * texture(noise_tex, uv * 0.35).b);
	}
	// yerga yaqin joy qorayadi va loy sachragan bo'ladi: bino yerda turgandek ko'rinadi
	if (v_kind != 5 && v_kind != 6) {
		float low = 1.0 - smoothstep(0.0, 0.9, v_pos.y + big.g * 0.4);
		c = mix(c, vec3(0.06, 0.045, 0.03), low * 0.45);
	}
	if (!FRONT_FACING || n.y < -0.3) c *= 0.45;           // tom osti soyada

	c *= pow(wet_mul, 2.2);
	float up = smoothstep(0.3, 0.6, v_up);
	// qishda polizdagi ko'k qurib, qor ostida qoladi
	float green = v_kind == 0 ? smoothstep(1.05, 1.3, base.g / max(max(base.r, base.b), 0.001)) * smoothstep(0.05, 0.5, snow) : 0.0;
	c = mix(c, vec3(0.13, 0.09, 0.05), green);
	up = max(up, green * 0.75);
	float cov = clamp((snow * 1.5 - big.g * 0.55) * 4.0, 0.0, 1.0) * up;
	ALBEDO = mix(c, snow_col, cov * 0.95);
	ROUGHNESS = 1.0;
}
