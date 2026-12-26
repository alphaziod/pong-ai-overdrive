shader_type canvas_item;
// Hunyuan's hole in the world. COLOR.rgb: its edge. COLOR.a: how open it is.
// The rectangle is 1.5 times the hole. Dark inside: the ball stays the brightest thing on the field.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 1.5;
	float r = length(q);
	float a = atan(q.y, q.x);
	float size = max(0.02, tint.a * (0.94 + 0.05 * sin(a * 5.0 + TIME * 2.6) + 0.035 * sin(a * 8.0 - TIME * 4.1)));
	float u = r / size;
	float px = max(fwidth(u), 1e-3);
	float hole = 1.0 - smoothstep(1.0 - px, 1.0 + px, u);
	float arms = 0.5 + 0.5 * sin(a * 3.0 + 5.0 / (u + 0.3) - TIME * 4.5); // it turns towards the middle
	arms = arms * arms * arms * smoothstep(0.12, 0.85, u);
	vec2 cell = vec2(floor((a + 3.1416 + TIME * 0.5 + 1.2 / (u + 0.3)) * 5.0), floor(u * 7.0 + TIME * 1.4));
	float star = step(0.9, fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5)) * smoothstep(0.15, 0.6, u);
	vec3 inside = vec3(0.012, 0.012, 0.045) + tint.rgb * (0.42 * arms + 0.3 * star);
	float edge = exp(-abs(u - 1.0) * 15.0);
	float halo = pow(clamp(1.0 - (u - 1.0) / 0.5, 0.0, 1.0), 2.0) * 0.3 * (1.0 - hole);
	float seen = smoothstep(0.03, 0.2, tint.a);
	COLOR = vec4(mix(tint.rgb, inside, hole * (1.0 - edge)), max(max(hole * 0.95, edge * 0.95), halo) * seen);
}
