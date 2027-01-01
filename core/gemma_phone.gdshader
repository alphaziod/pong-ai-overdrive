shader_type canvas_item;

// Direct port of reference-2/maquette-arcade/modeles.js:230-241 (gemma / MODE TELEPHONE).
// Draws sky backdrop, phone shadow, buttons, rounded bezel, and rotated/scaled live field screen.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float phone_k = 0.0;
uniform float phone_a = 0.0;

float sd_rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	// Virtual 456x256 coords for this rect at (0, 46, 456, 200)
	vec2 v = vec2(UV.x * 456.0, 46.0 + UV.y * 200.0);
	// Sky gradient #0b1430 -> #03060f inside playfield [28..428]
	vec3 sky = mix(vec3(0.0431, 0.0784, 0.1882), vec3(0.0118, 0.0235, 0.0588), UV.y);
	vec4 out_col = vec4(sky, 1.0);

	float e = phone_k * phone_k * (3.0 - 2.0 * phone_k);
	float z = 1.0 - 0.2 * e;
	float ang = -phone_a * 0.075 * e;
	vec2 center = vec2(228.0, 146.0 - 6.0 * e);
	vec2 rel = (v - center) / max(0.001, z);
	float ca = cos(-ang);
	float sa = sin(-ang);
	vec2 lp = vec2(rel.x * ca - rel.y * sa, rel.x * sa + rel.y * ca);

	// Drop shadow (-207, -104, 418, 214, r=20)
	if (sd_rbox(lp - vec2(2.0, 3.0), vec2(237.0, 107.0), 20.0) <= 0.0) {
		out_col.rgb = mix(out_col.rgb, vec3(0.0), 0.5);
	}
	// Top side buttons: (-60,-112,34,6) & (-18,-112,54,6)
	if (sd_rbox(lp - vec2(-43.0, -109.0), vec2(17.0, 3.0), 2.0) <= 0.0 ||
		sd_rbox(lp - vec2(9.0, -109.0), vec2(27.0, 3.0), 2.0) <= 0.0) {
		out_col = vec4(0.2902, 0.3333, 0.4392, 1.0);
	}
	// Metallic chassis layers
	if (sd_rbox(lp, vec2(238.0, 109.0), 20.0) <= 0.0) {
		out_col = vec4(0.5490, 0.6000, 0.7216, 1.0);
	}
	if (sd_rbox(lp, vec2(236.5, 107.5), 19.0) <= 0.0) {
		out_col = vec4(0.1059, 0.1294, 0.2000, 1.0);
	}
	if (sd_rbox(lp, vec2(234.0, 105.0), 17.0) <= 0.0) {
		out_col = vec4(0.0196, 0.0275, 0.0510, 1.0);
	}
	// Rounded screen (-200, -100, 400, 200, r=12*e)
	if (sd_rbox(lp, vec2(228.0, 100.0), 12.0 * e) <= 0.0) {
		vec2 suv = vec2((lp.x + 228.0) / 456.0, (lp.y + 146.0) / 256.0);
		out_col = texture(screen_tex, suv);
	}
	COLOR = out_col;
}
