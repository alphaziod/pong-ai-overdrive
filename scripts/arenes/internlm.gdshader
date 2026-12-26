shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The intern wired it alone. Two portals, sparks, and nobody knows what the red one does.
float height(vec2 p) { return 0.0; }
vec3 track(vec2 p) {
	vec2 s = p / 16.0;
	vec2 i = floor(s);
	vec2 f = fract(s) - 0.5;
	float r = hash(i);
	float d = r < 0.42 ? abs(f.y) : (r < 0.72 ? abs(f.x) : abs(length(f - 0.5 * sign(vec2(r - 0.86, fract(r * 7.0) - 0.5))) - 0.5));
	return vec3(d * 16.0, step(0.9, hash(i + 6.0)) * step(length(f), 0.4), r);
}
vec3 portal(vec2 p, vec2 at, vec3 c) {
	vec2 q = (p - at) / vec2(0.62, 1.0);
	float d = length(q);
	float a = atan(q.y, q.x);
	float swirl = smoothstep(0.35, 0.0, abs(fract(a / TAU2 * 3.0 + d * 0.06 - t * 0.9) - 0.5)) * step(d, 25.0) * smoothstep(2.0, 24.0, d);
	return c * (neon(d - 26.0 - sin(a * 5.0 + t * 4.0) * 0.8, 1.2) * 0.8 + swirl * 0.25);
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.07, 0.13, 0.11));
	vec3 k = track(p);
	vec3 mint = vec3(0.25, 1.0, 0.65);
	float run = smoothstep(0.9, 1.0, sin(p.x * 0.045 + p.y * 0.03 - t * 3.0 + k.z * 1.7));
	g.glow = mint * (smoothstep(1.1, 0.4, k.x) * 0.11 + neon(k.x, 0.6) * run * (0.35 + 0.3 * beat));
	g.glow += vec3(1.0, 0.7, 0.3) * k.y * neon(length(fract(p / 16.0) * 16.0 - 8.0) - 3.5, 0.6) * 0.4;
	vec2 i = floor(p / vec2(92.0, 67.0));
	vec2 q = mod(p, vec2(92.0, 67.0)) - vec2(46.0, 33.0);
	if (hash(i + 11.0) > 0.5) { // chips
		float d = rbox(q, vec2(17.0, 11.0), 1.5);
		g.glow = mix(g.glow, vec3(0.01, 0.03, 0.025), inside(d));
		g.glow += mint * neon(d, 0.7) * 0.4;
		float leg = step(fract(q.x / 6.0), 0.3) * step(abs(q.x), 16.0) * step(11.0, abs(q.y)) * step(abs(q.y), 15.0);
		g.glow += mint * leg * 0.3;
		g.glow += mint * glyph((q + vec2(9.0, 5.0) - vec2(floor((q.x + 9.0) / 7.0) * 7.0, 0.0)) / 1.8, i.x + floor((q.x + 9.0) / 7.0) + floor(t * 1.2 + hash(i))) * step(abs(q.x), 9.5) * 0.35;
	}
	vec2 A = vec2(88.0, 176.0 + sin(t * 0.7) * 6.0);
	vec2 B = vec2(312.0, 112.0 + cos(t * 0.8) * 6.0);
	g.glow += portal(p, A, vec3(0.2, 0.8, 1.0)) + portal(p, B, vec3(1.0, 0.55, 0.15));
	for (int n = 0; n < 3; n++) { // what goes into one comes out of the other
		float u = fract(t * 0.28 + float(n) / 3.0);
		vec2 at = u < 0.5 ? mix(vec2(-34.0, 176.0), A, u * 2.0) : mix(B, vec2(440.0, 90.0), u * 2.0 - 1.0);
		vec2 o = spin(p - at, t * 2.0 + float(n));
		float small = u < 0.5 ? smoothstep(1.0, 0.86, u * 2.0) : smoothstep(0.0, 0.14, u * 2.0 - 1.0);
		g.glow += vec3(0.95, 0.95, 1.0) * neon(rbox(o, vec2(5.0) * small, 1.0), 0.6) * small * 0.6;
	}
	float w = floor(t * 1.4); // a bad solder
	vec2 z = vec2(40.0 + 320.0 * hash(vec2(w, 1.0)), 60.0 + 170.0 * hash(vec2(w, 2.0)));
	vec2 o = p - z;
	float life = fract(t * 1.4);
	float ray = step(0.55, hash(vec2(floor((atan(o.y, o.x) + 3.15) * 4.0), w)));
	g.glow += vec3(1.0, 0.75, 0.3) * ray * exp(-pow(abs(length(o) - life * 20.0) / 3.0, 2.0)) * (1.0 - life) * 0.7;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
