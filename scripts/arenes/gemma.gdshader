shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The home screen of a phone nobody charges. The little robot watches the ball.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.09, 0.12, 0.2));
	vec3 blue = vec3(0.3, 0.62, 1.0);
	vec3 droid = vec3(0.24, 0.95, 0.55);
	float die = 0.8 + 0.2 * step(0.05, fract(t * 0.21)) - 0.15 * rage;
	float flow = sin(p.x * 0.013 + sin(p.y * 0.021 + t * 0.25) * 2.0 + t * 0.16); // wallpaper
	g.glow = mix(vec3(0.02, 0.05, 0.16), vec3(0.09, 0.03, 0.17), 0.5 + 0.5 * flow);
	g.glow += cycle(p.x * 0.0016 + t * 0.03) * neon(flow * 26.0, 0.7) * 0.16;
	vec2 cell = vec2(floor((p.x + 28.0) / 57.0), floor((p.y - 64.0) / 41.0)); // the apps
	vec2 q = vec2(fract((p.x + 28.0) / 57.0) * 57.0 - 28.5, fract((p.y - 64.0) / 41.0) * 41.0 - 20.5);
	float free_mid = step(1.6, abs(cell.x - 3.5));
	if (cell.y >= 0.0 && cell.y < 4.0 && free_mid > 0.5) {
		float r = hash(cell + 2.0);
		vec3 c = r < 0.3 ? droid : cycle(r * 1.7 + 0.2);
		float pop = 1.0 + 0.1 * beat * step(0.7, fract(r * 9.0));
		float d = rbox(q / pop, vec2(12.0), 5.0);
		g.glow = mix(g.glow, c * 0.07, inside(d));
		g.glow += c * neon(d, 0.7) * 0.45;
		float kind = floor(r * 5.99);
		float s = kind < 1.0 ? length(q) - 5.0 : (kind < 2.0 ? rbox(q, vec2(6.5, 4.5), 1.0) : (kind < 3.0 ? max(abs(q.y) * 0.9 - (5.0 - q.x) * 0.5, -q.x - 4.0) : (kind < 4.0 ? rbox(spin(q, 0.785), vec2(4.5), 0.8) : min(seg(q, vec2(-5.0, -2.0), vec2(0.0, 3.0)), seg(q, vec2(0.0, 3.0), vec2(5.0, -2.0))) - 0.6)));
		g.glow += c * neon(s, 0.5) * 0.5;
		if (hash(cell + floor(t * 0.2)) > 0.72) { g.glow += vec3(1.0, 0.25, 0.35) * inside(length(q - vec2(11.0, -11.0)) - 3.6) * 0.9; } // unread
	}
	vec2 m = p - vec2(200.0, 158.0); // the robot
	m.y += sin(t * 1.1) * 2.0;
	float head = max(length(m) - 40.0, m.y);
	for (int k = 0; k < 2; k++) {
		float s = float(k) * 2.0 - 1.0;
		head = min(head, seg(m, vec2(19.0 * s, -34.0), vec2(27.0 * s, -48.0)) - 1.4);
	}
	g.glow = mix(g.glow, droid * 0.05, inside(head));
	g.glow += droid * neon(head, 1.0) * (0.62 + 0.25 * beat);
	vec2 look = normalize(balls[0].xy - vec2(200.0, 142.0) + vec2(0.01)) * 2.0;
	for (int k = 0; k < 2; k++) {
		vec2 e = m - vec2(float(k) * 32.0 - 16.0, -18.0);
		g.glow += vec3(0.85, 1.0, 0.92) * inside(length(e) - 4.6) * smoothstep(1.4, 2.2, length(e - look)) * 0.85 * step(0.04, fract(t * 0.17));
	}
	float body = rbox(m - vec2(0.0, 25.0), vec2(40.0, 20.0), 7.0);
	g.glow += droid * neon(body, 1.0) * 0.4;
	float turn = floor(t * 0.14); // a notification comes down
	float life = fract(t * 0.14) * 7.1;
	float y = mix(30.0, 72.0, smoothstep(0.0, 0.5, life) * smoothstep(3.6, 3.1, life));
	vec2 n = p - vec2(200.0, y);
	float note = rbox(n, vec2(78.0, 9.0), 5.0);
	g.glow = mix(g.glow, vec3(0.05, 0.07, 0.13), inside(note));
	g.glow += blue * neon(note, 0.7) * 0.5;
	float col = floor((n.x + 62.0) / 7.0);
	g.glow += vec3(0.75, 0.85, 1.0) * glyph((n - vec2(col * 7.0 - 62.0, -4.0)) / 1.6, col + turn * 31.0) * step(0.0, col) * step(col, 17.0) * step(0.18, hash(vec2(col, turn))) * 0.45;
	vec2 cr = cells(p * 0.017 + noise(p * 0.05) * 0.25 + 31.0); // the glass is broken, and shines
	g.glow += cycle(p.x * 0.006 + p.y * 0.009 + t * 0.05) * (1.0 - smoothstep(0.004, 0.018, cr.x)) * 0.3;
	g.glow *= die;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
