shader_type spatial;
render_mode specular_disabled;
// Yer: vertex rang + fasl tinti, ustiga yer xaritasi (yo'l, maydon toshi, o'rmon tagi) va qor.
// Uch marta tekstura o'qiladi: o'rnatilgan videokartada ham arzon.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_tex : filter_linear_mipmap, repeat_disable;
uniform float ground_size = 256.0;
uniform vec3 dirt_col : source_color;
uniform vec3 cobble_col : source_color;
uniform vec3 litter_col : source_color;
uniform vec3 sand_col : source_color;
uniform vec3 season_col : source_color = vec3(0.3, 0.4, 0.2);
uniform float season_k = 0.0;
uniform float snow = 0.0;
uniform float wet_mul = 1.0;   // ho'l yer qorayadi (sRGB da)
uniform vec3 snow_col : source_color = vec3(0.9, 0.93, 0.95);

varying vec4 v_col;
varying vec2 v_xz;

vec3 srgb_to_lin(vec3 c) {
	c = max(c, vec3(0.0));                        // qirrada manfiy chiqsa pow() buzilib, oq porlash berardi
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	v_col = COLOR;
	v_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 big = texture(noise_tex, v_xz * 0.017);
	vec4 mid = texture(noise_tex, v_xz * 0.11 + big.rg * 0.12);
	vec4 fine = texture(noise_tex, v_xz * 0.55);
	vec2 guv = v_xz / ground_size + 0.5;
	vec4 g = texture(ground_tex, guv);
	g *= step(max(abs(guv.x - 0.5), abs(guv.y - 0.5)), 0.499);     // xaritadan tashqarida yo'l yo'q

	// o't: fasl rangi, quruq va yashil dog'lar, mayda tup soyalari
	vec3 base = srgb_to_lin(v_col.rgb);
	float vr = clamp(dot(base, vec3(0.2126, 0.7152, 0.0722)) / 0.09, 0.45, 1.6);
	vec3 c = mix(base, season_col * (0.4 + 0.6 * vr), season_k);
	c *= 0.42 + 0.55 * mid.g + 0.62 * fine.b;
	c = mix(c, c * vec3(1.35, 1.12, 0.72), smoothstep(0.5, 0.72, big.r) * 0.6);
	c = mix(c, c * vec3(0.66, 0.82, 0.6), smoothstep(0.55, 0.7, mid.r) * 0.55);

	// o'rmon tagi: ignabarg va xazon
	float lit = smoothstep(0.25, 0.75, g.b + (mid.g - 0.5) * 0.7);
	c = mix(c, litter_col * (0.55 + 0.9 * fine.b), lit * 0.8);

	// yo'l: cheti shovqin bilan yeyilgan, ichida mayda tosh va iz
	float edge = g.r + (mid.b - 0.5) * 0.75 + (fine.g - 0.5) * 0.5 + (big.g - 0.5) * 0.4;
	float dirt = smoothstep(0.28, 0.62, edge) * step(0.02, g.r);
	vec3 dc = dirt_col * (0.38 + 0.5 * mid.g + 0.62 * fine.b) * mix(1.12, 0.78, smoothstep(0.75, 1.0, g.r));
	dc = mix(dc, dirt_col * 1.75, smoothstep(0.72, 0.85, fine.a) * 0.35);
	c = mix(c, dc, dirt * 0.95);

	// maydondagi yotqizilgan tosh
	float cob = smoothstep(0.35, 0.6, g.g + (mid.g - 0.5) * 0.5);
	c = mix(c, cobble_col * mix(0.42, 1.0 + 0.3 * mid.b, smoothstep(0.06, 0.3, fine.a)), cob * 0.9);

	// soy bo'yi: qum va shag'al
	float sand = smoothstep(0.3, 0.7, v_col.a + (mid.b - 0.5) * 1.3 - 0.12);
	c = mix(c, sand_col * (0.55 + 0.6 * fine.b + 0.25 * fine.a), sand);

	c *= pow(wet_mul, 2.2);
	float cov = clamp((snow * 1.35 - big.g * 0.5 - mid.r * 0.35 - dirt * 0.18) * 5.0, 0.0, 1.0);
	ALBEDO = mix(c, snow_col * (0.9 + 0.12 * mid.g), cov);
	// mayda notekislik: quyosh yonidan tushganda yer tekis plastmassaga o'xshamaydi
	vec3 bump = vec3(fine.g - 0.5 + (mid.g - 0.5) * 0.7, 0.0, fine.b - 0.5 + (mid.r - 0.5) * 0.7);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump * 0.55 * (1.0 - cov * 0.7), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
