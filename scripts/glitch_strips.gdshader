shader_type canvas_item;
// Replicates g.drawImage(cv, ...) horizontal strip shifts for J.glitch (arcade.js:154) and tear() (modeles.js:13).

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform int strip_count = 0;
uniform vec4 strips[16];

const vec2 S = vec2(456.0, 256.0);

void fragment() {
	vec2 p = UV * S;
	vec2 u = SCREEN_UV;
	for (int i = 0; i < 16; i++) {
		if (i >= strip_count) {
			break;
		}
		float y0 = strips[i].x;
		float h = strips[i].y;
		float dx = strips[i].z;
		float packed = strips[i].w;
		float x_min = floor(packed / 1000.0);
		float x_max = packed - x_min * 1000.0;
		if (p.y >= y0 && p.y < y0 + h && p.x >= x_min + dx && p.x < x_max + dx) {
			u.x = clamp(SCREEN_UV.x - dx / S.x, 0.0, 1.0);
		}
	}
	COLOR = texture(screen_texture, u);
}
