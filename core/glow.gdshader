shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform vec4 rings[4];
uniform vec3 lights[3];
uniform vec3 light_colors[3];
uniform float heat = 0.0;
uniform float split = 0.0;
uniform float time_sec = 0.0;

const vec2 LOGICAL = vec2(456.0, 256.0);
const float SIDE = 28.0;

vec3 bright_lod(vec2 uv, float lod) {
	vec3 c = textureLod(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)), lod).rgb;
	float m = max(c.r, max(c.g, c.b));
	float l = min(c.r, min(c.g, c.b));
	float k = smoothstep(0.45, 0.95, m) * (0.45 + 0.55 * (m - l));
	float top_fade = uv.y < 0.17 ? 0.35 : 1.0;
	return c * k * top_fade;
}

void fragment() {
	vec2 p = UV * LOGICAL - vec2(SIDE, 0.0);
	float court = step(46.0, p.y) * step(p.y, 247.0);
	vec2 offset = vec2(0.0);

	// Expanding shockwave rings from impacts (eclat.js).
	for (int i = 0; i < 4; i++) {
		if (rings[i].w > 0.001) {
			vec2 e = p - rings[i].xy;
			float d = length(e) + 0.01;
			float w = (d - rings[i].z) / 9.0;
			offset -= (e / d) * exp(-w * w) * rings[i].w;
		}
	}

	// Phase 2 court heat shimmer.
	if (heat > 0.001) {
		offset.x += sin(p.y * 0.16 + time_sec * 6.0) * sin(p.y * 0.05 - time_sec * 2.0) * heat * court * smoothstep(34.0, 70.0, p.x) * smoothstep(366.0, 330.0, p.x);
	}

	vec2 texel = 1.0 / LOGICAL;
	vec2 u = clamp(SCREEN_UV + offset * texel, vec2(0.0), vec2(1.0));
	float split_px = (split * court + length(offset) * 0.12);
	vec2 s = vec2(split_px * texel.x, 0.0);

	vec3 c = vec3(
		texture(screen_texture, clamp(u + s, vec2(0.0), vec2(1.0))).r,
		texture(screen_texture, u).g,
		texture(screen_texture, clamp(u - s, vec2(0.0), vec2(1.0))).b
	);

	// Dynamic ball light over the court (eclat.js).
	for (int i = 0; i < 3; i++) {
		if (lights[i].z > 0.001) {
			vec2 e = p - lights[i].xy;
			float f = exp(-dot(e, e) / 2600.0) * lights[i].z * court;
			c += c * light_colors[i] * f * 1.5 + light_colors[i] * f * 0.06;
		}
	}

	// Two-scale smooth mipmap bloom matching eclat.js (A + B), no sharp ghosts.
	vec2 d1 = texel * 1.8;
	vec3 bloom_a = (
		bright_lod(u, 1.8) * 0.4 +
		bright_lod(u + vec2(d1.x, d1.y), 2.0) * 0.15 +
		bright_lod(u + vec2(-d1.x, d1.y), 2.0) * 0.15 +
		bright_lod(u + vec2(d1.x, -d1.y), 2.0) * 0.15 +
		bright_lod(u + vec2(-d1.x, -d1.y), 2.0) * 0.15
	);

	vec2 d2 = texel * 4.5;
	vec3 bloom_b = (
		bright_lod(u, 3.6) * 0.4 +
		bright_lod(u + vec2(d2.x, 0.0), 3.6) * 0.15 +
		bright_lod(u - vec2(d2.x, 0.0), 3.6) * 0.15 +
		bright_lod(u + vec2(0.0, d2.y), 3.6) * 0.15 +
		bright_lod(u - vec2(0.0, d2.y), 3.6) * 0.15
	);

	c += bloom_a * 0.42 + bloom_b * 0.66;

	// Subtle vignette (eclat.js).
	vec2 z = SCREEN_UV - 0.5;
	c *= 1.0 - dot(z, z) * 0.55;
	COLOR = vec4(c, 1.0);
}
