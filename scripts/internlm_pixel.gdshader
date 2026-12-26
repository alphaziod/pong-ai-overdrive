shader_type canvas_item;

// Direct port of reference-2/maquette-arcade/modeles.js:198 (internlm resolution cheat).
// Downsamples (SIDE, 46, W, 200) to ceil(400/k) x ceil(200/k) blocks and blits nearest-neighbor.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float block_k = 10.0;

void fragment() {
	// Field in virtual 456x256 space: x in [0, 456], y in [46, 246].
	float w_blocks = ceil(456.0 / block_k);
	float h_blocks = ceil(200.0 / block_k);
	float vx = UV.x * 456.0;
	float vy = UV.y * 200.0;
	float bx = floor(vx / block_k);
	float by = floor(vy / block_k);
	// Sample center of each coarse block in the viewport (456x256 virtual coords).
	float sx = clamp((bx + 0.5) * (456.0 / w_blocks), 0.5, 455.5) / 456.0;
	float sy = clamp(46.0 + (by + 0.5) * (200.0 / h_blocks), 46.5, 245.5) / 256.0;
	COLOR = texture(screen_tex, vec2(sx, sy));
}
