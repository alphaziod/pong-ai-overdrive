shader_type canvas_item;

void fragment() {
	// Recover fine scale ridges from the painted luminance, after skinning.
	float v = dot(COLOR.rgb, vec3(.12,.65,.23));
	vec2 edge = clamp(vec2(dFdx(v),dFdy(v)),vec2(-.34),vec2(.34));
	NORMAL_MAP = vec3(.5+edge,.96);
}

void light() {
	vec3 halfway = normalize(LIGHT_DIRECTION+vec3(0.,0.,1.));
	float glint = pow(max(0.,dot(NORMAL,halfway)),22.)*smoothstep(.06,.68,COLOR.b);
	vec3 skin = COLOR.rgb * max(0.,dot(NORMAL,LIGHT_DIRECTION));
	LIGHT = vec4((skin+glint*.49)*LIGHT_COLOR.rgb*LIGHT_ENERGY,LIGHT_COLOR.a);
}
