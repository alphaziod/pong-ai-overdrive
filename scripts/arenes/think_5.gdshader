shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// MAX X20: black marble, gold inlay, a budget without any limit. It shows.
float vein(vec2 p) {
	float a = abs(fbm(p * 0.011 + fbm(p * 0.02) * 1.8) - 0.5);
	float b = abs(fbm(p * 0.026 + 9.0 + fbm(p * 0.03) * 1.2) - 0.5);
	return max(smoothstep(0.022, 0.002, a), smoothstep(0.013, 0.001, b) * 0.6);
}
float inlay(vec2 p) {
	vec2 q = p - vec2(200.0, 146.0);
	float d = length(q);
	float a = atan(q.y, q.x);
	float rose = abs(d - (52.0 + 13.0 * cos(a * 8.0)));
	float ring = min(abs(d - 74.0), abs(d - 78.0));
	vec2 e = abs(q) - vec2(184.0, 84.0);
	float frame = min(abs(max(e.x, e.y)), abs(max(e.x + 5.0, e.y + 5.0)));
	return smoothstep(1.3, 0.5, min(min(rose, ring), min(frame, abs(d - 30.0))));
}
float height(vec2 p) { return -inlay(p) * 1.1 + fbm(p * 0.01) * 1.5; }
Ground ground(vec2 p, float h) {
	float v = vein(p);
	float i = inlay(p);
	float sweep = exp(-pow(abs(mod(p.x + p.y * 0.6 - t * 95.0, 900.0) - 300.0), 2.0) / 900.0);
	Ground g;
	g.col = mix(vec3(0.1, 0.075, 0.09), vec3(0.17, 0.12, 0.14), fbm(p * 0.03));
	g.col = mix(g.col, vec3(0.72, 0.5, 0.26), v * 0.55);
	g.col = mix(g.col, vec3(1.0, 0.72, 0.28), i);
	g.glow = vec3(1.0, 0.66, 0.24) * i * (0.07 + 0.3 * sweep + 0.14 * beat) + vec3(1.0, 0.3, 0.22) * v * 0.05;
	g.wet = 1.0;
	g.amb = 0.3;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
