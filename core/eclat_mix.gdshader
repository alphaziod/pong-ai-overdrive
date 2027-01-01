shader_type canvas_item;
// Direct port of reference-2/maquette-arcade/eclat.js:15-24 (mix pass).

uniform sampler2D T : filter_linear, repeat_disable;
uniform sampler2D A : filter_linear, repeat_disable;
uniform sampler2D B : filter_linear, repeat_disable;
uniform vec4 R[8];
uniform vec3 L[3];
uniform vec3 C[3];
uniform sampler2D G : filter_linear, repeat_disable; // LUMIERE MAX: the traced light, and the shadows in its alpha
uniform sampler2D K : filter_linear, repeat_disable; // what is drawn over the floor
uniform float rays = 0.0;
uniform float heat = 0.0;
uniform float split = 0.0;
uniform float t = 0.0;
uniform vec2 rows = vec2(46.0, 247.0); // the field: the whole height once Claude has turned it

const vec2 S = vec2(456.0, 256.0);
const float SIDE = 28.0;

void fragment() {
	// Godot UV.y=0 is top (equivalent to WebGL 1.0 - v.y).
	vec2 p = UV * S - vec2(SIDE, 0.0);
	vec2 o = vec2(0.0);
	float court = step(rows.x, p.y) * step(p.y, rows.y);
	for (int i = 0; i < 8; i++) {
		vec2 e = p - R[i].xy;
		float d = length(e) + 0.01;
		float w = (d - R[i].z) / 9.0;
		o -= (e / d) * exp(-w * w) * R[i].w;
	}
	o.x += sin(p.y * 0.16 + t * 6.0) * sin(p.y * 0.05 - t * 2.0) * heat * court * smoothstep(34.0, 70.0, p.x) * smoothstep(366.0, 330.0, p.x);
	vec2 u = clamp((vec2(p.x + SIDE, p.y) + o) / S, vec2(0.0), vec2(1.0));
	vec2 s = vec2(split + length(o) * 0.12, 0.0) / S;
	vec3 c = vec3(
		texture(T, clamp(u + s, vec2(0.0), vec2(1.0))).r,
		texture(T, u).g,
		texture(T, clamp(u - s, vec2(0.0), vec2(1.0))).b
	);
	if (rays > 0.0) {
		vec4 g = texture(G, u);
		float ground = court * (1.0 - smoothstep(0.1, 0.6, texture(K, u).a)) * rays; // the drawings keep their colours
		vec3 light = g.rgb * 0.9;
		light = light / (1.0 + max(light.r, max(light.g, light.b)) * 1.1); // never as bright as the ball
		// Intentional (owner): light touch. The ball, the paddles and the tricks must read as well as without the option.
		c = mix(c, c * mix(0.72, 1.0, smoothstep(0.0, 1.0, g.a)) + light * (0.09 + c * 0.75), ground);
	}
	for (int i = 0; i < 3; i++) {
		vec2 e = p - L[i].xy;
		float f = exp(-dot(e, e) / 2600.0) * L[i].z * court;
		c += c * C[i] * f * 1.5 + C[i] * f * 0.05;
	}
	c += texture(A, u).rgb * 0.42 + texture(B, u).rgb * 0.66;
	vec2 z = UV - 0.5;
	c *= 1.0 - dot(z, z) * 0.55;
	COLOR = vec4(c, 1.0);
}
