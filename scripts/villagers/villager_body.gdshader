shader_type spatial;
// Odam gavdasi: hamma bo'lak bitta mesh'da, bo'g'imlar shu yerda buriladi (bitta odam = bitta chizish).
// UV2.x = bo'lak raqami (VillagerModel.Part), UV2.y = rang o'rni (VillagerModel.Slot).
// Burchak musbat = oldinga (+Z). Yangi holat qo'shilsa VillagerModel.Work bilan bir xil tartibda bo'lsin.

instance uniform vec4 walk;       // x: qadam fazasi, y: yurish kuchi 0..1, z: ish fazasi, w: ish kuchi 0..1
instance uniform vec4 pose;       // x: ish turi, y: yuk ko'targan 0..1, z: chap qo'lda fonus 0..1, w: bukchayish (radian)
instance uniform vec4 build;      // x: bosh kattaligi, y: asbob ko'rinadimi, z: asbobni ko'tarish turi, w: kasallik 0..1
instance uniform vec3 cloth_col : source_color = vec3(0.4);
instance uniform vec3 skin_col : source_color = vec3(0.7, 0.55, 0.4);
instance uniform vec3 hair_col : source_color = vec3(0.2, 0.15, 0.1);

uniform vec3 sick_col : source_color = vec3(0.55, 0.62, 0.48);
uniform float stride = 0.5;       // oyoq ochilishi (radian)

const float HIP_Y = 0.63;
const float KNEE_Y = 0.34;
const float SHOULDER_X = 0.165;
const float SHOULDER_Y = 0.985;
const float ELBOW_Y = 0.785;
const float HAND_Y = 0.575;
const float NECK_Y = 1.05;

varying vec3 v_col;

vec3 srgb_to_lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

// X o'qi atrofida: pastga osilgan bo'lak musbat burchakda oldinga chiqadi
void bend(inout vec3 p, inout vec3 n, float y, float a) {
	float c = cos(a);
	float s = sin(a);
	p.y -= y;
	p.yz = vec2(p.y * c + p.z * s, p.z * c - p.y * s);
	p.y += y;
	n.yz = vec2(n.y * c + n.z * s, n.z * c - n.y * s);
}

void turn(inout vec3 p, inout vec3 n, float x, float a) {
	float c = cos(a);
	float s = sin(a);
	p.x -= x;
	p.xz = vec2(p.x * c + p.z * s, p.z * c - p.x * s);
	p.x += x;
	n.xz = vec2(n.x * c + n.z * s, n.z * c - n.x * s);
}

