shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A black hole that swallows the internet: letters spiral in, and never come out.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.1, 0.11, 0.14));
	vec2 q = p - MID;
	float d = length(q);
	float a = atan(q.y, q.x);
	vec2 far = q * (1.0 - 1500.0 / (d * d + 1500.0));
	vec2 net = abs(fract(far / 30.0 + 0.5) - 0.5) * 30.0;
	g.glow = vec3(0.4, 0.5, 0.85) * (neon(net.x, 0.35) + neon(net.y, 0.35)) * 0.1;
	float turns = 34.0;
	vec2 s = vec2(a / TAU2 * turns + log(d + 1.0) * 5.0, log(d + 1.0) * 9.0 + t * (0.9 + 0.6 * fury));
	s.x = mod(s.x, turns);
	vec2 c = floor(s);
	float on = step(0.6, hash(c));
	float letter = glyph(fract(s) * vec2(4.6, 7.0) - 0.7, hash(c + floor(t * 1.5 + hash(c) * 9.0) * 0.1));
	vec3 col = hash(c + 5.0) > 0.86 ? vec3(1.0, 0.3, 0.6) : (hash(c + 5.0) > 0.72 ? vec3(0.3, 1.0, 0.6) : vec3(0.75, 0.82, 1.0));
	g.glow += col * letter * on * smoothstep(34.0, 80.0, d) * smoothstep(260.0, 120.0, d) * 0.3;
	float disc = exp(-pow(abs((d - 38.0) / (6.0 + 5.0 * beat)), 2.0));
	float swirl = 0.4 + 0.6 * noise(vec2(cos(a + t * 1.6 - d * 0.06) * 3.0, sin(a + t * 1.6 - d * 0.06) * 3.0));
	g.glow += mix(vec3(0.8, 0.88, 1.0), vec3(1.0, 0.45, 0.3), rage) * disc * swirl * 0.7;
	float beam = exp(-q.y * q.y / 7.0) * smoothstep(150.0, 30.0, abs(q.x));
	g.glow += vec3(0.65, 0.75, 1.0) * beam * (0.3 + 0.2 * beat);
	float hole = smoothstep(24.0, 28.0, d);
	g.col *= hole;
	g.glow = g.glow * hole + vec3(0.9, 0.95, 1.0) * neon(d - 27.0, 0.6) * 0.4;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
