shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// PRO: carbon, aluminium rails, orange light in the joints.
float weave(vec2 p) {
	vec2 i = floor(p / 4.0);
	vec2 f = fract(p / 4.0) - 0.5;
	return mod(i.x + i.y, 2.0) < 1.0 ? 1.0 - 3.4 * f.y * f.y : 1.0 - 3.4 * f.x * f.x;
}
float panel(vec2 p) {
	vec2 q = abs(mod(p - vec2(0.0, 46.0), vec2(100.0, 100.0)) - 50.0);
	return 48.4 - max(max(q.x, q.y), (q.x + q.y) * 0.62);
}
float height(vec2 p) { return weave(p) * 0.4 + smoothstep(0.0, 1.8, panel(p)) * 2.0; }
Ground ground(vec2 p, float h) {
	float d = panel(p);
	Ground g;
	g.col = mix(vec3(0.4, 0.42, 0.46), vec3(0.14, 0.15, 0.18) + 0.05 * weave(p), smoothstep(2.0, 3.0, d));
	float run = 0.5 + 0.5 * sin(p.x * 0.03 - p.y * 0.02 - t * 1.6);
	g.glow = vec3(1.0, 0.44, 0.14) * smoothstep(1.0, 0.2, abs(d)) * (0.2 + 0.4 * run + 0.25 * beat);
	g.wet = 0.65;
	g.amb = 0.28;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
