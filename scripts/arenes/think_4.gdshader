shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// MAX: polished glass over a neon city, seen from very high.
const float LOT = 33.0;
vec4 lot(vec2 p) { // inside of the roof, number of the building, its height
	vec2 i = floor(p / LOT);
	vec2 q = abs(fract(p / LOT) - 0.5) * LOT;
	float r = hash(i + 2.0);
	return vec4(LOT * 0.5 - 4.5 - max(q.x, q.y), r, 0.35 + 0.65 * hash(i + 8.0), 0.0);
}
float height(vec2 p) {
	vec4 b = lot(p);
	return smoothstep(-0.6, 0.6, b.x) * b.z * 5.0 + smoothstep(4.4, 5.2, b.x) * step(0.4, b.y) * 1.6 + waves(p, 80.0, 5.0) * 0.5;
}
Ground ground(vec2 p, float h) {
	vec4 b = lot(p);
	vec2 i = floor(p / LOT);
	vec2 q = (fract(p / LOT) - 0.5) * LOT;
	float up = step(abs(q.y), abs(q.x)); // this street goes up, or across
	float line = up > 0.5 ? floor(p.x / LOT + 0.5) : floor(p.y / LOT + 0.5);
	float along = up > 0.5 ? p.y : p.x;
	float side = up > 0.5 ? sign(q.x) : sign(q.y);
	float car = smoothstep(0.86, 1.0, fract(along * 0.012 * side + t * (0.22 + 0.16 * hash(vec2(line, up))) + hash(vec2(line, up + side)) * 5.0));
	float lane = smoothstep(1.3, 0.3, abs(LOT * 0.5 - max(abs(q.x), abs(q.y)) - 2.0));
	float street = step(b.x, -0.6);
	Ground g;
	g.col = mix(vec3(0.12, 0.08, 0.2), vec3(0.24, 0.13, 0.33), b.y);
	g.glow = mix(vec3(0.2, 0.8, 1.0), vec3(1.0, 0.28, 0.62), step(0.0, side)) * street * lane * (0.05 + 0.75 * car);
	g.glow += vec3(1.0, 0.25, 0.64) * smoothstep(0.7, 0.0, abs(b.x - 0.6)) * step(0.62, b.y) * (0.16 + 0.35 * beat);
	g.glow += vec3(1.0, 0.75, 0.45) * step(abs(b.x - 7.5), 0.7) * step(0.8, b.y) * 0.16;
	g.wet = 0.9;
	g.amb = 0.26;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
