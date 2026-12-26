shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A machine that never pays. The reels stop one after the other, and it was nearly gold.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.09, 0.1, 0.2));
	float n = floor((p.x + 28.0) / 57.0);
	float x = fract((p.x + 28.0) / 57.0) * 57.0 - 28.5;
	float turn = t * 0.19 + n * 0.035;
	float u = fract(turn);
	float roll = smoothstep(0.0, 0.62, u);
	float fast = smoothstep(0.0, 0.06, u) * smoothstep(0.62, 0.4, u);
	float y = p.y - 146.0 - (floor(turn) + roll) * 50.0 * (9.0 + mod(n, 3.0));
	float i = floor(y / 50.0 + 0.5);
	vec2 q = vec2(x, y - i * 50.0);
	float r = hash(vec2(n * 3.0 + 1.0, i));
	float kind = floor(hash(vec2(i, n + 30.0)) * 4.0);
	vec3 c = r > 0.9 ? vec3(1.0, 0.76, 0.2) : (r > 0.6 ? vec3(0.72, 0.36, 1.0) : vec3(0.2, 0.62, 1.0));
	q.y *= 1.0 - 0.35 * fast;
	float d;
	float extra = 0.0;
	if (kind < 1.0) { // gem
		d = abs(q.x) * 0.72 + abs(q.y) * 0.62 - 9.5;
		extra = smoothstep(0.9, 0.2, abs(q.y + 4.0)) * step(d, 0.0) + smoothstep(0.9, 0.2, abs(abs(q.x) * 2.0 + q.y * 1.0 - 9.0) * 0.5) * step(d, 0.0) * step(-4.0, q.y);
	} else if (kind < 2.0) { // coin
		d = length(q) - 14.0;
		extra = neon(length(q) - 10.0, 0.4) * 0.5 + star4(q, 8.0);
	} else if (kind < 3.0) { // chest
		d = rbox(q, vec2(16.0, 12.0), 4.0);
		extra = (smoothstep(0.9, 0.2, abs(q.y + 2.0)) + inside(length(q - vec2(0.0, 0.5)) - 3.0)) * step(d, 0.0);
	} else { // seven
		d = min(seg(q, vec2(-8.0, -11.0), vec2(9.0, -11.0)), seg(q, vec2(9.0, -11.0), vec2(-2.0, 13.0))) - 2.6;
	}
	float line = smoothstep(27.0, 12.0, abs(p.y - 146.0));
	float dim = (0.34 + 0.42 * line) * (1.0 - 0.45 * fast);
	g.glow = c * (neon(d, 0.8) + extra * 0.6) * dim * (r > 0.9 ? 1.25 : 0.85);
	g.glow += c * inside(d) * 0.08;
	g.glow += vec3(1.0, 0.72, 0.22) * neon(28.5 - abs(x), 0.7) * (0.3 + 0.16 * beat); // the reels
	float side = step(0.5, fract((p.x + t * 30.0) / 12.0));
	g.glow += vec3(1.0, 0.72, 0.22) * smoothstep(1.0, 0.4, abs(abs(p.y - 146.0) - 26.0)) * (0.2 + 0.4 * side * (0.6 + 0.4 * beat));
	float shade = abs(p.y - 146.0) / 100.0; // the drum is round
	g.glow *= 1.0 - 0.55 * shade * shade;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
