shader_type canvas_item;
render_mode unshaded;

// Must match CoverMotion.Part. Values are in the original drawing's coordinates.
const int PAPER = 0;
const int ECHO = 1;
const int SETTINGS = 2;
const int START = 3;
const int MEMORY = 4;
const int EXIT_TAG = 5;
const int REACH = 6;
const int HAND_BACK = 7;
const int SHEARS = 8;
const int NEWS = 9;
const int THREAD = 10;
const int THUMB = 11;
const int TIES = 12;
const int LOWER = 13;
const int MIDDLE = 14;

uniform int part;
uniform vec4 motion; // 16 second phase, click impulse, glint, fingertip proximity
uniform vec2 look;
uniform vec2 feedback; // hover, press
uniform vec2 ties[3];
uniform float pull;

varying vec2 paper_pos;
varying float shade;
varying float shadow;

vec2 rotate_around(vec2 p, vec2 pivot, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return pivot + mat2(vec2(c, s), vec2(-s, c)) * (p - pivot);
}

float weight_at(vec2 d, float radius) {
	return exp(-dot(d, d) / (radius * radius));
}

vec2 thread_motion(vec2 p, float phase) {
	float y = p.y;
	vec2 shift = ties[0] * smoothstep(0.0, 180.0, y);
	shift = mix(shift, ties[1], smoothstep(195.0, 560.0, y));
	shift = mix(shift, ties[2], smoothstep(566.0, 856.0, y));
	shift *= 1.0 - smoothstep(866.0, 1080.0, y);
	float distance_to_tag = min(abs(y - 188.0), min(abs(y - 560.0), abs(y - 856.0)));
	float slack = smoothstep(8.0, 125.0, distance_to_tag) * smoothstep(0.0, 130.0, y) * (1.0 - smoothstep(967.0, 1080.0, y));
	shift.x += slack * (10.0 * sin(y * 0.0094 - phase * 4.0) + 4.0 * cos(y * 0.021 - phase * 3.0) + motion.y * sin(y * 0.025) * 10.0);
	shift.y += slack * 4.0 * cos(p.x * 0.011 + phase * 3.0);
	return p + shift;
}

vec2 reaching_hand(vec2 src, float phase) {
	float reach = clamp(0.5 - 0.5 * cos(2.0 * phase - 0.65) + motion.w * 0.26, 0.0, 1.0);
	float lever = smoothstep(595.0, 1012.0, src.x);
	vec2 p = rotate_around(src, vec2(646.0, 531.0), 0.031 * sin(2.0 * phase + 0.4) + 0.010 * look.x);
	p += vec2(4.0 * sin(2.0 * phase + 0.38) + 8.0 * (reach - 0.5), -4.7 * sin(3.0 * phase)) + look * 9.0;
	p += vec2(-10.0 + 25.0 * reach, 4.0 - 9.0 * reach) * lever;
	p += weight_at(src - vec2(935.0, 162.0), 66.0) * vec2(15.0 * sin(2.0 * phase - 1.34), 8.0 * cos(2.0 * phase - 0.44));
	p += weight_at(src - vec2(986.0, 258.0), 44.0) * vec2(4.0 * sin(2.0 * phase), 6.0 * sin(2.0 * phase + 0.74));
	p += weight_at(src - vec2(993.0, 319.0), 45.0) * vec2(6.0 * reach, 9.0 * sin(2.0 * phase + 0.31));
	p += weight_at(src - vec2(946.0, 412.0), 71.0) * vec2(-4.0 * sin(3.0 * phase + 0.83), 9.0 * cos(2.0 * phase - 0.6));
	p.y += 0.042 * motion.y * (p.x - 708.0) * lever;
	return p;
}

