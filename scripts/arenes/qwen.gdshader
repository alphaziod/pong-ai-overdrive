shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A tunnel of versions. Every six seconds a new shape comes out, and the old ones are already far.
float ring(vec2 q, float sides, float turn) { // how far, in a polygon
	float a = mod(atan(q.y, q.x) + turn, TAU2 / sides) - 3.14159 / sides;
	return length(q) * cos(a) / cos(3.14159 / sides);
}
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.13, 0.11, 0.26));
	vec2 q = p - MID - vec2(sin(t * 0.3) * 16.0, cos(t * 0.23) * 9.0);
	float u = t / 6.0;
	float len = length(q);
	float born = fract(u) * 420.0; // the new shape pushes the old one away
	float v = len < born ? floor(u) : floor(u) - 1.0;
	float sides = 3.0 + floor(hash(vec2(v, 4.0)) * 5.99);
	float turn = t * 0.22 * (mod(v, 2.0) < 1.0 ? 1.0 : -1.0);
	float r = ring(q, sides, turn);
	float z = log(max(r, 4.0)) * 3.4 - t * 0.85;
	float n = floor(z);
	float w = r / 3.4; // a unit of z, in pixels
	vec3 c = cycle(n * 0.09 + v * 0.31);
	float far = smoothstep(8.0, 90.0, r);
	g.glow = c * neon((abs(fract(z) - 0.5) - 0.5) * w, 0.5 + r * 0.006) * (0.12 + 0.34 * far) * (0.75 + 0.5 * beat);
	float a = mod(atan(q.y, q.x) + turn, TAU2 / sides);
	float rib = min(a, TAU2 / sides - a) * len;
	g.glow += c * neon(rib, 0.5) * far * 0.16;
	float cell = floor(a / (TAU2 / sides) * 4.0);
	g.glow += c * step(0.86, hash(vec2(n, cell + v))) * step(0.15, fract(z)) * step(fract(z), 0.85) * far * 0.09;
	g.glow += vec3(0.85, 0.8, 1.0) * neon(len - born, 1.0) * 0.5 * (1.0 - fract(u));
	g.glow += vec3(0.75, 0.68, 1.0) * sprite_line(spin(q, -t * 0.4), 44.0) * 0.5;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
