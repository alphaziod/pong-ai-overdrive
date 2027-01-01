shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform bool water;
uniform float power;
uniform vec2 impact;
uniform vec2 pinch = vec2(-400.);
uniform float pressure;

void fragment() {
	vec2 dims = vec2(456.,200.);
	vec2 p = SCREEN_UV*dims;
	vec2 d = p-impact;
	float r = length(d);
	float band = (r - (1.-power)*87.)/6.;
	vec2 offset = d/max(1.,r)*exp(-band*band)*power*3.1;
	if (water) {
		offset += vec2(sin(p.y*.14+clock*1.6)+sin(p.x*.081-clock*.8), cos(p.x*.065+clock))*.38;
		vec2 q = p-pinch;
		offset -= q * pressure * .56 * exp(-dot(q,q)*.0015);
	}
	vec2 uv = SCREEN_UV + offset/dims;
	vec3 c = texture(frame,uv).rgb;
	if (power > .5) {
		vec2 shift = vec2(.003*(power-.5),0.);
		c.rb = vec2(texture(frame,uv+shift).r, texture(frame,uv-shift).b);
	}
	COLOR = vec4(c,1.);
}
