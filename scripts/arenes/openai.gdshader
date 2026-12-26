shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A brain of neon. Thoughts run through the links, and some neurons do not exist.
float height(vec2 p) { return 0.0; }
vec2 node(float x, float y) { return vec2(-20.0 + 88.0 * x + 7.0 * sin(t * 0.5 + y * 2.0 + x), 66.0 + 40.0 * y + 7.0 * sin(t * 0.6 + x * 1.7 + y * 2.6)); }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.1, 0.13, 0.15));
	vec3 mint = vec3(0.2, 0.95, 0.72);
	float gap = floor((p.x + 20.0) / 88.0);
	for (int a = 0; a < 5; a++) {
		for (int b = 0; b < 5; b++) {
			float w = hash(vec2(float(a) + gap * 5.0, float(b) + 40.0));
			if (w < 0.42) { continue; }
			vec2 A = node(gap, float(a));
			vec2 B = node(gap + 1.0, float(b));
			float d = seg(p, A, B);
			float u = clamp(dot(p - A, B - A) / dot(B - A, B - A), 0.0, 1.0);
			float pulse = exp(-pow(abs((fract(t * (0.35 + 0.3 * w) + w * 9.0) * 1.4 - 0.2 - u) * 9.0), 2.0));
			g.glow += mix(vec3(0.35, 0.6, 0.75), mint, w) * (smoothstep(0.9, 0.2, d) * 0.1 + neon(d, 0.7) * pulse * (0.42 + 0.3 * beat));
		}
	}
	for (int c = 0; c < 2; c++) {
		for (int a = 0; a < 5; a++) {
			vec2 n = node(gap + float(c), float(a));
			float on = pow(0.5 + 0.5 * sin(t * 1.7 + hash(n * 0.0 + vec2(gap + float(c), float(a))) * 40.0), 6.0);
			float d = distance(p, n);
			g.glow += mint * neon(d - 6.0, 0.7) * (0.28 + 0.3 * on) + vec3(0.8, 1.0, 0.95) * smoothstep(4.5, 2.0, d) * on * 0.4;
		}
	}
	for (int k = 0; k < 3; k++) { // hallucinations: pink neurons, there for one second
		float f = float(k);
		float turn = floor(t * 0.45 + f * 0.33);
		float life = fract(t * 0.45 + f * 0.33);
		vec2 n = vec2(30.0 + 340.0 * hash(vec2(turn, f)), 66.0 + 160.0 * hash(vec2(f, turn + 4.0)));
		n.x += step(0.85, noise(vec2(t * 9.0, f))) * 8.0;
		float a = sin(life * 3.1416) * step(0.25, fract(t * 7.0 + f));
		vec2 o = p - n;
		g.glow += vec3(1.0, 0.3, 0.7) * a * (neon(length(o) - 9.0, 0.7) * 0.5 + step(0.5, fract(atan(o.y, o.x) * 2.0 + t)) * neon(length(o) - 14.0, 0.5) * 0.3);
	}
	g.glow += vec3(0.6, 0.95, 0.88) * sprite_line(spin(p - MID, t * 0.12), 104.0) * (0.1 + 0.16 * beat);
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
