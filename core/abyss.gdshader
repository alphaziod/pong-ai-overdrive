shader_type canvas_item;
// DeepSeek's lantern: the arena is dark, except around the lure and, faintly, around the balls.
uniform vec2 lamp = vec2(228.0, 134.0);
uniform float reach = 90.0;
uniform vec2 paddles;
uniform float night = 0.0;
uniform vec2 balls[4];
uniform float seen = 0.36; // Intentional (owner): the ball is almost hidden
uniform int ball_count = 0;

void fragment() {
	vec2 p = vec2(UV.x * 456.0, 46.0 + UV.y * 200.0);
	float lit = 1.0 - smoothstep(reach * 0.5, reach, distance(p, lamp));
	for (int i = 0; i < ball_count; i++) {
		lit = max(lit, seen * (1.0 - smoothstep(4.0, 13.0, distance(p, balls[i]))));
	}
	if (paddles.x > 0.0) {
		// Just enough scattered blue to pick out a contour in the distance.
		lit = max(lit,.052);
		vec2 q = abs(p - (p.x < 228.0 ? vec2(13.,paddles.x) : vec2(443.,paddles.y)));
		lit = max(lit, .126 * (1.-smoothstep(3.,7.,q.x)) * (1.-smoothstep(12.,23.,q.y)));
	}
	COLOR = vec4(0.004, 0.012, 0.04, night * (1.0 - lit));
}
