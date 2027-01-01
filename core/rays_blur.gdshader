shader_type canvas_item;
// Removes the grain of the rays.
uniform sampler2D T : filter_linear, repeat_disable;
uniform vec2 d = vec2(0.0);
void fragment() {
	vec4 c = texture(T, UV) * 0.2;
	c += (texture(T, clamp(UV + d * 1.4, vec2(0.0), vec2(1.0))) + texture(T, clamp(UV - d * 1.4, vec2(0.0), vec2(1.0)))) * 0.24;
	c += (texture(T, clamp(UV + d * 3.3, vec2(0.0), vec2(1.0))) + texture(T, clamp(UV - d * 3.3, vec2(0.0), vec2(1.0)))) * 0.16;
	COLOR = c;
}
