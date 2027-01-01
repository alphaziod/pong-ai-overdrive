shader_type canvas_item;
uniform sampler2D canyon : source_color, filter_linear, repeat_disable;
uniform vec2 lure;
uniform vec2 ball;
uniform vec2 impact;
uniform float clock;
uniform float power;
uniform float motion = 1.;
uniform float warning;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*.1031);
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float plankton(vec2 p, float seed) {
	vec2 cell = floor(p);
	float n=hash(cell+seed);
	vec2 local = fract(p) - .24 - vec2(.5*n, .42*fract(n*12.7));
	return max(0.,1.-length(local)*mix(24.,53.,n))*n*n;
}
void fragment(){
	vec2 uv=SCREEN_UV;
	float t=clock*motion;
	vec2 p=uv*vec2(456.,200.);
	// The canyon wall is closer than the wreck. Keep the centre still for tracking.
	float bank=pow(abs(uv.x*2.-1.),2.) + pow(uv.y,5.);
	vec2 drift=vec2(sin(t*.31),cos(t*.42))*.006;
	vec2 coord=.017+uv*.966+drift*(.2+bank);
	vec3 c=texture(canyon,coord).rgb;
	float depth=1.-uv.y;
	float x=p.x+p.y*.57+4.*sin(uv.y*5.+t*.4);
	float shafts=pow(.5+.5*sin(x*.084+sin(x*.14-t*.32)+t*.19),5.);
	shafts+=.48*pow(.5+.5*cos(x*.183+t*.58+sin(x*.061)),8.);
	vec2 lattice=p*.086+vec2(.55*t,-.26*t);
	float foam=sin(lattice.x+1.6*cos(lattice.y))+sin(lattice.y*1.6+cos(lattice.x-t));
	float caustic = pow(1.-min(1.,abs(foam)*.55),6.);
	float relief=smoothstep(.04,.44,c.g);
	vec3 blue=vec3(.11,.77,1.);
	c *= vec3(1.,1.24,1.30);
	// Broken surface light disappears into the narrow trench.
	float current = p.x*.093 + .8*sin(p.x*.031+t*.64);
	float swell = p.y*(.53+.27*cos(current*.53+t)) + sin(current*1.4-t);
	float facets = abs(sin(current+swell*.38)+.57*cos(swell*1.6+t*1.65)+.39*sin(swell-current*2.7));
	float shimmer = exp(-facets*6.4)*exp(-p.y*.094);
	c += blue*(.21*shafts*depth*depth+.20*caustic*relief+.39*shimmer);
	c += blue*.07*exp(-abs(p.y-50.)*.014)*sin(uv.x*3.14);
	c += blue*.34*plankton(p/vec2(12.,9.)+vec2(.18,-.22)*t,8.);
	c += blue*.25*plankton(p/vec2(6.,5.)+vec2(.21,-.07)*t,17.);
	vec2 beam=p-lure;
	float corona=.48*exp(-length(beam)*.095)+.24*exp(-length(beam)*.025);
	c += blue*(corona+.17*exp(-length(beam*vec2(.037,.82))));
	float scatter=exp(-distance(p,ball)*.063);
	c += vec3(.13,.75,.9)*scatter*(.34+relief*.55+.08*caustic);
	c += blue*.55*power*exp(-abs(distance(p,impact)-65.*(1.-power))*.32);
	c += vec3(.14,.08,.28)*warning*pow(abs(uv.x*2.-1.),3.);
	c *= .62+.38*smoothstep(0.,.065,min(uv.x,1.-uv.x));
	NORMAL_MAP=vec3(.5+sin(foam)*.13,.5+relief*.24,.98);
	COLOR=vec4(c,1.);
}
