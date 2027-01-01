shader_type canvas_item;
// The page of the web version around the game (index.html): plain dark page, rounded corners, two soft glows.
// background #04050f; border-radius 10px; box-shadow 0 0 80px #35e0ff2e, 0 0 160px #ff3fa424. One unit = about 4.5 CSS px.
uniform vec4 move = vec4(0.0, 0.0, 1.0, 0.0); // same shake as the game: push x, push y, zoom, turn
uniform vec4 box = vec4(0.0, 0.0, 456.0, 256.0); // the game on screen: x, y, w, h

float shadow(float d, float sigma) {
	return 1.0 - smoothstep(-2.0 * sigma, 2.0 * sigma, d);
}

void fragment() {
	vec2 p = UV * vec2(456.0, 256.0) - box.xy - box.zw * 0.5 - move.xy;
	p = vec2(p.x * cos(move.w) + p.y * sin(move.w), p.y * cos(move.w) - p.x * sin(move.w)) / move.z;
	vec2 q = abs(p) - box.zw * 0.5 + 2.2;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 2.2;
	vec3 c = mix(vec3(0.0157, 0.0196, 0.0588), vec3(1.0, 0.247, 0.643), 0.141 * shadow(d, 17.8));
	c = mix(c, vec3(0.208, 0.878, 1.0), 0.18 * shadow(d, 8.9));
	COLOR = vec4(c, smoothstep(-0.12, 0.12, d));
}
