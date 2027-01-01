shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p = UV*2.-1.;
	float d = length(p);
	float rim = smoothstep(.55,.89,d);
	float glint = max(0.,1.-distance(p,vec2(-.41,-.49))*3.);
	float base = max(0.,p.y*.65-p.x*.23);
	COLOR *= vec4(vec3(.08,.51,.73)+glint*1.6+rim*base, (.08+rim*.88+glint)*(1.-smoothstep(.85,1.,d)));
}
