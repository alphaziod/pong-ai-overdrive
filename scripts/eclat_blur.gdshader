shader_type canvas_item;
// Direct port of reference-2/maquette-arcade/eclat.js:14 (separable 5-tap blur pass).

uniform sampler2D T : filter_linear, repeat_disable;
uniform vec2 d = vec2(0.0);

void fragment() {
	vec3 c = texture(T, UV).rgb * 0.227;
	c += (texture(T, clamp(UV + d * 1.385, vec2(0.0), vec2(1.0))).rgb + texture(T, clamp(UV - d * 1.385, vec2(0.0), vec2(1.0))).rgb) * 0.316;
	c += (texture(T, clamp(UV + d * 3.231, vec2(0.0), vec2(1.0))).rgb + texture(T, clamp(UV - d * 3.231, vec2(0.0), vec2(1.0))).rgb) * 0.0703;
	COLOR = vec4(c, 1.0);
}