vec2 scissors_motion(vec2 src, float phase) {
	vec2 rivet = vec2(1089.0, 582.0);
	float angle = 0.022 * sin(2.0 * phase + 0.23) - 0.01 * cos(3.0 * phase) + dot(look, vec2(0.021, -0.011)) - 0.009 * motion.y;
	float opening = clamp(0.038 * sin(3.0 * phase - 1.15) + 0.017 * sin(6.0 * phase - 0.7) + 0.013 * sin(2.0 * phase) + pull - 0.115 * motion.y, -0.085, 0.073);
	vec2 carry = look * vec2(22.0, 16.0) + vec2(8.2 * sin(2.0 * phase - 0.5), 12.0 * sin(3.0 * phase - 0.82) + 3.0 * sin(5.0 * phase)) + vec2(-5.2, 5.0) * motion.y;
	vec2 p = src;
	float grip = 1.0;
	if (part == SHEARS) {
		// The two moving bows are on the opposite side of the pivot from their cutting edges.
		vec2 d = src - rivet;
		float w = abs(d.x);
		float bow = smoothstep(-0.18 * w - 8.0, -0.09 * w + 4.0, d.y) - 1.0 + smoothstep(0.095 * w - 0.5, 0.18 * w + 14.0, d.y);
		float arm = -smoothstep(55.0, 190.0, -d.x) * bow * smoothstep(45.0, 174.0, w) - smoothstep(-102.0, -10.0, d.x);
		p = rotate_around(src, rivet, opening * arm);
	} else if (part == LOWER) {
		p = rotate_around(src, rivet, opening);
	} else if (part == HAND_BACK || part == THUMB) {
		p.y += smoothstep(1090.0, 1327.0, src.x) * (5.8 * sin(3.0 * phase + 0.2) + 3.0 * motion.y);
		p.x += smoothstep(1110.0, 1305.0, src.x) * 8.4 * sin(2.0 * phase - 0.8);
		p.x += weight_at(src - vec2(1154.0, 675.0), 54.0) * 6.0 * sin(5.0 * phase - 1.2);
		p.x += weight_at(src - vec2(990.0, 698.0), 83.0) * 4.6 * sin(3.0 * phase - 0.48);
		p.y += smoothstep(940.0, 1080.0, src.y) * 16.0;
		grip = 1.0 - smoothstep(926.0, 1080.0, src.y);
	}
	return mix(p, rotate_around(p, rivet, angle) + carry, grip);
}

void vertex() {
	paper_pos = VERTEX;
	vec2 p = VERTEX;
	float u = motion.x;
	float lift = feedback.x;
	vec2 offset = vec2(3.0, 3.0);
	shade = 1.0;
	// A black instance is the contact shadow of the same deforming print.
	shadow = COLOR.r < 0.5 ? 0.3 : 0.0;
	if (part == PAPER) {
		vec2 center = vec2(960.0, 540.0);
		p = (p - center) * 1.008 + center - look * vec2(4.5, 3.25) + vec2(1.6 * sin(u), 0.81 * sin(2.0 * u - 0.64));
	} else if (part == ECHO) {
		float reach = clamp(0.5 - 0.5 * cos(2.0 * u - 0.91) + motion.w * 0.22, 0.0, 1.0);
		p.x += (11.0 - 27.0 * reach) * (1.0 - 0.49 * smoothstep(1050.0, 1290.0, p.x)) - look.x * 4.4;
		p.y += 11.0 * sin(2.0 * u - 0.89) + 9.0 - 25.0 * reach - 3.0 * look.y;
		p = rotate_around(p, vec2(1315.0, 507.0), 0.044 * sin(2.0 * u + 0.4));
		p.y += weight_at(paper_pos - vec2(1054.0, 336.0), 61.0) * 9.0 * sin(2.0 * u - 0.62);
		p.x += weight_at(paper_pos - vec2(1083.0, 483.0), 92.0) * 7.0 * sin(u * 3.0 - 0.59);
		shade = 0.52 + 0.8 * reach + 0.27 * motion.w + 0.05 * sin(5.0 * u);
	} else if (part >= SETTINGS && part <= EXIT_TAG) {
		offset = vec2(3.5 + 4.0 * lift, 5.0 + 9.0 * lift - 5.0 * feedback.y);
		shadow *= 1.43 - 0.3 * lift;
		shade = 1.0 + 0.038 * lift - 0.17 * feedback.y;
	} else if (part == REACH) {
		p = reaching_hand(p, u);
		offset = vec2(-4.2, -2.0);
	} else if (part == THREAD || part == TIES) {
		p = thread_motion(p, u);
		offset = vec2(-1.4, 4.5);
		shadow *= 0.83;
	} else if (part == NEWS) {
		p = rotate_around(p, vec2(1361.0, 1091.0), 0.009 * sin(2.0 * u - 0.18));
		p += vec2(4.6 * cos(3.0 * u), 5.0 * sin(2.0 * u - 0.64)) + look * vec2(9.0, 7.0);
		p.y = 910.0 + (p.y - 910.0) * 1.13;
	} else {
		p = scissors_motion(p, u);
		if (part == SHEARS || part == MIDDLE || part == LOWER) {
			offset = vec2(1.8, 5.7);
			shadow *= 1.65;
		} else if (part == THUMB) {
			shadow *= 0.47;
		}
	}
	VERTEX = p + (shadow > 0.0 ? offset : vec2(0.0));
}