void vertex() {
	int part = int(UV2.x + 0.5);
	int slot = int(UV2.y + 0.5);
	vec3 p = VERTEX;
	vec3 n = NORMAL;

	// --- rang ---
	vec3 base = srgb_to_lin(COLOR.rgb);
	if (slot == 1) { base *= cloth_col; }
	else if (slot == 2) { base *= mix(skin_col, sick_col, build.w * 0.5); }
	else if (slot == 3) { base *= hair_col; }
	v_col = base;

	// --- holat burchaklari ---
	float w = walk.x;
	float amp = walk.y;
	float work = walk.w;
	int kind = int(pose.x + 0.5);
	float t = fract(walk.z / TAU);
	float wave = sin(walk.z);
	float swing = sin(w) * amp;
	float free = 1.0 - pose.y;

	float lean = 0.05 * amp + 0.13 * pose.y + pose.w;
	float yaw = -swing * 0.1;
	float arm_l = -swing * 0.5 * free;            // chap qo'l chap oyoqqa qarshi
	float arm_r = swing * 0.5 * free;
	float fore_l = 0.15 + 0.35 * amp;
	float fore_r = 0.15 + 0.35 * amp;
	float in_l = 0.0;
	float in_r = 0.0;
	float wrist = 0.0;
	float knees = 0.0;
	float nod = pose.w * 0.7;

	// yuk tasmasini ushlaydi
	arm_l = mix(arm_l, 0.25, pose.y);
	arm_r = mix(arm_r, 0.25, pose.y);
	fore_l = mix(fore_l, 2.0, pose.y);
	fore_r = mix(fore_r, 2.0, pose.y);
	// asbob yelkada
	if (build.z > 0.5 && build.z < 1.5 && build.y > 0.5) {
		arm_r = 0.35 + swing * 0.08;
		fore_r = 1.75;
		wrist = 0.25;
	}
	// hassa: qo'l oldinda, qadam bilan yuradi
	if (build.z > 1.5 && build.y > 0.5) {
		arm_r = 0.3 + swing * 0.25;
		fore_r = 0.45;
		wrist = lean - 0.75;
	}
	arm_l = mix(arm_l, 0.35, pose.z);
	fore_l = mix(fore_l, 0.75, pose.z);

	// --- ish harakati ---
	if (work > 0.001) {
		float k_lean = 0.1;
		float k_yaw = 0.0;
		vec4 arms = vec4(0.4, 0.4, 0.6, 0.6);      // yelka chap/o'ng, tirsak chap/o'ng
		vec2 inw = vec2(0.0);
		float k_wrist = 0.0;
		float k_knees = 0.0;
		float k_nod = 0.0;
		if (kind == 1) {                           // bolta, cho'kich, ketmon: ko'tarib urish
			float up = smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(0.64, 0.76, t));
			k_lean = mix(0.5, -0.12, up);
			arms = vec4(mix(0.75, 2.35, up), mix(0.75, 2.35, up), mix(0.35, 0.75, up), mix(0.35, 0.75, up));
			inw = vec2(0.42, 0.42);
			k_wrist = mix(-1.0, -0.35, up);
			k_knees = mix(0.35, 0.05, up);
			k_nod = mix(-0.15, 0.1, up);
		} else if (kind == 2) {                    // bolg'a: bir qo'llab urish
			float up = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.6, 0.72, t));
			k_lean = 0.22;
			arms = vec4(0.6, mix(0.6, 1.5, up), 0.9, mix(0.75, 1.5, up));
			inw = vec2(0.35, 0.15);
			k_wrist = mix(-0.9, -0.2, up);
			k_nod = -0.25;
		} else if (kind == 3) {                    // egilib terish / o'roq bilan o'rish
			k_lean = 0.95 + 0.06 * wave;
			k_yaw = wave * 0.3;
			arms = vec4(1.15 + wave * 0.35, 1.15 - wave * 0.35, 0.25, 0.25);
			inw = vec2(0.15, 0.25);
			k_wrist = -0.9;
			k_knees = 0.6;
			k_nod = 0.25;
		} else if (kind == 4) {                    // kamon tortish: chap qo'l kamonda, o'ng qo'l ipda
			float pull = smoothstep(0.1, 0.7, t) * (1.0 - smoothstep(0.9, 0.94, t));
			k_lean = 0.0;
			k_yaw = -0.5;
			arms = vec4(1.5, 1.5 - 0.35 * pull, 0.05, 0.3 + 1.6 * pull);
			inw = vec2(-0.45, 0.75 - 0.7 * pull);
		} else if (kind == 5) {                    // stol ustida ish: qorish, tortish
			k_lean = 0.22 + 0.05 * wave;
			arms = vec4(0.75 + wave * 0.25, 0.75 - wave * 0.25, 0.7, 0.7);
			inw = vec2(0.3, 0.3);
			k_nod = -0.3;
		} else {                                   // turib gaplashish (bozor)
			k_lean = 0.03;
			arms = vec4(0.1, 0.45 + 0.2 * wave, 0.2, 1.1 + 0.25 * wave);
			inw = vec2(0.0, 0.2);
			k_nod = 0.06 * wave;
		}
		lean = mix(lean, k_lean + pose.w * 0.5, work);
		yaw = mix(yaw, k_yaw, work);
		arm_l = mix(arm_l, arms.x, work);
		arm_r = mix(arm_r, arms.y, work);
		fore_l = mix(fore_l, arms.z, work);
		fore_r = mix(fore_r, arms.w, work);
		in_l = inw.x * work;
		in_r = inw.y * work;
		wrist = mix(wrist, k_wrist, work);
		knees = k_knees * work;
		nod = mix(nod, k_nod, work);
	}

	// --- bo'laklarni burish ---
	if (part == 6 || part == 7) {                  // oyoqlar
		float side = p.x >= 0.0 ? 1.0 : -1.0;
		float leg = swing * side;
		float flex = max(0.0, cos(w) * side) * 0.95 * amp + 0.06 * amp;
		if (part == 7) { bend(p, n, KNEE_Y, -flex - knees); }
		bend(p, n, HIP_Y, leg * stride + knees * 0.5);
	} else if (part == 8) {                        // etak: tizza tomonga cho'ziladi
		float down = clamp((HIP_Y + 0.05 - p.y) / 0.55, 0.0, 1.0);
		float side = clamp(p.x / 0.08, -1.0, 1.0);
		float reach = sin(swing * stride) * down * 0.5;
		p.z += reach * side * step(0.0, side * reach * p.z);
		p.z += knees * down * 0.16;
	} else if (part != 9) {                        // beldan yuqorisi
		if (part == 1) {                           // bosh
			p = (p - vec3(0.0, NECK_Y, 0.0)) * build.x + vec3(0.0, NECK_Y, 0.0);
			bend(p, n, NECK_Y, nod);                 // bosh bo'g'im ustida: musbat = yuqoriga qaraydi
		} else if (part == 2 || part == 3) {
			if (part == 3) { bend(p, n, ELBOW_Y, fore_l); }
			bend(p, n, SHOULDER_Y, arm_l);
			turn(p, n, SHOULDER_X, -in_l);
		} else if (part == 4 || part == 5 || part == 10) {
			if (part == 10) {
				p = mix(vec3(-SHOULDER_X, HAND_Y, 0.0), p, build.y);
				bend(p, n, HAND_Y, wrist);
			}
			if (part != 4) { bend(p, n, ELBOW_Y, fore_r); }
			bend(p, n, SHOULDER_Y, arm_r);
			turn(p, n, -SHOULDER_X, in_r);
		}
		bend(p, n, HIP_Y, -lean);
		turn(p, n, 0.0, yaw);
	}
	// qadam ochilganda va tizza bukilganda gavda pastga tushadi
	float drop = (1.0 - cos(swing * stride)) * 0.5 + (1.0 - cos(knees * 0.5)) * 0.6;
	p.y -= drop;
	p.y = max(p.y, 0.0);

	VERTEX = p;
	NORMAL = normalize(n);
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
