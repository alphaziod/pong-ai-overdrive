shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The slaughterhouse: tiles drowned in blood, it runs to the middle and shivers with the bass. Hooks swing above.
float level() { return 0.47 + 0.035 * beat + 0.1 * rage + 0.05 * fury; }
float base(vec2 p) { return fbm(p * 0.021 + 3.0) - 0.12 * logo(p, 92.0); }
float height(vec2 p) {
	float dry = tile(p + vec2(6.0, 2.0), vec2(22.0, 22.0), 0.8) * 1.3 + noise(p * 0.5) * 0.25;
	float deep = smoothstep(0.0, 0.05, level() - base(p));
	vec2 q = p - vec2(200.0, 146.0);
	float run = noise(vec2(atan(q.y, q.x) * 5.0, length(q) * 0.09 + t * 0.7)) * 0.8 + noise(p * 0.12 - t * 0.35) * 0.9;
	return mix(dry, 1.2 + run + waves(p, 75.0, 3.4) * 1.5 + noise(p * 0.3 + t) * beat * 0.7, deep);
}
float hook(vec2 p, float x) {
	vec2 q = p - vec2(x + sin(t * 0.8 + x) * 9.0 * (p.y - 40.0) / 100.0, 46.0);
	float len = 52.0 + fract(x * 0.37) * 38.0;
	float chain = step(abs(q.x), 1.2 + 0.8 * step(3.0, mod(q.y, 6.0))) * step(q.y, len);
	vec2 c = q - vec2(5.0, len + 5.0);
	return max(chain, step(abs(length(c) - 6.0), 1.4) * step(-2.0, c.y));
}
Ground ground(vec2 p, float h) {
	float edge = level() - base(p);
	float deep = smoothstep(0.0, 0.05, edge);
	float dirt = smoothstep(-0.13, 0.0, edge) * (0.5 + 0.5 * noise(p * 0.35));
	vec3 dry = mix(vec3(0.3, 0.25, 0.27), vec3(0.42, 0.03, 0.05), dirt) * (0.75 + 0.3 * hash(floor((p + vec2(6.0, 2.0)) / 22.0)));
	Ground g;
	g.col = mix(dry, vec3(0.62, 0.02, 0.05), deep);
	g.glow = vec3(0.16, 0.0, 0.015) * deep * (0.35 + 0.5 * beat) + vec3(0.3, 0.02, 0.02) * marks(p, 16.0, 0.35) * 0.5;
	g.wet = mix(0.15, 1.0, deep);
	g.amb = 0.3;
	g.col *= 1.0 - 0.55 * max(max(hook(p, 52.0), hook(p, 118.0)), max(hook(p, 281.0), hook(p, 347.0)));
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
