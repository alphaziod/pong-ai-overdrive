shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Behind the shop, the settings and the chat: a wall of dark glass, lit by the mouse.
float edge(vec2 p) {
	vec2 q = abs(fract(vec2(p.x + p.y, p.x - p.y) / 46.0) - 0.5) * 46.0;
	return 23.0 - max(q.x, q.y);
}
float height(vec2 p) { return smoothstep(0.0, 2.2, edge(p)) * 2.0 + fbm(p * 0.03) * 2.0; }
Ground ground(vec2 p, float h) {
	vec2 i = floor(vec2(p.x + p.y, p.x - p.y) / 46.0);
	float r = hash(i);
	float run = exp(-pow(mod(p.x * 0.7 + p.y - t * 34.0, 620.0) - 200.0, 2.0) / 1500.0);
	Ground g;
	g.col = mix(vec3(0.1, 0.11, 0.24), vec3(0.17, 0.14, 0.33), r);
	g.glow = mix(vec3(0.2, 0.75, 0.95), vec3(0.9, 0.25, 0.6), clamp(p.x / 400.0, 0.0, 1.0)) * smoothstep(1.2, 0.0, edge(p)) * (0.05 + 0.2 * run);
	g.wet = 0.8;
	g.amb = 0.32;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
