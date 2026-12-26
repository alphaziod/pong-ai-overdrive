shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// A record of light. The bars around it are the song, more or less.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.15, 0.1, 0.09));
	vec2 q = p - MID;
	float d = length(q);
	float a = atan(q.y, q.x);
	vec3 hot = vec3(1.0, 0.5, 0.18);
	vec3 pink = vec3(1.0, 0.25, 0.55);
	float n = floor((a / TAU2 + 0.5) * 72.0);
	float side = abs(n - 35.5); // the same on both sides
	float up = noise(vec2(side * 0.55, t * 3.2)) * 0.6 + noise(vec2(side * 1.7, t * 6.0)) * 0.4;
	float tall = 8.0 + (34.0 + 26.0 * beat) * up * up * 1.5;
	float slot = abs(fract((a / TAU2 + 0.5) * 72.0) - 0.5);
	float bar = step(slot, 0.3) * step(66.0, d) * step(d, 66.0 + tall) * step(0.28, fract(d / 4.0));
	g.glow = mix(hot, pink, clamp((d - 66.0) / 50.0, 0.0, 1.0)) * bar * 0.52;
	float groove = smoothstep(0.8, 0.2, abs(fract(d / 4.6) - 0.5) * 4.6);
	float gleam = pow(abs(cos(a - t * 0.8)), 14.0) + 0.6 * pow(abs(cos(a - t * 0.8 + 1.1)), 22.0);
	g.glow += mix(hot, pink, 0.5 + 0.5 * sin(a + t)) * groove * step(26.0, d) * step(d, 60.0) * (0.07 + 0.38 * gleam);
	g.glow += hot * (neon(d - 62.0, 1.0) * 0.6 + neon(d - 24.0, 0.8) * 0.5);
	g.glow += hot * step(d, 23.0) * step(0.0, sin((a - t * 0.8) * 8.0)) * step(4.0, d) * 0.16;
	g.glow += vec3(1.0, 0.9, 0.8) * inside(d - 2.0) * 0.6;
	for (int k = 0; k < 3; k++) { // the sound leaves on both sides
		float f = float(k);
		float x = abs(p.x - 200.0);
		float swing = (sin(x * 0.075 - t * 5.0 + f * 1.1) * 0.6 + sin(x * 0.19 - t * 8.0 + f) * 0.4) * (9.0 + 7.0 * f + 16.0 * beat);
		g.glow += mix(hot, pink, f * 0.5) * neon(p.y - 146.0 - swing * smoothstep(120.0, 190.0, x), 0.6) * smoothstep(118.0, 150.0, x) * (0.5 - 0.13 * f);
	}
	vec2 arm = vec2(278.0, 72.0); // the arm follows the groove
	vec2 tip = MID + vec2(cos(-0.5 + 0.05 * sin(t * 0.3)), sin(-0.5 + 0.05 * sin(t * 0.3))) * 50.0;
	g.glow += vec3(1.0, 0.85, 0.7) * (neon(seg(p, arm, tip), 0.9) * 0.45 + neon(distance(p, arm) - 6.0, 0.8) * 0.45);
	g.glow += pink * max(0.0, waves(p, 60.0, 3.5)) * 0.3;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
