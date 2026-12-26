shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Claude Code at work: terminals that type by themselves, and his sub-agents running between them.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.17, 0.1, 0.09));
	vec3 clay = vec3(1.0, 0.47, 0.28);
	vec2 cell = vec2(152.0, 100.0);
	vec2 i = floor((p - vec2(-28.0, 46.0)) / cell);
	vec2 q = p - vec2(-28.0, 46.0) - i * cell; // inside a window
	float id = i.x + i.y * 3.0;
	float d = rbox(q - cell * 0.5, vec2(70.0, 42.0), 4.0);
	float run = fract((q.x + q.y) / 252.0 - t * 0.3 + id * 0.3);
	g.glow = clay * neon(d, 0.6) * (0.22 + 0.5 * smoothstep(0.85, 1.0, run) + 0.25 * beat);
	if (d < -2.0) {
		g.col = vec3(0.1, 0.07, 0.08);
		float bar = step(q.y, 18.0);
		g.glow += clay * bar * 0.07;
		for (int k = 0; k < 3; k++) { // the three dots
			g.glow += (k == 0 ? vec3(1.0, 0.3, 0.3) : (k == 1 ? vec3(1.0, 0.75, 0.25) : vec3(0.3, 0.95, 0.5))) * smoothstep(2.0, 1.2, distance(q, vec2(18.0 + 7.0 * float(k), 13.0))) * 0.45;
		}
		float turn = t / 8.0 + hash(vec2(id, 3.0));
		float page = floor(turn);
		float at = fract(turn) * 11.5; // the line being typed
		float r = floor((q.y - 21.0) / 6.5);
		float seed = hash(vec2(r + page * 13.0, id));
		if (r >= 0.0 && r < 10.0 && r <= at) {
			float from = 16.0 + 8.0 * floor(hash(vec2(seed, 4.0)) * 3.0);
			float len = 24.0 + 78.0 * seed;
			float end = from + len * (r < floor(at) ? 1.0 : fract(at));
			float word = floor(q.x / 11.0 + seed * 9.0);
			float ink = step(from, q.x) * step(q.x, end) * step(0.14, fract(q.x / 11.0 + seed * 9.0)) * step(0.3, fract((q.y - 21.0) / 6.5));
			float kind = hash(vec2(seed, 7.0));
			vec3 c = mix(clay, vec3(0.95, 0.85, 0.72), step(0.55, hash(vec2(word, seed))));
			if (kind > 0.8) { c = kind > 0.91 ? vec3(1.0, 0.25, 0.33) : vec3(0.25, 0.95, 0.55); g.glow += c * 0.055; } // the diff
			g.glow += c * ink * 0.3;
			if (r == floor(at) && fract(t * 2.5) < 0.6) { g.glow += vec3(1.0, 0.9, 0.8) * step(abs(q.x - end - 3.0), 2.0) * step(0.2, fract((q.y - 21.0) / 6.5)) * 0.55; }
		}
	}
	for (int k = 0; k < 6; k++) { // the sub-agents, one after the other, each with its piece of code
		float f = float(k);
		float dir = mod(f, 2.0) < 1.0 ? 1.0 : -1.0;
		float x = mod(f * 83.0 + t * (17.0 + 5.0 * f) * dir, 500.0) - 50.0;
		vec2 o = p - vec2(x, 147.0 - abs(sin(t * 7.0 + f)) * 2.5);
		float s = sprite(o, 14.0);
		g.glow = mix(g.glow, clay * 0.75, s);
		g.glow += (mod(f, 3.0) < 1.0 ? vec3(0.25, 0.95, 0.55) : vec3(0.3, 0.75, 1.0)) * neon(rbox(o - vec2(dir * 10.0, 0.0), vec2(2.5), 0.5), 0.5) * 0.45;
	}
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
