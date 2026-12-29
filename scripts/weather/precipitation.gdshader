shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_back, depth_draw_never, shadows_disabled;
// Yomg'ir tomchisi va qor parchasi: joyi vaqtdan hisoblanadi, kamera oldidagi hajmda aylanib turadi.
// INSTANCE_CUSTOM: xyz = hajmdagi boshlang'ich joy (0..1), w = tasodif (tezlik, chayqalish).

uniform float t = 0.0;
uniform vec3 center;
uniform vec3 box = vec3(40.0);
uniform vec3 velocity = vec3(0.0, -10.0, 0.0);
uniform float sway = 0.0;
uniform float near_fade = 4.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float alpha = 0.5;

varying float v_alpha;

void vertex() {
	float rnd = INSTANCE_CUSTOM.w;
	vec3 p = INSTANCE_CUSTOM.xyz * box + velocity * (0.8 + 0.4 * rnd) * t;
	p.xz += sway * vec2(sin(t * 1.3 + rnd * 40.0), cos(t * 1.1 + rnd * 70.0));
	p = mod(p - center + box * 0.5, box) + center - box * 0.5;
	vec3 local = VERTEX;
	local.xz += local.y * velocity.xz / velocity.y;      // tomchi uchish yo'nalishiga qiya
	VERTEX = p + local;
	vec3 edge = abs(p - center) / (box * 0.5);
	v_alpha = alpha * smoothstep(near_fade * 0.4, near_fade, distance(p, CAMERA_POSITION_WORLD))
		* (1.0 - smoothstep(0.8, 1.0, max(edge.x, edge.z)));
}

void fragment() {
	ALBEDO = tint;
	ALPHA = v_alpha;
}
