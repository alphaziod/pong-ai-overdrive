shader_type canvas_item;
render_mode unshaded;
uniform float approach = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float t = TIME * 0.32;
	vec3 cyan = vec3(0.055, 0.85, 0.94);
	vec3 pink = vec3(1.0, 0.18, 0.54);
	vec3 tint = mix(cyan, pink, smoothstep(-0.65, 0.65, p.x));
	vec3 col = vec3(0.012, 0.012, 0.057);
	col += tint * 0.22 * exp(-4.0 * length(vec2(abs(p.x) - 0.53, p.y * 1.9)));
	vec2 space = p * 33.0 / (1.0 + 0.05 * sin(t));
	float seed = fract(sin(dot(floor(space), vec2(67.5, 23.8))) * 5147.37);
	vec2 spark = abs(fract(space) - 0.5);
	col += tint * step(0.85, seed) * step(max(spark.x, spark.y), 0.028)
		* (0.45 + 0.35 * sin(t * 8.0 + seed * 120.0));
	float depth = max(0.01, p.y - 0.132);
	vec2 floor_uv = vec2(p.x * 2.45, 0.83) / depth + vec2(0, -t * 3.0);
	vec2 d = abs(fract(floor_uv - 0.5) - 0.5) / max(fwidth(floor_uv), vec2(0.001));
	float grid = 1.0 - smoothstep(0.4, 1.5, min(d.x, d.y));
	col += (grid * tint * 0.48 + vec3(0.04, 0.01, 0.10)) * smoothstep(0.065, 0.26, depth);
	col *= 1.0 - 0.52 * dot(p, p);
	// The vanishing point follows Claude's projected position on the Z axis.
	vec2 ray = p + vec2(5.33, 0.08) / (28.0 - 18.0 * approach);
	float lane = floor(atan(ray.y, ray.x + 0.0001) * 28.0);
	float hash = fract(sin(lane * 7.8) * 898.15);
	float pulse = fract(length(ray) - approach * 1.65 + hash);
	float streak = step(0.81, hash) * smoothstep(0.78, 1.0, pulse);
	col += vec3(1.0, 0.52, 0.25) * streak * sin(approach * 3.14159) * 0.7;
	COLOR = vec4(col, COLOR.a);
}
