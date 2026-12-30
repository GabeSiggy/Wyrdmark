shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
varying float mist;
varying float clock;
void vertex(){
	clock=TIME+MODEL_MATRIX[3].x*.31;
	mist=0.;
	if(UV.y>1. && UV.y<4.){
		float t=fract(clock*2.1+UV.x);
		vec2 dir=vec2(cos(24.*UV.x),sin(24.*UV.x));
		VERTEX.xz+=dir*t*.27;
		VERTEX.y+=t*(1.-t)*(.33+.59*fract(UV.x*3.));
		mist=1.-t;
	}else if(UV.y<1.){
		VERTEX.x+=.023*UV.x*sin(23.*UV.x-clock*14.+UV.y*18.);
		VERTEX.z+=.032*UV.x*cos(28.*UV.x-clock*17.);
	}
}
void fragment(){
	float flow=.5+.5*sin(47.*UV.x-clock*31.+19.*UV.y);
	float shine=.4+.55*flow;
	float opacity=.43+.31*flow;
	if(UV.y>4.){
		float ring=fract(UV.x*2.-clock*2.9);
		opacity=(.16+.66*smoothstep(.82,.98,ring))*(1.-UV.x);
		shine=.75;
	}else if(UV.y>1.){
		opacity=.86*mist;
		shine=1.;
	}
	ALBEDO=mix(vec3(.09,.19,.21),vec3(.67,.81,.81),shine);
	EMISSION=ALBEDO*.21;
	ROUGHNESS=.21;
	ALPHA=opacity;
}
