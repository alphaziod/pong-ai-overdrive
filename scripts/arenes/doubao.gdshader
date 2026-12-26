shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The endless feed: glass cards go by, and by, and by.
vec4 card(vec2 p) {
	float col = floor((p.x + 28.0) / 57.0);
	float y = p.y + t * (7.0 + 5.0 * hash(vec2(col, 2.0))) * (mod(col, 2.0) < 1.0 ? 1.0 : -1.0);
	vec2 q = vec2(mod(p.x + 28.0, 57.0) - 28.5, mod(y, 76.0) - 38.0);
	vec2 d = abs(q) - vec2(20.0, 30.0);
	float r = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 5.0;
	return vec4(r, q, hash(vec2(col, floor(y / 76.0))));
}
float height(vec2 p) { return smoothstep(0.8, -0.8, card(p).x) * 2.0; }
Ground ground(vec2 p, float h) {
	vec4 c = card(p);
	float on = smoothstep(0.6, -0.6, c.x);
	vec3 a = mix(vec3(0.21, 0.89, 0.75), vec3(0.29, 0.36, 1.0), c.w);
	vec3 b = mix(vec3(0.29, 0.36, 1.0), vec3(0.8, 0.42, 1.0), fract(c.w * 7.0));
	vec3 pic = mix(a, b, clamp(0.5 + c.z / 50.0 + 0.2 * sin(c.y * 0.1 + c.w * 30.0), 0.0, 1.0));
	Ground g;
	g.col = mix(vec3(0.09, 0.07, 0.2), pic * 0.5, on);
	float play = step(abs(c.z), 6.0 - (c.y + 3.0) * 0.65) * step(-3.0, c.y);
	float likes = step(abs(c.z - 25.0), 0.8) * step(-16.0, c.y) * step(c.y, -16.0 + 30.0 * c.w);
	g.glow = vec3(0.8, 0.85, 1.0) * on * (play * 0.13 + likes * 0.24) + pic * on * 0.06 * beat;
	g.wet = 0.6 * on;
	g.amb = 0.28;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
