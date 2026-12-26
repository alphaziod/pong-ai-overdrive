shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The Google graveyard at night: every stone is a product, and they come back.
float height(vec2 p) { return 0.0; }
vec3 four(float k) {
	k = mod(floor(k), 4.0);
	return k < 1.0 ? vec3(0.27, 0.55, 1.0) : (k < 2.0 ? vec3(1.0, 0.3, 0.28) : (k < 3.0 ? vec3(1.0, 0.76, 0.2) : vec3(0.25, 0.9, 0.45)));
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.11, 0.11, 0.2));
	float up = clamp((p.y - 46.0) / 170.0, 0.0, 1.0);
	float sky = fbm(vec2(p.x * 0.008 - t * 0.03, p.y * 0.02));
	g.glow = mix(vec3(0.2, 0.45, 1.0), vec3(0.85, 0.35, 0.75), clamp(p.x / 400.0, 0.0, 1.0)) * smoothstep(0.35, 0.8, sky) * (1.0 - up * 0.6) * 0.17;
	for (int k = 0; k < 7; k++) { // the sparkles
		float f = float(k);
		float turn = floor(t * 0.35 + f * 0.147);
		float open = pow(sin(fract(t * 0.35 + f * 0.147) * 3.1416), 2.0);
		vec2 at = vec2(8.0 + 384.0 * hash(vec2(f, turn)), 60.0 + 84.0 * hash(vec2(turn, f)));
		g.glow += mix(vec3(0.45, 0.65, 1.0), vec3(0.95, 0.5, 0.75), hash(vec2(f, 2.0))) * star4(p - at, 2.0 + 13.0 * open) * open * 0.5;
	}
	g.glow += vec3(0.4, 0.5, 1.0) * neon(p.y - 222.0 - 3.0 * sin(p.x * 0.03), 0.5) * 0.28;
	for (int layer = 0; layer < 2; layer++) {
		float L = float(layer);
		float step_x = 48.0 + 14.0 * L;
		float i = floor((p.x + 28.0 + L * 20.0) / step_x);
		float cx = (i + 0.5) * step_x - 28.0 - L * 20.0;
		float base = 206.0 + 18.0 * L;
		vec2 size = vec2(11.0 + 4.0 * L, 15.0 + 5.0 * L);
		vec2 q = p - vec2(cx, base - size.y);
		float lean = (hash(vec2(i, L)) - 0.5) * 0.24;
		q = spin(q, lean);
		float d = max(rbox(q - vec2(0.0, 4.0), size + vec2(0.0, 4.0), size.x * 0.95), q.y - size.y);
		vec3 c = four(hash(vec2(i, L + 5.0)) * 4.0);
		g.glow = mix(g.glow, vec3(0.03, 0.03, 0.07), inside(d) * 0.9);
		g.glow += c * neon(d, 0.6) * (0.24 + 0.16 * L + 0.2 * beat);
		g.glow += c * star4(q + vec2(0.0, 4.0), 6.0 + 2.0 * L) * 0.35 + c * step(abs(q.x), 6.0) * step(abs(q.y - 7.0), 0.6) * 0.25;
		float turn = t * 0.13 + hash(vec2(i, L + 9.0)); // its ghost
		float u = fract(turn);
		vec2 o = p - vec2(cx + sin(t * 1.5 + i) * 6.0, base - 20.0 - u * 130.0);
		float gh = min(length(o) - 7.0, max(abs(o.x) - 7.0, abs(o.y - 4.0) - 5.0 - 1.3 * sin(o.x * 1.35 + t * 5.0)));
		float eyes = step(length(vec2(abs(o.x) - 2.6, o.y)), 1.4);
		g.glow += c * (neon(gh, 0.5) * 0.42 + inside(gh) * 0.08) * (1.0 - eyes) * smoothstep(0.0, 0.15, u) * smoothstep(1.0, 0.5, u) * step(0.45, hash(vec2(floor(turn), i)));
	}
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
