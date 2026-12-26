shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Intentional (owner): the osu! room keeps its own picture. The triangles of the menu only glow over it.
vec3 tri(vec2 p, float size, float speed, float seed) {
	vec2 q = vec2(p.x, p.y + t * speed);
	vec2 i = floor(q / size);
	float r = hash(i + seed);
	vec2 c = (i + vec2(0.3 + 0.4 * r, 0.55)) * size;
	vec2 d = (q - c) / (size * (0.22 + 0.24 * hash(i + seed + 4.0)));
	return vec3(max(abs(d.x) * 1.732 - d.y, d.y * 2.0) - 1.0, r, 0.0);
}
float height(vec2 p) {
	return 0.0;
}
Ground ground(vec2 p, float h) {
	vec2 uv = vec2((p.x + 28.0) / 456.0, 0.0614 + (p.y - 46.0) / 200.0 * 0.8772);
	vec3 pic = texture(face, clamp(uv, 0.0, 1.0)).rgb * step(46.0, p.y) * step(p.y, 246.0);
	vec3 a = tri(p, 62.0, 6.0, 1.0);
	Ground g;
	g.col = pic * 0.85;
	g.glow = vec3(1.0, 0.4, 0.67) * smoothstep(0.1, 0.0, abs(a.x)) * (0.02 + 0.12 * beat);
	g.wet = 0.0;
	g.amb = 0.62;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
