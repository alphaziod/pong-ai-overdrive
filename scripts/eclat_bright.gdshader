shader_type canvas_item;
// Direct port of reference-2/maquette-arcade/eclat.js:13 (bright pass).

uniform sampler2D T : filter_linear, repeat_disable;

void fragment() {
	vec3 c = texture(T, UV).rgb;
	float m = max(c.r, max(c.g, c.b));
	float l = min(c.r, min(c.g, c.b));
	float k = smoothstep(0.5, 1.0, m) * (0.45 + 0.55 * (m - l));
	// WebGL v.y > 0.83 (top score strip) maps to Godot UV.y < 0.17.
	COLOR = vec4(c * k * (UV.y < 0.17 ? 0.35 : 1.0), 1.0);
}
