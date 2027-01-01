shader_type canvas_item;
// The body under a circle of the skin: a disc in the colour of the combo, lit from above, with a soft halo.
// The skin's own circle is almost see-through: over the room it looked flat and grey (owner).
// The rectangle is 1.6 times the circle. COLOR is the colour of the combo.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 1.6;
	float r = length(q);
	float px = max(fwidth(r), 1e-4);
	float disc = 1.0 - smoothstep(0.95 - px, 0.95 + px, r);
	float ball = sqrt(max(0.0, 1.0 - r * r)); // the relief of a ball
	float light = clamp(dot(normalize(vec3(q, ball + 0.35)), normalize(vec3(-0.35, -0.75, 0.75))), 0.0, 1.0);
	vec3 rich = clamp(mix(vec3(dot(tint.rgb, vec3(0.3, 0.59, 0.11))), tint.rgb, 2.1), 0.0, 1.0); // the skin's colours are pale
	vec3 body = rich * (0.12 + 0.72 * light * light) + vec3(0.02, 0.02, 0.05);
	body *= mix(1.0, 0.45, smoothstep(0.62, 0.9, r)); // the shadow of the white ring
	body += rich * 0.25 * smoothstep(0.55, 0.0, length((q - vec2(0.0, 0.62)) * vec2(0.9, 1.6))); // light that comes back from below
	float halo = pow(clamp(1.0 - (r - 0.95) / 0.65, 0.0, 1.0), 2.5) * 0.42 * (1.0 - disc);
	COLOR = vec4(mix(rich, body, disc), (disc * 0.94 + halo) * tint.a);
}
