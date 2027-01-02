shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float watch;
void fragment(){
	vec2 q = UV-vec2(0.5,0.0);
	q.x += (0.14-0.29*watch)*q.y;
	float body = length((q-vec2(0.,0.33))*vec2(1.5,0.83))-0.275;
	float face = length((q-vec2(0.,0.75))*vec2(1.1,0.92))-0.117;
	float neck = length((q-vec2(0.,0.63))*vec2(1.0,0.5))-0.064;
	ALBEDO = vec3(0.006,0.012,0.024);
	ALPHA = (0.45+watch*0.34)*(1.-smoothstep(-0.012,0.039,min(neck,min(body,face))))*smoothstep(0.,0.16,q.y);
}
