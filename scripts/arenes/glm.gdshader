shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The server is overloaded: each slab of the floor shows the light with its own delay, some did not load at all.
const float SIZE = 25.0;
float height(vec2 p) {
	vec2 i = floor((p + vec2(0.0, 4.0)) / SIZE);
	float late = floor(t * 1.3 + hash(i) * 7.0);
	float up = step(0.9, hash(i + late * 0.73));
	return tile(p + vec2(0.0, 4.0), vec2(SIZE), 0.7) * (1.2 + up * 1.4) - logo(p, 92.0) * 0.7;
}
Ground ground(vec2 p, float h) {
	vec2 i = floor((p + vec2(0.0, 4.0)) / SIZE);
	vec2 q = fract((p + vec2(0.0, 4.0)) / SIZE);
	float r = hash(i + 4.0);
	float frame = floor(t * (0.6 + r) + r * 9.0);
	float lost = step(0.88 - 0.1 * fury - 0.06 * rage, hash(i + frame * 0.37));
	vec4 b = past[int(r * 3.99)];
	vec2 mid = (i + 0.5) * SIZE - vec2(0.0, 4.0);
	float seen = b.z * exp(-dot(mid - b.xy, mid - b.xy) / 1500.0); // the light of a moment ago
	Ground g;
	g.col = mix(vec3(0.17, 0.21, 0.33), vec3(0.24, 0.3, 0.46), r);
	g.glow = vec3(0.2, 0.42, 1.0) * seen * 0.34;
	float led = step(0.8, q.x) * step(q.x, 0.88) * step(0.12, q.y) * step(q.y, 0.2);
	g.glow += (lost > 0.5 ? vec3(0.9, 0.2, 0.12) : vec3(0.15, 0.5, 0.9)) * led * (0.35 + 0.4 * step(0.5, fract(t * (1.0 + r) + r)));
	if (lost > 0.5) { // not loaded: the empty slab and its loading bar
		float net = step(0.5, fract((p.x + p.y) * 0.125));
		g.col = vec3(0.07, 0.08, 0.13) + 0.05 * net;
		float bar = step(0.2, q.x) * step(q.x, 0.8) * step(0.46, q.y) * step(q.y, 0.56);
		float full = step(q.x, 0.2 + 0.6 * min(0.86, fract(t * (0.6 + r) + r * 9.0)));
		g.glow = vec3(0.3, 0.42, 0.75) * bar * mix(0.14, 0.6, full);
	}
	g.wet = 0.55 * (1.0 - lost);
	g.amb = 0.24 + 0.05 * beat;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
