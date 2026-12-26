shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Intentional (owner's joke): normal Pong, the better the plan, the better the arena. GRATUIT: cardboard, tape, a marker pen.
#define CHEAP
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	vec2 q = floor(p / 2.0) * 2.0;
	Ground g;
	g.col = vec3(0.4, 0.31, 0.21) * (0.9 + 0.12 * step(0.5, fract(q.y / 8.0)));
	g.col *= 0.93 + 0.07 * step(0.4, hash(q));
	float a = abs(q.x * 0.35 + q.y - 120.0);
	float b = abs(q.x * -0.28 + q.y - 268.0);
	g.col = mix(g.col, vec3(0.55, 0.52, 0.42), 0.6 * max(step(a, 9.0) * step(q.x, 74.0), step(b, 9.0) * step(320.0, q.x)));
	vec2 c = q - vec2(200.0 + 3.0 * sin(q.y * 0.09), 146.0);
	g.col *= 1.0 - 0.45 * step(abs(length(c * vec2(1.0, 0.92)) - 31.0), 1.6); // the circle, drawn by hand
	g.glow = vec3(0.0);
	g.wet = 0.0;
	g.amb = 0.42;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
