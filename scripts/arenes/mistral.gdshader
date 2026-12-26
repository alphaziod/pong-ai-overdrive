shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Le Chat, on the roofs, in front of a sun made of pixels. His eyes never leave the ball.
float height(vec2 p) { return 0.0; }
float roof(float x) { return 214.0 - 14.0 * step(0.5, hash(vec2(floor(x / 38.0), 3.0))) + 6.0 * step(0.6, hash(vec2(floor(x / 19.0), 8.0))); }
float cat(vec2 q, float w) { // looks to the right
	float d = rbox(q, vec2(21.0, 8.0), 7.5);
	d = min(d, length(q - vec2(24.0, -11.0)) - 8.5);
	for (int k = 0; k < 2; k++) { // ears
		vec2 e = q - vec2(19.5 + 9.0 * float(k), -20.0);
		d = min(d, max(abs(e.x) * 1.5 + e.y * 0.7 - 1.5, -e.y - 5.0 + 0.0 * w));
		d = min(d, max(abs(e.x) - 2.8 - e.y * 0.5, abs(e.y) - 4.5));
	}
	for (int k = 0; k < 4; k++) { // paws
		float f = float(k);
		float x = -16.0 + 10.5 * f;
		d = min(d, seg(q, vec2(x, 5.0), vec2(x + sin(w + f * 1.7) * 5.0, 17.0 - max(0.0, cos(w + f * 1.7)) * 3.0)) - 2.0);
	}
	vec2 a = vec2(-20.0, -3.0);
	for (int k = 1; k < 6; k++) { // tail
		float f = float(k);
		vec2 b = vec2(-20.0 - f * 4.2 + 1.5 * f * sin(t * 1.4), -3.0 - f * 5.0 + sin(t * 2.0 + f * 0.8) * f * 0.9);
		d = min(d, seg(q, a, b) - 1.9);
		a = b;
	}
	return d;
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.2, 0.1, 0.07));
	float k = clamp((p.y - 46.0) / 170.0, 0.0, 1.0);
	g.glow = mix(vec3(0.1, 0.02, 0.1), vec3(0.34, 0.09, 0.03), k);
	vec2 px = floor(p / 5.0) * 5.0 + 2.5;
	float sun = distance(px, vec2(200.0, 140.0));
	float cut = step(0.3 + 0.35 * k, fract((p.y - t * 5.0) / 17.0));
	float band = floor((px.y - 72.0) / 27.0) / 5.0;
	g.glow = mix(g.glow, mix(vec3(1.0, 0.8, 0.15), vec3(1.0, 0.14, 0.05), clamp(band, 0.0, 1.0)) * (0.34 + 0.12 * beat), step(sun, 72.0) * cut);
	float y = floor(p.y / 7.0); // the wind
	float gust = smoothstep(0.93, 1.0, sin((p.x - t * (120.0 + 90.0 * hash(vec2(y, 1.0)))) * 0.012 + hash(vec2(y, 2.0)) * 40.0));
	g.glow += vec3(1.0, 0.65, 0.25) * gust * step(0.7, hash(vec2(y, 5.0))) * smoothstep(0.9, 0.3, abs(p.y - (y + 0.5) * 7.0)) * 0.4;
	float r = roof(p.x);
	float town = step(r, p.y);
	vec2 w = floor(p / vec2(6.0, 7.0));
	g.glow = mix(g.glow, vec3(0.05, 0.015, 0.05) + vec3(1.0, 0.6, 0.2) * step(0.72, hash(w)) * step(0.35, fract(p.x / 6.0)) * step(0.4, fract(p.y / 7.0)) * 0.25, town);
	g.glow += vec3(1.0, 0.45, 0.12) * neon(p.y - r, 0.6) * (0.4 + 0.25 * beat);
	float lap = t * 24.0 / 520.0;
	float dir = mod(floor(lap), 2.0) < 1.0 ? 1.0 : -1.0;
	vec2 at = vec2(mix(-60.0, 460.0, dir > 0.0 ? fract(lap) : 1.0 - fract(lap)), 180.0);
	vec2 q = (p - at) * vec2(dir, 1.0);
	float c = cat(q, t * 6.0);
	g.glow = mix(g.glow, vec3(0.03, 0.01, 0.03), inside(c));
	g.glow += vec3(1.0, 0.62, 0.15) * neon(c, 0.6) * 0.62;
	vec2 look = normalize(balls[0].xy - at + vec2(0.01)) * vec2(dir, 1.0) * 1.3;
	for (int e = 0; e < 2; e++) {
		vec2 o = q - vec2(21.5 + 6.5 * float(e), -12.0);
		g.glow += vec3(0.6, 1.0, 0.35) * smoothstep(2.6, 1.8, length(o)) * smoothstep(0.6, 1.2, length(o - look)) * 0.8 * step(0.06, fract(t * 0.21));
	}
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
