// The floor of a boss, lit by the ball. Each arena file gives height() and ground(); lit.gdshaderinc does the light.
// Intentional (owner): beautiful, never too much. The game is very hard: the floor stays darker than the ball, always.
uniform sampler2D face : filter_linear, repeat_disable; // the boss's logo, carved in its floor
uniform float t = 0.0;
uniform float beat = 0.0;
uniform float rage = 0.0;
uniform float fury = 0.0; // 0 to 1
uniform vec3 tint = vec3(1.0);
uniform vec4 balls[4]; // x, y, strength, 1 when smashed
uniform vec4 past[4]; // where the first ball was 0.15, 0.3, 0.45 and 0.6 s ago
uniform vec2 bars_x = vec2(17.0, 382.0);
uniform vec4 bars = vec4(146.0, 18.0, 146.0, 18.0); // me y, half, boss y, half
uniform vec4 hits[6]; // x, y, age, power
uniform vec2 area = vec2(46.0, 200.0); // first row and number of rows of the picture
uniform vec3 turn_x = vec3(1.0, 0.0, 0.0); // from the picture to the match (Claude turns the field)
uniform vec3 turn_y = vec3(0.0, 1.0, 0.0);

struct Ground {
	vec3 col; // colour under a white light
	vec3 glow; // light of its own
	float wet; // 0 dull, 1 mirror
	float amb; // light without the ball
};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 3.1) * 0.17;
}
// Distance to the nearest crack between cells, and a number for the cell.
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	float a = 9.0;
	float b = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 o = c + 0.15 + 0.7 * vec2(hash(c), hash(c + 17.0)) - p;
			float d = dot(o, o);
			if (d < a) { b = a; a = d; id = hash(c + 5.0); } else if (d < b) { b = d; }
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}
// Raised tile: 1 on the flat, 0 in the joint.
float tile(vec2 p, vec2 size, float joint) {
	vec2 q = abs(fract(p / size) - 0.5) * size;
	return smoothstep(0.0, 1.6, min(size.x * 0.5 - q.x, size.y * 0.5 - q.y) - joint);
}
// Waves of the last hits.
float waves(vec2 p, float speed, float size) {
	float w = 0.0;
	for (int i = 0; i < 6; i++) {
		float d = distance(p, hits[i].xy) - hits[i].z * speed;
		w += sin(d / size) * exp(-d * d / (size * size * 14.0)) * hits[i].w * exp(-hits[i].z * 2.6);
	}
	return w;
}
// A warm trace where something was hit.
float marks(vec2 p, float size, float life) {
	float m = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 d = p - hits[i].xy;
		m += exp(-dot(d, d) / (size * size)) * hits[i].w * exp(-hits[i].z / life);
	}
	return min(m, 1.0);
}
float near_ball(vec2 p, float size) {
	float m = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 d = p - balls[i].xy;
		m = max(m, balls[i].z * exp(-dot(d, d) / (size * size)));
	}
	return m;
}
float logo(vec2 p, float size) {
	vec2 q = (p - vec2(200.0, 146.0)) / size + 0.5;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) { return 0.0; }
	return texture(face, q).a;
}
// ---- Neon. Intentional (owner): the look of the game is neon, with things that happen behind the field.
const float TAU2 = 6.2831853;
const vec2 MID = vec2(200.0, 146.0);
float neon(float d, float w) { // a tube and its halo, from a distance
	d = abs(d);
	return smoothstep(w + 0.7, w - 0.3, d) + 0.38 * exp(-d * d / (w * w * 10.0 + 9.0));
}
float rbox(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 q = p - a;
	vec2 e = b - a;
	return length(q - e * clamp(dot(q, e) / max(dot(e, e), 0.001), 0.0, 1.0));
}
vec2 spin(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
float inside(float d) { return smoothstep(0.5, -0.5, d); }
// The boss's logo as a sprite, and its outline.
float sprite(vec2 q, float size) {
	q = q / size + 0.5;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) { return 0.0; }
	return texture(face, q).a;
}
float sprite_line(vec2 q, float size) {
	float e = 0.9;
	return max(0.0, sprite(q, size) - 0.25 * (sprite(q + vec2(e, 0.0), size) + sprite(q - vec2(e, 0.0), size) + sprite(q + vec2(0.0, e), size) + sprite(q - vec2(0.0, e), size))) * 2.2;
}
// A letter of no alphabet, 3 x 5 pixels in a cell of 4 x 6.
float glyph(vec2 p, float seed) {
	vec2 i = floor(p);
	if (i.x < 0.0 || i.y < 0.0 || i.x > 2.0 || i.y > 4.0) { return 0.0; }
	return step(0.42, hash(i + seed * 37.0));
}
float star4(vec2 q, float size) {
	q = abs(q) / size;
	return 1.0 - smoothstep(0.85, 1.0, pow(q.x, 0.55) + pow(q.y, 0.55));
}
vec3 cycle(float k) { // cyan, violet, pink
	k = abs(fract(k) * 2.0 - 1.0);
	return k < 0.5 ? mix(vec3(0.15, 0.85, 1.0), vec3(0.5, 0.35, 1.0), k * 2.0) : mix(vec3(0.5, 0.35, 1.0), vec3(1.0, 0.28, 0.68), k * 2.0 - 1.0);
}
Ground dark_glass(vec3 col) {
	Ground g;
	g.col = col;
	g.glow = vec3(0.0);
	g.wet = 0.85;
	g.amb = 0.3;
	return g;
}
