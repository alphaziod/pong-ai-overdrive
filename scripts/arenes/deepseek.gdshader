shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The abyss: silt, four thousand metres of dark, and something huge passing under the field.
vec2 beast() { return vec2(560.0 - mod(t * 11.0, 760.0), 150.0 + sin(t * 0.21) * 34.0); }
float height(vec2 p) {
	float a = sin(p.y * 0.42 + fbm(p * 0.03) * 13.0) * 0.5 + 0.5;
	return a * 0.75 + fbm(p * 0.09) * 2.4 - logo(p, 96.0) * 0.9;
}
float snow(vec2 p, float size, float speed) {
	vec2 q = p + vec2(sin(t * 0.4 + p.y * 0.03) * 6.0, -t * speed);
	vec2 i = floor(q / size);
	vec2 o = (vec2(hash(i), hash(i + 9.0)) * 0.8 + 0.1) * size;
	return step(distance(mod(q, size), o), 0.75) * step(0.45, hash(i + 3.0));
}
Ground ground(vec2 p, float h) {
	Ground g;
	g.col = mix(vec3(0.1, 0.2, 0.42), vec3(0.24, 0.42, 0.62), h * 0.35);
	vec2 b = p - beast();
	b.y += sin(b.x * 0.03 + t * 0.8) * 7.0;
	float body = 1.0 - smoothstep(0.72, 1.0, length(b / vec2(118.0 - b.x * 0.22, 40.0)));
	g.col *= 1.0 - 0.72 * body;
	float eye = length((b + vec2(74.0, 4.0)) / vec2(8.0, 5.0 * (0.25 + 0.75 * smoothstep(-0.6, 0.2, sin(t * 0.33)))));
	g.glow = vec3(0.55, 0.75, 1.0) * 0.2 * (1.0 - smoothstep(0.55, 1.0, eye)) * smoothstep(0.1, 0.45, length((b + vec2(74.0, 4.0)) / vec2(3.0, 9.0)));
	float lit = near_ball(p, 62.0);
	g.glow += vec3(0.05, 0.13, 0.24) * lit * lit; // the water itself
	g.glow += vec3(0.5, 0.75, 1.0) * (snow(p, 26.0, 5.0) * 0.5 + snow(p + 40.0, 41.0, 9.0)) * (0.1 + 0.5 * lit);
	g.glow += vec3(0.24, 0.0, 0.03) * smoothstep(0.6, 0.85, fbm(p * 0.016 + vec2(t * 0.02, -t * 0.012))) * (0.35 + 0.5 * rage);
	g.wet = 0.2;
	g.amb = 0.15 + 0.03 * beat;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
