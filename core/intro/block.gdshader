shader_type spatial;
render_mode unshaded;

// Stylized arcade 2.5D voxel shader: crisp directional synthwave face shading
// (warm key light, magenta back-rim, subtle top sky lift) plus controllable
// white-hot hit flash for lock-in impacts without requiring heavy shadow maps.
uniform vec4 ink : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_boost : hint_range(0.0, 1.0) = 1.0;

varying vec3 lit_color;

void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float key = max(0.0, dot(n, normalize(vec3(0.32, 0.72, 0.80))));
	float rim = max(0.0, dot(n, normalize(vec3(-0.92, 0.15, -0.45))));
	vec3 base = ink.rgb * (vec3(0.56, 0.40, 0.58) + vec3(0.60, 0.78, 0.66) * key);
	base += vec3(0.12, 0.03, 0.18) * rim;
	base += vec3(0.08, 0.14, 0.18) * max(0.0, n.y);
	lit_color = mix(base, vec3(1.0, 0.98, 1.0), flash);
}

void fragment() {
	ALBEDO = lit_color;
	ALPHA = alpha_boost;
}
