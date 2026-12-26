shader_type canvas_item;
// The body of an osu slider, drawn in one piece like in osu!: a thin border, then a see-through track that is
// lighter towards the middle. Bends and ends are really round, and the layers never add up.
uniform vec2 pts[64];
uniform int n = 2;
uniform vec4 box; // x, y, w, h: where the rectangle is, in the units of the points
uniform float wide = 31.0;
uniform vec4 border = vec4(0.353, 0.412, 0.518, 1.0);

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	float d = 1e9;
	for (int i = 1; i < n; i++) {
		vec2 a = pts[i - 1];
		vec2 ab = pts[i] - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		d = min(d, distance(p, a + ab * t));
	}
	float px = max(length(vec2(dFdx(p.x), dFdy(p.y))) * 0.7, 1e-4);
	float r = wide * 0.5;
	float inside = 1.0 - smoothstep(r - px, r + px, d);
	float edge = smoothstep(r - 1.8 - px, r - 1.8 + px, d);
	float m = clamp(1.0 - d / (r - 1.6), 0.0, 1.0);
	vec3 track = (vec3(1.0, 5.0, 15.0) + m * vec3(34.0, 36.0, 40.0)) / 255.0;
	float a = mix(0.78, 1.0, edge) * inside;
	if (a < 0.002) {
		discard;
	}
	COLOR = vec4(mix(track, border.rgb, edge), a * COLOR.a);
}
