shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// One cat, no end. It goes round the whole field, and its head never leaves the ball.
float height(vec2 p) { return 0.0; }
vec2 body(vec2 p) { // distance to its back, and how far along
	vec2 r = vec2(abs(p.y - 84.0), p.x);
	if (p.x > 368.0) {
		vec2 q = p - vec2(368.0, 115.0);
		r = p.y < 146.0 + 14.0 ? vec2(abs(length(q) - 31.0), 368.0 + (atan(q.y, q.x) + 1.5708) * 31.0) : vec2(99.0, 0.0);
	} else if (abs(p.y - 146.0) < r.x && p.x > 32.0) {
		r = vec2(abs(p.y - 146.0), 465.4 + 368.0 - p.x);
	}
	if (p.x <= 32.0 && p.y > 115.0) {
		vec2 q = vec2(32.0, 177.0) - p;
		r = vec2(abs(length(q) - 31.0), 801.4 + (atan(-q.y, q.x) * -1.0 + 1.5708) * 31.0);
	}
	if (abs(p.y - 208.0) < r.x && p.x > 32.0 && p.x < 330.0) { r = vec2(abs(p.y - 208.0), 898.8 + p.x - 32.0); }
	return r;
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.07, 0.15, 0.09));
	vec3 fur = vec3(0.16, 0.95, 0.4);
	vec2 b = body(p);
	float along = b.y - t * 34.0;
	float in_it = inside(b.x - 13.0);
	g.glow = mix(vec3(0.0), vec3(0.02, 0.09, 0.05) + fur * (1.0 - smoothstep(0.1, 0.2, abs(fract(along / 24.0) - 0.5))) * 0.2 * smoothstep(-1.0, 8.0, b.x), in_it);
	g.glow += fur * neon(b.x - 13.0, 0.9) * (0.5 + 0.25 * beat);
	float paw = abs(mod(along, 120.0) - 60.0); // little feet run by
	g.glow += fur * neon(length(vec2(paw, b.x - 16.0)) - 3.0, 0.6) * 0.35 * step(13.0, b.x);
	vec2 at = vec2(338.0, 206.0 + sin(t * 1.3) * 2.5);
	vec2 q = p - at;
	float head = rbox(q, vec2(19.0, 15.0), 9.0);
	for (int k = 0; k < 2; k++) {
		float s = float(k) * 2.0 - 1.0;
		vec2 e = q - vec2(12.0 * s, -18.0);
		head = min(head, max(abs(e.x) - 1.0 - (e.y + 6.0) * 0.55, abs(e.y) - 6.0));
	}
	g.glow = mix(g.glow, vec3(0.02, 0.08, 0.045), inside(head));
	g.glow += fur * neon(head, 1.0) * 0.85;
	vec2 look = normalize(balls[0].xy - at + vec2(0.01)) * 2.0;
	float blink = step(0.05, fract(t * 0.19));
	for (int k = 0; k < 2; k++) {
		vec2 e = q - vec2(float(k) * 15.0 - 7.5, -2.0);
		g.glow += vec3(0.75, 1.0, 0.8) * inside(length(e) - 4.2) * smoothstep(1.4, 2.2, length(e - look)) * 0.8 * blink;
	}
	g.glow += vec3(1.0, 0.45, 0.7) * inside(length(q - vec2(0.0, 5.0)) - 1.6) * 0.7;
	g.glow += fur * smoothstep(0.7, 0.2, abs(abs(q.y - 5.0) - 1.6 - abs(q.x) * 0.04)) * step(20.0, abs(q.x)) * step(abs(q.x), 32.0) * 0.4;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
