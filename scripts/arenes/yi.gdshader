shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Yo-yos of neon. They go down, they come back, always. Like the ball.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.07, 0.16, 0.1));
	vec3 lime = vec3(0.1, 1.0, 0.3);
	for (int k = 0; k < 6; k++) {
		float f = float(k);
		float x = 8.0 + 77.0 * f + sin(t * 0.7 + f * 1.9) * 7.0;
		float u = t * (0.42 + 0.09 * hash(vec2(f, 2.0))) + hash(vec2(f, 7.0));
		float down = pow(abs(sin(u * 3.1416)), 0.75);
		float y = 62.0 + down * (118.0 + 40.0 * hash(vec2(f, 4.0)));
		float big = 11.0 + 5.0 * hash(vec2(f, 9.0));
		vec3 c = mix(lime, cycle(f * 0.21 + 0.1), 0.55 * step(0.5, fract(f * 0.5 + 0.1)));
		vec2 q = p - vec2(x, y);
		float cord = abs(p.x - x - sin(p.y * 0.09 - t * 5.0) * 1.2 * (1.0 - down)) ;
		g.glow += c * smoothstep(1.0, 0.2, cord) * step(p.y, y - big) * 0.3;
		float d = length(q);
		g.glow = mix(g.glow, vec3(0.01, 0.05, 0.02), inside(d - big));
		g.glow += c * (neon(d - big, 0.9) * 0.75 + neon(d - big * 0.42, 0.6) * 0.5);
		vec2 r = spin(q, u * 26.0); // it spins with the cord
		float spoke = min(abs(r.x), abs(r.y));
		g.glow += c * smoothstep(0.9, 0.2, spoke) * step(big * 0.46, d) * step(d, big * 0.86) * 0.45;
		for (int e = 1; e < 4; e++) { // where it was
			float was = 62.0 + pow(abs(sin((u - float(e) * 0.035) * 3.1416)), 0.75) * (118.0 + 40.0 * hash(vec2(f, 4.0)));
			g.glow += c * neon(distance(p, vec2(x, was)) - big, 0.5) * (0.16 - 0.04 * float(e));
		}
	}
	vec2 o = p - MID;
	o = spin(o + vec2(0.0, 100.0), sin(t * 0.9) * 0.16) - vec2(0.0, 100.0); // the logo swings
	g.glow += lime * sprite_line(o, 92.0) * (0.24 + 0.2 * beat);
	g.glow += lime * max(0.0, waves(p, 60.0, 3.5)) * 0.35;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
