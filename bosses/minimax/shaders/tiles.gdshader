shader_type canvas_item;
uniform float clock;
uniform float power;
uniform vec2 impact;
uniform vec2 ball;
uniform vec2 second;
uniform float wall;
varying float gloss;

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*.1031);
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(grain(i),grain(i+vec2(1,0)),q.x), mix(grain(i+vec2(0,1)),grain(i+1.),q.x),q.y);
}
float shine(vec2 q){
	return .37*exp(-length(q*vec2(.12,.22)))+.19*exp(-length(q*vec2(.07,1.)));
}
void fragment(){
	vec2 p=floor(SCREEN_UV*vec2(456.,200.));
	vec2 tile=mod(p+vec2(9.,6.),23.);
	float dirt=noise(p*.1);
	float grit=grain(p);
	float n=noise(p*.017)*.72 + dirt*.17 + noise(p*.038)*.29 + grit*.047;
	float wet=smoothstep(.745,.78,n);
	float seam=min(tile.x,tile.y);
	vec2 slope = step(tile,vec2(1.))-step(vec2(22.),tile);
	vec3 steel=vec3(.195,.182,.205)*(.67+dirt*.34+grit*.12+grain(floor((p+vec2(9,6))/23.))*.28);
	steel *= .38+.62*step(1.,seam)+.12*(slope.x+slope.y);
	vec3 c=mix(steel,vec3(.46,.018,.039)*(.52+.66*dirt),wet*.94);
	c*= .72+.28*smoothstep(0.,30.,min(p.y,200.-p.y));
	c+=vec3(.42,.61,.8)*exp(-abs(p.y-4.)*.044)*(.27+.6*wet)*pow(max(0.,cos(p.x*.033)),6.);
	c+=vec3(.85,.38,.27)*(shine(p-ball)+shine(p-second))*wet;
	c+=vec3(.76,.015,.04)*exp(-length((p-impact)*.016))*power;
	c+=vec3(.22,.015,.015)*smoothstep(.72,.74,n)*(1.-wet);
	if (abs(p.x-228.)<1. && mod(p.y,10.)<5.) c+=vec3(.19,.035,.04);
	if(wall>0. && abs(p.x-228.)<15.) {
		float y=p.y*.088-clock*6.;
		float bend=sin(y)+sin(2.4*y+clock)*.8;
		float x=p.x-228.-bend;
		float width=(8.8+1.5*sin(y*1.6)+sin(y*4.))*wall;
		float fluid=noise(vec2(x*.83,y*.95-clock*3.));
		vec3 blood=vec3(.45+.44*fluid,.008,.024)+vec3(.71,.095,.07)*pow(abs(sin(x*.56+y*.21+fluid)),11.);
		blood+=vec3(1.,.28,.15)*smoothstep(width-1.6,width,abs(x));
		c=mix(c,blood,1.-smoothstep(width-.5,width+.2,abs(x)));
	}
	NORMAL_MAP=vec3(.5+slope*.17+(grit-.5)*.09,.97);
	gloss = .08+wet*.59;
	COLOR=vec4(c,1.);
}

void light() {
	float spec = pow(max(0.,dot(NORMAL, normalize(LIGHT_DIRECTION+vec3(0.,0.,1.)))), 15.);
	LIGHT = vec4((COLOR.rgb*max(0.,dot(NORMAL,LIGHT_DIRECTION))+gloss*spec*.55)*LIGHT_COLOR.rgb*LIGHT_ENERGY, LIGHT_COLOR.a);
}
