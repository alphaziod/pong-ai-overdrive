shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// PLUS: a real floor. Plastic slabs, straight joints.
float height(vec2 p) { return tile(p, vec2(40.0, 40.0), 0.8) * 1.3; }
Ground ground(vec2 p, float h) {
	float r = mod(floor(p.x / 40.0) + floor(p.y / 40.0), 2.0);
	Ground g;
	g.col = mix(vec3(0.17, 0.2, 0.33), vec3(0.23, 0.26, 0.4), r);
	g.col = mix(g.col, vec3(0.62, 0.55, 0.2), step(abs(distance(p, vec2(200.0, 146.0)) - 32.0), 1.0));
	g.glow = vec3(0.0);
	g.wet = 0.3;
	g.amb = 0.3;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
