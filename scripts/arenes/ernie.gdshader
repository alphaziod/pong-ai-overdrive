shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A city of neon in the rain. The taxis drive alone, and see everything in boxes.
float height(vec2 p) { return 0.0; }
float corners(vec2 q, vec2 b) { // the frame of a detector: only the corners
	vec2 a = abs(q);
	float d = abs(rbox(q, b, 0.0));
	return smoothstep(0.9, 0.3, d) * step(b.x - 6.0, a.x) * step(b.y - 5.0, a.y);
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.09, 0.11, 0.2));
	g.glow = mix(vec3(0.015, 0.02, 0.09), vec3(0.1, 0.03, 0.16), clamp((p.y - 46.0) / 130.0, 0.0, 1.0));
	for (int k = 0; k < 2; k++) { // two rows of towers
		float f = float(k);
		float wide = 46.0 - 12.0 * f;
		float x = p.x + 300.0 + t * (2.0 + 3.0 * f);
		float n = floor(x / wide);
		float top = 66.0 + 34.0 * f + 52.0 * hash(vec2(n, 3.0 + f));
		float u = fract(x / wide) * wide;
		float in_it = step(top, p.y) * step(1.5, u) * step(p.y, 186.0);
		vec2 w = floor(vec2(u, p.y - top) / vec2(6.0, 7.0));
		float lamp = step(0.66, hash(w + n * 7.0 + f)) * step(0.3, fract(u / 6.0)) * step(0.45, fract((p.y - top) / 7.0));
		vec3 c = mix(vec3(0.15, 0.6, 1.0), vec3(0.75, 0.3, 1.0), hash(vec2(n, 8.0)));
		g.glow = mix(g.glow, vec3(0.012, 0.016, 0.05) + c * lamp * (0.12 + 0.1 * f), in_it);
		g.glow += c * neon(p.y - top, 0.5) * step(1.5, u) * (0.16 + 0.14 * f);
		if (k == 1 && hash(vec2(n, 12.0)) > 0.45) { // a sign, letters from top to bottom
			vec2 q = vec2(u - wide * 0.5, p.y - top - 8.0);
			float box = rbox(q - vec2(0.0, 25.0), vec2(6.0, 27.0), 2.0);
			vec3 s = cycle(hash(vec2(n, 14.0)) + 0.1);
			float line = floor(q.y / 11.0);
			float on = step(0.1, noise(vec2(t * 3.0 + n * 9.0, line)));
			g.glow = mix(g.glow, vec3(0.02, 0.01, 0.04), inside(box));
			g.glow += s * (neon(box, 0.6) * 0.4 + glyph((q + vec2(3.0, 0.0) - vec2(0.0, line * 11.0)) / 2.0, n + line) * step(line, 4.0) * step(0.0, q.y) * on * (0.45 + 0.25 * beat));
		}
	}
	float road = step(186.0, p.y);
	float shine = noise(vec2(p.x * 0.09 + sin(p.y * 0.7 + t * 2.0) * 0.3, 3.0));
	g.glow = mix(g.glow, vec3(0.02, 0.025, 0.06) + mix(vec3(0.1, 0.35, 0.8), vec3(0.6, 0.15, 0.7), shine) * 0.13 * noise(vec2(p.x * 0.05, p.y * 0.6 - t * 1.5)), road);
	g.glow += vec3(0.35, 0.65, 1.0) * neon(p.y - 186.0, 0.6) * 0.4;
	g.glow += vec3(1.0, 0.85, 0.35) * smoothstep(1.3, 0.6, abs(p.y - 215.0)) * step(fract((p.x + t * 40.0) / 34.0), 0.5) * 0.22;
	for (int k = 0; k < 2; k++) {
		float f = float(k);
		float dir = k == 1 ? -1.0 : 1.0;
		float go = fract(t * (0.07 + 0.02 * f) + f * 0.4);
		vec2 at = vec2(mix(-70.0, 470.0, dir > 0.0 ? go : 1.0 - go), k == 1 ? 197.0 : 221.0);
		vec2 q = (p - at) * vec2(dir, 1.0);
		float car = min(rbox(q - vec2(0.0, 2.0), vec2(19.0, 5.5), 3.0), rbox(q - vec2(-2.0, -5.0), vec2(10.0, 5.5), 3.5));
		car = min(car, rbox(q - vec2(-2.0, -12.0), vec2(4.0, 1.8), 0.6));
		vec3 c = vec3(1.0, 0.8, 0.15);
		g.glow = mix(g.glow, vec3(0.05, 0.035, 0.0), inside(car));
		g.glow += c * neon(car, 0.7) * 0.7;
		for (int w = 0; w < 2; w++) { g.glow += vec3(0.6, 0.85, 1.0) * neon(length(q - vec2(float(w) * 22.0 - 11.0, 8.0)) - 3.0, 0.6) * 0.45; }
		g.glow += vec3(1.0, 0.95, 0.7) * step(19.0, q.x) * smoothstep(70.0, 19.0, q.x) * smoothstep(1.0, 0.0, abs(q.y - 2.0) / (2.0 + (q.x - 19.0) * 0.16)) * 0.2;
		g.glow += vec3(0.2, 1.0, 0.6) * corners(q - vec2(0.0, -2.0), vec2(26.0, 16.0)) * 0.55;
		g.glow += vec3(0.2, 1.0, 0.6) * glyph((p - at - vec2(-26.0, -25.0)) / 1.3, floor(t * 6.0) + f) * 0.4;
	}
	vec2 r = vec2(p.x + p.y * 0.28, p.y - t * 330.0);
	float col = floor(r.x / 5.0);
	g.glow += vec3(0.5, 0.7, 1.0) * smoothstep(0.8, 0.3, abs(fract(r.x / 5.0) - 0.5) * 5.0) * step(0.9, noise(vec2(col * 7.0, r.y * 0.028 + hash(vec2(col, 1.0)) * 90.0))) * 0.22;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
