shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform float power;
uniform vec2 impact;
uniform float motion = 1.;
// One packet per real ball. xy = contact, z = signed progress, w = ejection angle.
uniform vec4 pulses[2];

float crest(float distance_px, float width) {
	return exp(-abs(distance_px)/width);
}

void fragment() {
	vec2 dims = vec2(456.,200.);
	vec2 p = SCREEN_UV*dims;
	float t = clock*motion;
	vec2 d = p-impact;
	float r = length(d);
	float band = (r - (1.-power)*87.)/6.;
	vec2 offset = d/max(1.,r)*exp(-band*band)*power*3.1;

	// Long swells bend a second, faster layer of ripples across the reef.
	float swell = sin(p.y*.062+t*1.6)+.52*cos(p.x*.054-t*.95);
	float ripple = sin(p.y*.24+p.x*.027+swell*1.9-t*1.3);
	float rim = pow(abs(SCREEN_UV.x*2.-1.),2.) + pow(abs(SCREEN_UV.y*2.-1.),4.);
	offset += vec2(swell+.37*ripple,cos(p.x*.065+swell+t)*.74)*(.54+rim*.78)*motion;
	float gleam = pow(max(0.,ripple),8.)*pow(max(0.,swell*.62),4.);
	vec3 foam = vec3(.16,.88,1.)*gleam*(.09+.13*rim);
	for (int i=0; i<2; i++) {
		vec4 wave = pulses[i];
		if (wave.z==0.) continue;
		vec2 axis = vec2(cos(wave.w),sin(wave.w));
		vec2 delta = p-wave.xy;
		vec2 q = vec2(dot(delta,axis),dot(delta,vec2(-axis.y,axis.x)));
		float k = abs(wave.z);
		float rad = length(delta);
		vec2 unit = delta/max(1.,rad);
		float swirl = sin(q.y*.44+q.x*.26-t*11.)+.53*cos(q.x*.74+t*7.);
		if (wave.z>0.) {
			float shell = rad + swirl*1.25;
			float ripples = crest(shell-15.-54.*k,1.0)+.72*crest(shell-8.-38.*k,1.2);
			foam += vec3(.12,.76,.98)*ripples*(1.-k*.78);
			float ring = crest(shell-11.-11.*(1.-k),1.1);
			float inward = pow(.5+.5*cos(shell*.55+k*11.),9.)*exp(-rad*.028);
			offset += motion*delta*k*.53*exp(-rad*rad*.0011);
			foam += vec3(.15,.83,1.)*(ring*.76+inward*.69+exp(-rad*.083)*(.24+k*.65));
			float orb = length(q*vec2(1.+k*.52,1.-k*.26));
			foam += vec3(.9,1.35,1.5)*(1.-smoothstep(4.,6.,orb));
		} else {
			float fade = 1.-smoothstep(.26,1.,k);
			float front = rad-14.-k*(210.-80.*k)+swirl;
			offset += motion*unit*fade*(6.5*crest(front,5.)-3.*crest(front+11.,6.));
			float arcs = crest(front,1.35)+.42*crest(front+10.,1.)+.22*crest(front+20.,1.);
			// A vortex ring rolls off the paddle, normal to the outgoing shot.
			vec2 torus = vec2((q.x-15.-k*129.)*2.7,q.y);
			float circle = length(torus)-(16.+k*59.)+swirl*1.6;
			float curl = crest(circle,2.)+.42*crest(circle+6.,1.7);
			float spray = crest(q.y+swirl*2.,4.+k*7.)*crest(q.x-54.*k,34.+k*96.);
			foam += vec3(.18,.93,1.)*fade*(.75*arcs+.93*curl+.6*spray);
			foam += vec3(.9,1.,1.)*fade*crest(circle,.74)*(.6+.31*swirl);
		}
	}
	vec2 uv = SCREEN_UV + offset/dims;
	vec3 c = texture(frame,uv).rgb;
	if (power>.5) {
		vec2 split=vec2(.003*(power-.5),0.);
		c.rb=vec2(texture(frame,uv+split).r,texture(frame,uv-split).b);
	}
	COLOR=vec4(c+foam,1.);
}
