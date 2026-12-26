shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Crows under the moon. Each one is followed by what it was a moment ago.
float height(vec2 p) { return 0.0; }
float tri(vec2 p, vec2 a, vec2 b, vec2 c) { // inside is negative, whatever the order of the corners
	vec2 e0 = b - a;
	vec2 e1 = c - b;
	vec2 e2 = a - c;
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 v0 = p - a;
	vec2 v1 = p - b;
	vec2 v2 = p - c;
	float d = min(min(seg(p, a, b), seg(p, b, c)), seg(p, c, a));
	float k = min(min(s * (v0.x * e0.y - v0.y * e0.x), s * (v1.x * e1.y - v1.y * e1.x)), s * (v2.x * e2.y - v2.y * e2.x));
	return k > 0.0 ? -d : d;
}
float crow(vec2 q, float flap) { // flies to the left, one wide wing on each side
	float up = sin(flap) * 13.0 + 3.0;
	float d = length(q * vec2(0.42, 1.0)) - 3.4;
	d = min(d, length(q - vec2(-8.5, -1.5)) - 3.0);
	d = min(d, tri(q, vec2(-10.5, -3.0), vec2(-10.5, 0.4), vec2(-16.0, -0.4)));
	d = min(d, tri(q, vec2(5.0, -1.0), vec2(15.0, -2.5), vec2(14.0, 4.0)));
	d = min(d, tri(q, vec2(-6.0, -1.0), vec2(6.0, -0.5), vec2(5.0, -up)));
	d = min(d, tri(q, vec2(-4.0, -up * 0.55), vec2(5.0, -up * 0.3), vec2(15.0, -up * 1.35)));
	return d;
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.1, 0.09, 0.2));
	vec3 v = vec3(0.56, 0.48, 1.0);
	g.glow = mix(vec3(0.02, 0.015, 0.07), vec3(0.09, 0.04, 0.16), clamp((p.y - 60.0) / 190.0, 0.0, 1.0));
	vec2 s = floor(p / 9.0);
	g.glow += vec3(0.8, 0.8, 1.0) * step(0.965, hash(s)) * smoothstep(1.2, 0.3, length(fract(p / 9.0) * 9.0 - 4.5)) * (0.25 + 0.25 * sin(t * 2.0 + hash(s + 2.0) * 40.0));
	vec2 m = p - vec2(200.0, 132.0);
	float moon = length(m);
	float inner = inside(moon - 56.0);
	g.glow = mix(g.glow, vec3(0.13, 0.1, 0.27) * (0.8 + 0.5 * fbm(m * 0.045 + 4.0)), inner);
	g.glow += vec3(0.72, 0.66, 1.0) * neon(moon - 56.0, 1.0) * (0.5 + 0.25 * beat);
	for (int k = 1; k < 4; k++) { // the moon also has echoes
		g.glow += v * neon(moon - 56.0 - mod(t * 9.0 + float(k) * 20.0, 60.0), 0.5) * 0.2 * (1.0 - mod(t * 9.0 + float(k) * 20.0, 60.0) / 60.0);
	}
	g.glow += v * sprite_line(m, 70.0) * 0.2;
	for (int k = 0; k < 4; k++) {
		float f = float(k);
		for (int e = 3; e >= 0; e--) { // the oldest memory first
			float w = t - float(e) * 0.42;
			vec2 at = vec2(470.0 - mod(w * (26.0 + 7.0 * hash(vec2(f, 3.0))) + f * 137.0, 540.0), 76.0 + 34.0 * f + sin(w * 0.8 + f * 2.0) * 13.0);
			vec2 q = (p - at) / (0.95 + 0.25 * hash(vec2(f, 8.0)));
			if (abs(q.x) > 28.0 || abs(q.y) > 30.0) { continue; }
			float d = crow(q, w * 7.0 + f * 1.3);
			float a = e == 0 ? 1.0 : 0.3 / float(e);
			g.glow = mix(g.glow, vec3(0.015, 0.01, 0.04), inside(d) * (e == 0 ? 1.0 : 0.0));
			g.glow += mix(vec3(0.75, 0.68, 1.0), vec3(1.0, 0.35, 0.75), float(e) / 3.0) * neon(d, 0.6) * 0.75 * a;
		}
	}
	for (int k = 0; k < 2; k++) { // wires
		float f = float(k);
		float x = p.x / 228.0 - 0.12;
		float y = 218.0 + 11.0 * f - 9.0 * pow(abs(fract(x + 0.5) * 2.0 - 1.0), 2.0) + waves(p, 70.0, 6.0) * 1.5;
		g.glow += v * neon(p.y - y, 0.5) * 0.3;
	}
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
