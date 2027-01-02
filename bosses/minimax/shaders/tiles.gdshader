shader_type canvas_item;
uniform sampler2D factory : source_color, filter_linear, repeat_disable;
uniform sampler2D iron : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform float power;
uniform vec2 impact;
uniform vec2 ball;
uniform vec2 second;
uniform float wall;
uniform float burn;
uniform float rage = 0.0;
uniform float alarm = 0.0;
uniform vec2 nozzle;
uniform vec2 target;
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
	vec2 p=SCREEN_UV*vec2(456.,200.);
	float floor_wet=smoothstep(183.,191.,p.y);
	float ripple=noise(p*vec2(.1,.85)-vec2(0.,clock*2.));
	vec2 uv=SCREEN_UV+vec2(.004,.009)*floor_wet*(ripple-.5);
	vec3 c=texture(factory,uv).rgb;
	// HypBR packs occlusion, roughness and metallic in RGB.
	vec3 coating=texture(orm,p/126.).rgb;
	vec2 relief=texture(iron,p/126.).rg-.5;
	float metal=coating.b*(1.-floor_wet);
	c*=mix(1.,coating.r,.6*metal);
	float luma=dot(c,vec3(.3,.55,.15));
	vec2 slope=clamp(vec2(dFdx(luma),dFdy(luma))*1.6,vec2(-.35),vec2(.35));
	float wet=max(floor_wet,smoothstep(.03,.25,c.r-c.g));
	float streak=noise(vec2(p.x*1.7,p.y*.032-clock*.45));
	float drop=smoothstep(.72,.86,streak)*smoothstep(53.,68.,p.y)*(1.-floor_wet);
	c=mix(c,vec3(.53,.012,.028),drop*.6);
	c+=vec3(.42,.075,.05)*smoothstep(.85,.89,streak)*drop;
	c+=vec3(.85,.38,.27)*(shine(p-ball)+shine(p-second))*(.2+wet);
	c+=vec3(.76,.015,.04)*exp(-length((p-impact)*.016))*power;
	c+=vec3(.81,.021,.036)*exp(-abs(p.x-228.)*.07)*wall*.45;
	// Overhead industrial neon flicker on heavy hits + soft volumetric sweeping beacon cones.
	float flicker = 1.0 - (0.10 * power + 0.05 * rage) * step(0.76, grain(vec2(floor(clock * 20.0), 3.7)));
	c *= flicker;
	float alert_k = max(rage * 0.65, alarm * 0.85);
	if (alert_k > 0.01) {
		// Smooth radial + angular volumetric cones that feather naturally into the room with zero hard cutoff.
		float speed = mix(2.4, 3.8, rage);
		vec2 d_l = p - vec2(92.0, 11.0);
		vec2 dir_l = normalize(vec2(sin(clock * speed) * 0.72, 1.0));
		float cone_l = pow(max(0.0, dot(normalize(d_l + vec2(0.0, 0.001)), dir_l)), 7.0) * exp(-length(d_l) * 0.013);
		vec2 d_r = p - vec2(364.0, 11.0);
		vec2 dir_r = normalize(vec2(sin(clock * speed + 2.1) * 0.72, 1.0));
		float cone_r = pow(max(0.0, dot(normalize(d_r + vec2(0.0, 0.001)), dir_r)), 7.0) * exp(-length(d_r) * 0.013);
		float halo_l = exp(-length(d_l) * 0.045) * 0.25;
		float halo_r = exp(-length(d_r) * 0.045) * 0.25;
		c += vec3(0.32, 0.025, 0.045) * (cone_l + cone_r + halo_l + halo_r) * alert_k * (0.65 + 0.35 * wet);
		// Subtle heated haze rising along floor grates in Phase 2.
		float steam = smoothstep(154.0, 198.0, p.y) * noise(vec2(p.x * 0.08, p.y * 0.06 + clock * 1.9));
		c += vec3(0.16, 0.04, 0.05) * steam * rage * 0.35;
	}
	// MiniMax 'jet' pure arterial blood flash-step corridor (ZERO fire, ZERO orange flames):
	// Leaves a crimson mist & glistening wet-blood specular wake along the afterimage path.
	if (burn > 0.0) {
		vec2 ray = target - nozzle;
		float u = clamp(dot(p - nozzle, ray) / max(1.0, dot(ray, ray)), 0.0, 1.0);
		float dist_ray = length(p - nozzle - ray * u);
		// Fast light-speed phantom sweep in first 25% of burn, followed by darkening crimson mist.
		float progress = 1.0 - burn;
		float dash_head = clamp(progress * 4.5, 0.0, 1.0);
		float visible_mask = smoothstep(dash_head + 0.04, dash_head - 0.06, u);
		float wake_mist = exp(-dist_ray * 0.11) * visible_mask * (0.35 + 0.45 * noise(p * 0.18 - vec2(clock * 6.0, 0.0)));
		float ripple_head = exp(-abs(u - dash_head) * 26.0) * exp(-dist_ray * 0.14);
		c += vec3(0.68, 0.012, 0.036) * wake_mist * (0.65 + 0.55 * wet + 0.4 * metal);
		c += vec3(0.92, 0.08, 0.16) * ripple_head * (1.0 - progress * 0.5);
	}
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
	NORMAL_MAP=vec3(.5+slope+relief*.72*metal,.97);
	gloss = .018+wet*.39+metal*(1.-coating.g)*.32;
	COLOR=vec4(c,1.);
}

void light() {
	float spec = pow(max(0.,dot(NORMAL, normalize(LIGHT_DIRECTION+vec3(0.,0.,1.)))), 15.);
	LIGHT = vec4((COLOR.rgb*max(0.,dot(NORMAL,LIGHT_DIRECTION))+gloss*spec*.55)*LIGHT_COLOR.rgb*LIGHT_ENERGY, LIGHT_COLOR.a);
}
