shader_type canvas_item;
// High-vertex variant of osu_slider.gdshader for complex art sliders (> 64 points, e.g. Stage 20 05:02:647).
// Reads exact polyline vertices from an N x 1 FORMAT_RGF texture so no corners are ever crushed.
uniform sampler2D pts_tex : filter_nearest, repeat_disable;
uniform int n = 2;
uniform vec4 box; // x, y, w, h: where the rectangle is, in the units of the points
uniform float wide = 31.0;
uniform vec4 border = vec4(0.353, 0.412, 0.518, 1.0);
const vec3 TRACK = vec3(1.0, 5.0, 15.0) / 255.0; // SliderTrackOverride of the owner's skin
const float SHADOW_END = 1.0 - 59.0 / 64.0;
const float BORDER_END = 0.1875;

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	float d = 1e9;
	vec2 a = texelFetch(pts_tex, ivec2(0, 0), 0).rg;
	for (int i = 1; i < n; i++) {
		vec2 b = texelFetch(pts_tex, ivec2(i, 0), 0).rg;
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		d = min(d, distance(p, a + ab * t));
		a = b;
	}
	float r = wide * 0.5;
	float at = 1.0 - d / r; // 0 outside, 1 in the middle
	float px = max(length(vec2(dFdx(p.x), dFdy(p.y))) * 0.7, 1e-4) / r;
	vec4 shade = vec4(0.0, 0.0, 0.0, 0.25 * clamp(at / SHADOW_END, 0.0, 1.0));
	float m = clamp((at - BORDER_END) / (1.0 - BORDER_END), 0.0, 1.0);
	vec4 track = vec4(mix(TRACK / 1.1, min(vec3(1.0), TRACK * 1.125 + 0.25), m), 0.7);
	vec4 line = vec4(border.rgb, 1.0);
	float in_line = smoothstep(SHADOW_END - px, SHADOW_END + px, at);
	float in_track = smoothstep(BORDER_END - px, BORDER_END + px, at);
	float alpha = mix(mix(shade.a, line.a, in_line), track.a, in_track);
	if (alpha < 0.002) {
		discard;
	}
	vec3 col = mix(mix(shade.rgb * shade.a, line.rgb, in_line), track.rgb * track.a, in_track) / alpha;
	COLOR = vec4(col, alpha * COLOR.a);
}
