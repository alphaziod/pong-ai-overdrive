shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The warehouse at night. Belts, a laser, and drones that lose nothing. Almost.
float height(vec2 p) { return 0.0; }
float parcel(vec2 q, float s, out float inner) {
	float d = rbox(q, vec2(s * 1.2, s), 1.5);
	float smile = abs(length(q - vec2(0.0, -s * 0.55)) - s * 0.85);
	inner = (smoothstep(0.9, 0.3, smile) * step(s * 0.05, q.y) * step(abs(q.x), s * 0.6) + smoothstep(0.8, 0.2, abs(q.y + s * 0.62)) * 0.6) * step(d, -1.0);
	return d;
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.13, 0.1, 0.18));
	vec3 amber = vec3(1.0, 0.56, 0.16);
	vec3 violet = vec3(0.6, 0.32, 1.0);
	vec2 shelf = vec2(fract((p.x + 28.0) / 38.0) * 38.0, fract((p.y - 46.0) / 25.0) * 25.0); // shelves, far behind
	vec2 cell = vec2(floor((p.x + 28.0) / 38.0), floor((p.y - 46.0) / 25.0));
	g.glow = violet * (smoothstep(0.8, 0.2, abs(shelf.y - 24.0)) + smoothstep(0.8, 0.2, abs(shelf.x - 1.0))) * 0.1;
	float stock = rbox(shelf - vec2(19.0, 17.0), vec2(7.0 + 5.0 * hash(cell), 6.0), 1.0);
	g.glow += mix(violet, amber, hash(cell + 3.0)) * neon(stock, 0.4) * step(0.35, hash(cell + 9.0)) * 0.1;
	for (int k = 0; k < 2; k++) { // belts
		float dir = k == 0 ? 1.0 : -1.0;
		float y = k == 0 ? 104.0 : 214.0;
		float x = p.x - t * 30.0 * dir;
		g.glow += amber * (neon(p.y - y, 0.7) + neon(p.y - y - 9.0, 0.7) * 0.6) * 0.42;
		g.glow += amber * smoothstep(0.9, 0.3, abs(fract(x / 13.0) - 0.5) * 13.0) * step(y, p.y) * step(p.y, y + 9.0) * 0.3;
		float n = floor(x / 78.0);
		float s = 9.0 + 5.0 * hash(vec2(n, 2.0 + dir));
		float mark;
		float d = parcel(vec2(fract(x / 78.0) * 78.0 - 39.0, p.y - y + s + 1.0), s, mark);
		float here = step(0.25, hash(vec2(n, 6.0 + dir)));
		vec3 c = mix(amber, vec3(1.0, 0.3, 0.55), step(0.8, hash(vec2(n, 13.0))));
		g.glow = mix(g.glow, vec3(0.05, 0.025, 0.02), inside(d) * here);
		g.glow += c * (neon(d, 0.8) * 0.62 + mark * 0.5) * here;
	}
	for (int k = 0; k < 2; k++) { // drones
		float f = float(k);
		float go = fract(t * 0.055 + f * 0.5);
		vec2 at = vec2(mix(-60.0, 460.0, k == 0 ? go : 1.0 - go), 140.0 + f * 24.0 + sin(t * 1.6 + f * 3.0) * 7.0);
		vec2 q = p - at;
		float mark;
		float d = parcel(q - vec2(0.0, 13.0), 7.0, mark);
		vec3 c = vec3(0.35, 0.85, 1.0);
		g.glow += amber * (neon(d, 0.6) * 0.6 + mark * 0.4);
		float ship = min(rbox(q, vec2(9.0, 3.0), 2.5), seg(q, vec2(-15.0, -3.0), vec2(15.0, -3.0)) - 0.6);
		g.glow += c * neon(ship, 0.7) * 0.6;
		for (int w = 0; w < 2; w++) { // rotors
			vec2 e = q - vec2(float(w) * 30.0 - 15.0, -6.0);
			g.glow += c * neon(length(e * vec2(1.0, 4.0)) - 8.0 * abs(sin(t * 23.0 + f)), 0.7) * 0.35;
		}
		g.glow += vec3(1.0, 0.2, 0.3) * inside(length(q - vec2(0.0, -4.0)) - 1.4) * step(0.5, fract(t * 1.7 + f * 0.5)) * 0.9;
	}
	float beam = 200.0 + 205.0 * sin(t * 0.45);
	g.glow += vec3(1.0, 0.2, 0.42) * neon(p.x - beam, 0.6) * (0.35 + 0.3 * beat);
	g.glow += vec3(1.0, 0.2, 0.42) * exp(-abs(p.x - beam) / 16.0) * 0.07;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
