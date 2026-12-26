shader_type canvas_item;
// LUMIERE MAX: 2D ray tracing. Each point of the floor throws rays through what is drawn on the field.
// rgb: the light it receives from everything that shines. a: how much of the light of the balls reaches it.
// Intentional (owner): an option, never needed to play. The balls stay the brightest thing on the field.
uniform sampler2D S : filter_linear, repeat_disable; // the field without its floor: colour x alpha, alpha = what stops a ray
uniform sampler2D F : filter_linear, repeat_disable; // the floor: its neon tubes shine too
uniform vec2 f_area = vec2(46.0, 200.0);
uniform vec2 rows = vec2(46.0, 246.0);
uniform vec4 balls[4]; // x, y in the picture, strength, 1 when smashed

const vec2 SIZE = vec2(456.0, 256.0);
const int RAYS = 20;
const int STEPS = 15;
const float TAU2 = 6.2831853;

float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

float lit(vec2 p, vec2 to, float r, float side) { // 1 when nothing stands between the point and the ball
	vec2 way = to - p;
	float len = length(way);
	way += vec2(-way.y, way.x) / max(len, 1.0) * side * 11.0; // the ball is not a point: the edge of a shadow is soft
	len = length(way);
	float far = len - 9.0;
	if (far <= 0.0) { return 1.0; }
	way /= len;
	float open = 1.0;
	for (int i = 0; i < 18; i++) {
		float d = (float(i) + r) / 18.0 * far;
		float a = textureLod(S, (p + way * d) / SIZE, 0.0).a;
		open *= 1.0 - 0.75 * smoothstep(0.55, 0.95, a) * smoothstep(0.0, 5.0, d);
	}
	return open;
}

void fragment() {
	vec2 p = UV * SIZE;
	if (p.y < rows.x || p.y > rows.y) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		float r = ign(FRAGCOORD.xy);
		vec3 sum = vec3(0.0);
		for (int k = 0; k < RAYS; k++) {
			float a = (float(k) + r) / float(RAYS) * TAU2;
			vec2 way = vec2(cos(a), sin(a));
			float open = 1.0;
			float d = 2.0 + 2.0 * fract(r * 7.0 + float(k) * 0.618);
			for (int i = 0; i < STEPS; i++) {
				vec2 q = p + way * d;
				if (q.x < 0.0 || q.x > SIZE.x || q.y < rows.x || q.y > rows.y) { break; }
				vec4 s = textureLod(S, q / SIZE, 0.0);
				vec3 tube = max(textureLod(F, vec2(q.x / SIZE.x, (q.y - f_area.x) / f_area.y), 0.0).rgb - 0.14, vec3(0.0));
				sum += open * (s.rgb * 2.6 + tube * 0.36) / (1.0 + d * d / 5200.0);
				open *= 1.0 - 0.85 * smoothstep(0.35, 0.95, s.a);
				if (open < 0.03) { break; }
				d *= 1.29;
			}
		}
		sum /= float(RAYS);
		float all = 0.02;
		float got = 0.02;
		for (int i = 0; i < 4; i++) {
			if (balls[i].z <= 0.0) { continue; }
			vec2 e = p - balls[i].xy;
			float w = balls[i].z / (1.0 + dot(e, e) / 1500.0);
			all += w;
			got += w * lit(p, balls[i].xy, r, fract(r * 13.0 + 0.37) - 0.5);
		}
		COLOR = vec4(sum, got / all);
	}
}