float crest(float d, float width) {
	return 1.0 - smoothstep(0.0, width, abs(d));
}

vec3 tag_ink(vec3 rgb, vec2 p) {
	float lift = feedback.x;
	float ink = 1.0 - smoothstep(0.21, 0.63, rgb.r);
	vec3 color = mix(rgb, vec3(0.55, 0.149, 0.08), ink * lift);
	float x0 = part == SETTINGS ? 54.0 : (part == START ? 145.0 : 165.0);
	float x1 = part == SETTINGS ? 166.0 : (part == START ? 329.0 : 348.0);
	float q = (p.x - x0) / (x1 - x0);
	float line = part == SETTINGS ? 95.0 : (part == START ? 289.0 - (p.x - 145.0) * 0.158 :
			(part == MEMORY ? 577.0 + (p.x - 165.0) * 0.088 : 927.0 - (p.x - 162.0) * 0.045));
	line += 0.65 * sin(12.0 * q) + 1.6 * cos(5.3 * q);
	float stroke = crest(p.y - line, 2.9 + 0.7 * sin(q * 5.0));
	stroke *= (1.0 - smoothstep(lift - 0.035, lift + 0.02, q)) * smoothstep(0.0, 0.04, q);
	return mix(color, vec3(0.62, 0.16, 0.07), stroke * lift * 0.94);
}

void fragment() {
	vec2 p = paper_pos;
	float u = motion.x;
	vec4 c = texture(TEXTURE, UV);
	if (part == THUMB && (p.y > 756.0 || p.x > 1071.0)) {
		discard;
	}
	if (shadow > 0.0) {
		c = vec4(0.075, 0.042, 0.031, c.a * shadow);
	} else if (part == PAPER) {
		vec2 d = (p - vec2(1000.0, 440.0)) / vec2(1420.0, 940.0);
		c.rgb *= 0.991 + 0.017 * cos(2.0 * u + d.x * 3.0 + d.y * 1.2) - 0.06 * dot(d,d);
		float arc = crest(p.x - 1580.0 + 0.4 * (p.y - 540.0) - 405.0 * cos(u + 1.2), 188.0);
		c.rgb += vec3(0.038, 0.022, 0.007) * arc * smoothstep(1399.0, 1500.0, p.x);
	} else if (part == ECHO) {
		c.a *= (1.0 - c.r) * shade;
		c.rgb = vec3(0.23, 0.01, 0.02) * motion.w;
	} else if (part >= SETTINGS && part <= EXIT_TAG) {
		c.rgb = tag_ink(c.rgb * shade, p);
	} else if (part == SHEARS || part == LOWER || part == MIDDLE) {
		float k = p.x + 0.38 * (p.y - 578.0);
		float shine = crest(k - (390.0 + 1380.0 * fract(u / PI + 0.045)), 87.0);
		float cool = crest(k - (1530.0 - 300.0 * sin(3.0 * u)), 184.0);
		float response = crest(k - (1799.0 - 900.0 * motion.z), 74.0) * min(1.0, motion.z * 6.0);
		float gleam = 0.31 * shine + 0.52 * response + 0.097 * cool + 0.032 * sin(2.0 * u - 0.4);
		c.rgb += vec3(1.0, 0.89, 0.71) * gleam * (0.41 + 0.59 * smoothstep(570.0, 1110.0, p.x));
	} else if (part == THREAD || part == TIES) {
		float trace = crest(dot(p, vec2(0.29, 0.73)) - 1510.0 * fract(u / PI + 0.0625), 125.0);
		c.rgb += vec3(0.345, 0.097, 0.036) * trace;
		c.a *= 0.95 + 0.05 * cos(u * 4.0 + p.y * 0.011);
	}
	COLOR = c;
}
