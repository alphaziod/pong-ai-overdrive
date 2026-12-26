shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The menu: a city at night over a wet road. The mouse is the lamp.
const float LOW = 212.0;
float tower(vec2 p, float k) { // height of the building, in rows
	float w = 15.0 + k * 6.0;
	float i = floor((p.x + 60.0 + k * 31.0) / w);
	return LOW - (92.0 - 25.0 * k) * (0.3 + 0.7 * hash(vec2(i, k * 7.0 + 2.0)));
}
vec4 city(vec2 p) { // colour, and how near the building is
	vec4 c = vec4(0.0);
	for (int n = 0; n < 3; n++) {
		float k = float(n);
		float w = 15.0 + k * 6.0;
		float x = p.x + 60.0 + k * 31.0;
		float i = floor(x / w);
		if (p.y < tower(p, k) || mod(x, w) < 1.0) { continue; }
		c = vec4(mix(vec3(0.17, 0.12, 0.38), vec3(0.05, 0.05, 0.14), k * 0.5), 0.0);
		vec2 q = vec2(mod(x, w) - 1.0, p.y - tower(p, k));
		vec2 cell = floor(q / vec2(3.5, 5.0));
		vec2 f = fract(q / vec2(3.5, 5.0));
		float r = hash(vec2(i * 13.0 + cell.x, cell.y + k * 50.0));
		float on = step(0.66, r) * step(0.3, f.x) * step(0.35, f.y) * step(4.0, q.y) * step(q.x, w - 3.0);
		on *= 0.62 + 0.38 * sin(t * (0.35 + 0.5 * fract(r * 31.0)) + r * 200.0); // people come and go
		on *= 1.0 + 0.9 * beat * clamp(1.0 - (LOW - p.y) / 70.0, 0.0, 1.0); // the music lights the streets
		vec3 neon = r > 0.93 ? vec3(0.2, 0.85, 1.0) : (r > 0.86 ? vec3(1.0, 0.3, 0.65) : vec3(1.0, 0.74, 0.42));
		c.rgb += neon * on * (0.36 + 0.24 * k);
		c.rgb += (hash(vec2(i, k)) > 0.5 ? vec3(0.15, 0.6, 0.8) : vec3(0.8, 0.2, 0.5)) * step(q.y, 1.0) * 0.65;
		c.a = 1.0 + k;
	}
	return c;
}
vec3 sky(vec2 p) {
	float k = clamp(p.y / LOW, 0.0, 1.0);
	vec3 c = mix(vec3(0.02, 0.025, 0.08), vec3(0.17, 0.06, 0.26), k * k);
	c += vec3(0.3, 0.1, 0.36) * smoothstep(0.45, 0.8, fbm(p * vec2(0.008, 0.018) + vec2(t * 0.012, 0.0))) * 0.35;
	vec2 i = floor(p / 6.0);
	return c + vec3(0.7, 0.8, 1.0) * step(0.982, hash(i)) * step(distance(p, (i + 0.5) * 6.0), 0.7) * (0.25 + 0.3 * sin(t + hash(i + 1.0) * 60.0)) * (1.0 - k);
}
vec3 traffic(vec2 p) { // three lanes of flying cars, slow, with their lights
	vec3 c = vec3(0.0);
	for (int n = 0; n < 3; n++) {
		float k = float(n);
		float x = p.x * (n == 1 ? -1.0 : 1.0) - t * (13.0 + 6.0 * k) + k * 61.0;
		float i = floor(x / 118.0);
		float d = x - i * 118.0 - 30.0 - 70.0 * hash(vec2(i, k + 4.0));
		float y = p.y - (92.0 + 30.0 * k + 3.0 * sin(x * 0.013 + t * 0.2 + k * 2.0));
		vec3 hue = n == 0 ? vec3(0.3, 0.85, 1.0) : (n == 1 ? vec3(1.0, 0.35, 0.6) : vec3(1.0, 0.75, 0.4));
		float tail = smoothstep(-20.0, 0.0, d) * step(d, 0.0) * smoothstep(1.1, 0.2, abs(y));
		float head = smoothstep(2.0, 0.4, length(vec2(d, y)));
		c += (hue * tail * tail * 0.55 + mix(hue, vec3(1.0), 0.6) * head * 0.8) * step(0.4, hash(vec2(i * 3.0 + 1.0, k)));
	}
	return c;
}
float height(vec2 p) {
	if (p.y >= LOW) { return noise(vec2(p.x * 0.09, (p.y - LOW) * 0.6 - t * 0.5)) * 1.6 + noise(p * 1.1) * 0.35; }
	return city(p).a * 1.6;
}
Ground ground(vec2 p, float h) {
	Ground g;
	g.wet = 0.0;
	g.amb = 0.0;
	if (p.y < LOW) {
		vec4 c = city(p);
		g.glow = c.a > 0.0 ? c.rgb : sky(p);
		if (c.a < 1.5) { g.glow += traffic(p); } // in front of the far towers, behind the near ones
		g.col = vec3(0.26, 0.22, 0.42) * min(1.0, c.a);
		return g;
	}
	float d = p.y - LOW;
	vec2 up = vec2(p.x + (h - 1.0) * (1.5 + d * 0.16), LOW - d * 2.2 + (h - 1.0) * 4.0);
	vec4 c = city(up);
	g.glow = (c.a > 0.0 ? c.rgb * 0.62 : sky(up) * 0.5) * (1.0 - 0.3 * d / 44.0);
	if (c.a < 1.5) { g.glow += traffic(up) * 0.4; }
	g.glow += mix(vec3(0.15, 0.7, 0.9), vec3(0.95, 0.25, 0.6), clamp(p.x / 400.0, 0.0, 1.0)) * exp(-d * 0.2) * (0.16 + 0.2 * beat);
	float row = fract(log(d + 3.0) * 5.0 - t * 0.35);
	g.glow += vec3(0.4, 0.2, 0.65) * (smoothstep(0.1, 0.0, row) + smoothstep(0.05, 0.0, abs(fract((p.x - 200.0) / (13.0 + d * 0.95)) - 0.5) - 0.455)) * 0.12;
	g.col = vec3(0.2, 0.17, 0.32);
	g.wet = 0.9;
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
