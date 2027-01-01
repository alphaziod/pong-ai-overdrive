shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform float power;
uniform vec2 impact;

void fragment() {
	vec2 dims = vec2(456.,200.);
	vec2 p = SCREEN_UV*dims;
	vec2 d = p-impact;
	float r = length(d);
	float band = (r - (1.-power)*87.)/6.;
	vec2 offset = d/max(1.,r)*exp(-band*band)*power*3.1;
	vec2 uv = SCREEN_UV + offset/dims;
	vec3 c = texture(frame,uv).rgb;
	if (power > .5) {
		vec2 shift = vec2(.003*(power-.5),0.);
		c.rb = vec2(texture(frame,uv+shift).r, texture(frame,uv-shift).b);
	}
	COLOR = vec4(c,1.);
}
