shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// The herd, at full speed under a neon sun, in the Andes.
float height(vec2 p) { return 0.0; }
float ridge(float x, float size, float tall, float seed) { // mountains in steps, like the old patterns
	x += seed * 97.0;
	float k = abs(fract(x / size) - 0.5) * 2.0;
	return floor(k * 9.0) / 9.0 * tall * (0.6 + 0.4 * hash(vec2(floor(x / size + 0.5), seed)));
}
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.13, 0.1, 0.24));
	float k = clamp((p.y - 46.0) / 170.0, 0.0, 1.0);
	g.glow = mix(vec3(0.03, 0.02, 0.12), vec3(0.3, 0.05, 0.26), k * k);
	float d = distance(p, vec2(200.0, 128.0));
	float cut = step(clamp((p.y - 112.0) / 90.0, 0.0, 0.7), fract((p.y - t * 4.0) / 10.0));
	g.glow = mix(g.glow, mix(vec3(1.0, 0.8, 0.25), vec3(1.0, 0.2, 0.55), clamp((p.y - 70.0) / 110.0, 0.0, 1.0)) * (0.36 + 0.12 * beat), step(d, 58.0) * cut);
	float far = 196.0 - ridge(p.x + t * 5.0, 104.0, 72.0, 1.0);
	g.glow = mix(g.glow, vec3(0.05, 0.02, 0.14), step(far, p.y));
	g.glow += vec3(0.45, 0.4, 1.0) * neon(p.y - far, 0.5) * 0.3;
	float near = 208.0 - ridge(p.x + t * 14.0, 66.0, 40.0, 2.0);
	g.glow = mix(g.glow, vec3(0.06, 0.01, 0.1), step(near, p.y));
	g.glow += vec3(0.15, 0.85, 1.0) * neon(p.y - near, 0.6) * 0.38;
	if (p.y > 208.0) { // the track, and its pattern in lights
		float z = p.y - 208.0;
		vec2 led = floor(vec2(p.x + t * 46.0, p.y) / 3.0);
		float zig = abs(mod(led.x, 12.0) - 6.0) - mod(led.y, 7.0);
		vec2 f = fract(vec2(p.x + t * 46.0, p.y) / 3.0) - 0.5;
		vec3 c = abs(zig) < 1.0 ? vec3(1.0, 0.35, 0.6) : (abs(zig - 3.0) < 1.0 ? vec3(1.0, 0.72, 0.25) : vec3(0.12, 0.16, 0.45));
		g.glow = c * smoothstep(0.5, 0.2, length(f)) * 0.3 * smoothstep(0.0, 6.0, z);
	}
	g.glow += vec3(1.0, 0.4, 0.75) * neon(p.y - 208.0, 0.5) * 0.4;
	for (int i = 0; i < 6; i++) { // the llamas
		float f = float(i);
		float x = mod(f * 88.0 + t * (30.0 + 4.0 * mod(f, 3.0)), 530.0) - 60.0;
		float jump = abs(sin(t * 5.0 + f * 1.3));
		vec2 q = spin(p - vec2(x, 192.0 - jump * 11.0), 0.16 * cos(t * 5.0 + f * 1.3));
		vec3 c = cycle(f * 0.17);
		g.glow = mix(g.glow, vec3(0.04, 0.02, 0.09), sprite(q, 36.0));
		g.glow += c * sprite_line(q, 36.0) * 0.8;
	}
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
