shader_type canvas_item;
uniform float clock;
uniform float power;
uniform vec2 impact;
uniform vec2 lure;

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*.1031);
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec2 p=floor(SCREEN_UV*vec2(456.,200.));
	float depth=p.y/200.;
	float x=p.x+(p.x-228.)*.002*(180.-p.y)+sin(.028*p.y+clock*.33)*2.;
	float haze=.5+.5*sin(x*.124+sin(x*.28+clock*.16));
	float rays=pow(haze,4.)+pow(.5+.5*cos(x*.21-clock*.3),8.);
	float falloff=exp(-depth*4.5-abs(x-228.)*.008);
	vec3 sea=vec3(.014,.064,.148)+vec3(.032,.35,.49)*(1.55+.58*rays)*falloff;
	sea+=vec3(.01,.045,.09)*(1.-depth);
	float slope=0.;
	for(int i=0;i<3;i++){
		float t=float(i);
		float u=p.y*.06+t*6.+sin(clock*.18)*(.1+t*.09);
		float edge=abs(p.x-228.+sin(clock*.25)*t*2.)-124.-t*49.+p.y*.32;
		float crack=sin(u)*11.+cos(u*2.7)*6.+sin(u*6.)*2.;
		float bank=smoothstep(-1.,1.,edge+crack);
		slope+=bank*(.5+.5*sin(u*3.1));
		sea=mix(sea, vec3(.018,.089,.155)*(.74-t*.24+max(0.,1.-(edge+crack)*.08)*.49),bank);
	}
	float grainy=grain(p);
	sea+=vec3(.005,.02,.034)*grainy;
	sea+=vec3(.01,.34,.45)*exp(-length(p-lure)*.038);
	float d=length(p-impact);
	sea+=vec3(.02,.42,.55)*power*exp(-abs(d-48.*(1.-power))*.42);
	NORMAL_MAP=vec3(.5+sin(p.x*.17)*.09,.5+.13*slope+(grainy-.5)*.11,.96);
	COLOR=vec4(sea,1.);
}
