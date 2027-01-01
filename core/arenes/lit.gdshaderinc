// Shadow of a paddle: it stands between the ball and this point.
float shade(vec2 p, vec2 from, float x, float y, float half_len) {
	float s = (x - from.x) / (abs(p.x - from.x) < 0.01 ? 0.01 : p.x - from.x);
	if (s <= 0.0 || s >= 1.0) { return 1.0; }
	return smoothstep(half_len - 2.0, half_len + 3.0, abs(mix(from.y, p.y, s) - y));
}
float bar_light(vec2 p, float x, float y, float half_len) {
	vec2 d = vec2(p.x - x, max(0.0, abs(p.y - y) - half_len));
	return 1.0 / (1.0 + dot(d, d) / 160.0);
}

void fragment() {
	vec2 s = vec2(UV.x * 456.0 - 28.0, area.x + UV.y * area.y);
	vec2 p = vec2(dot(turn_x, vec3(s, 1.0)), dot(turn_y, vec3(s, 1.0)));
	float h = height(p);
	vec3 n = normalize(vec3(h - height(p + vec2(0.7, 0.0)), h - height(p + vec2(0.0, 0.7)), 0.7));
	Ground g = ground(p, h);
	vec3 light = vec3(g.amb * 1.35) * (0.75 + 0.5 * dot(n, vec3(-0.35, -0.5, 0.79)));
	vec3 shine = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (balls[i].z <= 0.0) { continue; }
		vec3 to = vec3(balls[i].xy - p, 15.0);
		float d2 = dot(to.xy, to.xy);
		vec3 l = normalize(to);
		vec3 c = mix(mix(vec3(0.78, 0.95, 1.0), tint * 1.25, 0.4), vec3(1.0, 0.66, 0.28), balls[i].w) * balls[i].z; // takes the mood of the room
		c *= shade(p, balls[i].xy, bars_x.x, bars.x, bars.y) * shade(p, balls[i].xy, bars_x.y, bars.z, bars.w);
		light += c * max(0.0, dot(n, l)) * 1.5 / (1.0 + d2 / 1500.0);
		shine += c * pow(max(0.0, dot(n, normalize(l + vec3(0.0, 0.0, 1.0)))), mix(12.0, 60.0, g.wet)) * g.wet * 0.5 / (1.0 + d2 / 5200.0);
	}
#ifdef CHEAP
	light = floor(light * 4.0 + 0.5) / 4.0; // the free plan: three shades, no more
#endif
	light += vec3(0.24, 0.9, 0.6) * bar_light(p, bars_x.x, bars.x, bars.y) * 0.4;
	light += tint * bar_light(p, bars_x.y, bars.z, bars.w) * 0.5;
	vec3 c = g.col * light + g.glow + shine;
	float low = min(p.y - 46.0, 246.0 - p.y); // the field is dug in: the edges are in the shade
	bool turned = abs(turn_x.y) > 0.0001;
	c *= area.y > 200.0 && !turned ? 1.0 : 0.45 + 0.55 * smoothstep(0.0, 26.0, low);
	c = turned && low < 0.0 ? vec3(0.02, 0.02, 0.035) : c; // nothing around a turned field
	c = mix(c, c * vec3(1.25, 0.72, 0.68), rage * 0.6);
	float top = max(c.r, max(c.g, c.b)); // never as bright as the ball
	c *= 0.5 * (1.0 - exp(-top / 0.5)) / max(top, 0.0001);
	COLOR = vec4(c, 1.0);
}
