shader_type canvas_item;
#include "res://scripts/arenes/common.gdshaderinc"
// Moonshot: a moon made of light, its satellites, and a rocket that always leaves on time.
float height(vec2 p) { return 0.0; }
Ground ground(vec2 p, float h) {
	Ground g = dark_glass(vec3(0.09, 0.12, 0.22));
	vec2 i = floor(p / 7.0);
	g.glow = vec3(0.6, 0.8, 1.0) * step(0.93, hash(i)) * smoothstep(1.0, 0.3, distance(p, (i + 0.5) * 7.0)) * (0.2 + 0.3 * sin(t + hash(i + 3.0) * 50.0));
	vec2 q = (p - vec2(262.0, 146.0)) / 84.0;
	float r2 = dot(q, q);
	if (r2 < 1.0) {
		q = spin(q, 0.35);
		float z = sqrt(1.0 - dot(q, q));
		float lon = atan(q.x, z) + t * 0.22;
		float lat = asin(clamp(q.y, -1.0, 1.0));
		float a = abs(fract(lon / TAU2 * 16.0) - 0.5) * 2.0;
		float b = abs(fract(lat / TAU2 * 16.0) - 0.5) * 2.0;
		float dark = noise(vec2(lon * 2.2, lat * 3.0) + 5.0);
		g.glow = vec3(0.05, 0.09, 0.2) * (0.5 + z) + vec3(0.25, 0.6, 1.0) * (smoothstep(0.86, 1.0, a) * cos(lat) + smoothstep(0.88, 1.0, b)) * (0.1 + 0.32 * z) * (0.6 + 0.6 * beat);
		g.glow += vec3(0.4, 0.75, 1.0) * smoothstep(0.55, 0.75, dark) * 0.16 * z;
	}
	g.glow += vec3(0.45, 0.8, 1.0) * neon((sqrt(r2) - 1.0) * 84.0, 0.8) * (0.4 + 0.25 * beat);
	for (int k = 0; k < 3; k++) { // satellites, in front and behind
		float f = float(k);
		float a = t * (0.5 + 0.17 * f) + f * 2.1;
		vec2 at = vec2(262.0, 146.0) + spin(vec2(cos(a) * (112.0 + 16.0 * f), sin(a) * 24.0), 0.5 - 0.5 * f);
		float seen = sin(a) > 0.0 || length(at - vec2(262.0, 146.0)) > 84.0 ? 1.0 : 0.0;
		vec2 o = spin(p - at, a);
		g.glow += vec3(0.5, 0.85, 1.0) * seen * (neon(rbox(o, vec2(2.5), 0.5), 0.5) + neon(rbox(vec2(abs(o.x) - 7.5, o.y), vec2(3.0, 1.8), 0.2), 0.3)) * 0.4;
	}
	float u = fract(t / 6.5); // the rocket
	float go = u * u * 560.0;
	vec2 dir = normalize(vec2(1.0, -0.42));
	vec2 o = p - (vec2(-20.0, 236.0) + dir * go);
	o = vec2(dot(o, dir), dot(o, vec2(-dir.y, dir.x)));
	float body = max(abs(o.y) - 3.6 * sqrt(max(0.0, 1.0 - pow(max(0.0, o.x + 2.0) / 11.0, 2.0))), abs(o.x) - 9.0);
	float fin = max(abs(o.x + 7.0) - 2.5, abs(o.y) - 6.5 - (o.x + 7.0) * -0.6);
	float fire = smoothstep(4.0, 0.0, abs(o.y) + (-o.x - 9.0) * 0.06) * step(o.x, -9.0) * exp((o.x + 9.0) / 34.0);
	g.glow += vec3(0.85, 0.95, 1.0) * neon(min(body, fin), 0.5) * 0.5 + vec3(0.35, 0.65, 1.0) * fire * (0.6 + 0.3 * noise(vec2(o.x * 0.3 + t * 30.0, o.y)));
	return g;
}
#include "res://scripts/arenes/lit.gdshaderinc"
